import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CentroEscanearPage extends StatefulWidget {
  const CentroEscanearPage({super.key});

  @override
  State<CentroEscanearPage> createState() => _CentroEscanearPageState();
}

class _CentroEscanearPageState extends State<CentroEscanearPage> {
  final TextEditingController _usuarioIdController = TextEditingController();
  final TextEditingController _pesoController = TextEditingController();
  String _materialSeleccionado = 'PET';
  bool _entregaCreada = false;
  String _entregaId = '';
  String _fechaEntrega = '';
  String _horaEntrega = '';
  final List<Map<String, dynamic>> _entregaItems = [];
  bool _guardandoItem = false;
  String _centroId = '';
  List<String> _materialesDisponibles = ['PET', 'Vidrio', 'Aluminio', 'Cartón'];

  @override
  void initState() {
    super.initState();
    _cargarCentroIdYMateriales();
  }

  Future<void> _cargarCentroIdYMateriales() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();
      final userData = userDoc.data();
      final centroId = userData?['centroId'] as String? ?? user.uid;

      final centroDoc = await FirebaseFirestore.instance
          .collection('centros')
          .doc(centroId)
          .get();

      final centroData = centroDoc.data();
      final materiales = centroData?['materiales'] as List<dynamic>? ?? [];

      setState(() {
        _centroId = centroId;
        if (materiales.isNotEmpty) {
          _materialesDisponibles = materiales.map((m) => m.toString()).toList();
          _materialSeleccionado = _materialesDisponibles.first;
        }
      });
    }
    _reiniciarEntrega();
  }

  void _reiniciarEntrega() {
    _entregaCreada = false;
    _entregaId = _generarIdEntrega();
    final now = DateTime.now();
    _fechaEntrega = '${now.day}/${now.month}/${now.year}';
    _horaEntrega =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    _entregaItems.clear();
    _usuarioIdController.clear();
    _pesoController.clear();
  }

  String _generarIdEntrega() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return List.generate(5, (_) => chars[random.nextInt(chars.length)]).join();
  }

  int _calcularPuntos(String material, double peso) {
    final base = {
      'PET': 10,
      'Vidrio': 12,
      'Aluminio': 14,
      'Cartón': 8,
      'Papel': 6,
      'Electrónicos': 20,
      'Metal': 15,
      'Plástico': 8,
    };
    final factor = base[material] ?? 10;
    return (factor * peso).round();
  }

  void _crearEntrega() {
    setState(() {
      _entregaCreada = true;
    });
  }

  Future<void> _agregarItem() async {
    final usuarioId = _usuarioIdController.text.trim().toUpperCase();
    final peso = double.tryParse(_pesoController.text.trim()) ?? 0;

    if (_centroId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: No se pudo obtener el ID del centro'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (usuarioId.length != 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'El ID del usuario debe tener exactamente 5 caracteres',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (peso <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa un peso válido mayor a 0')),
      );
      return;
    }

    setState(() => _guardandoItem = true);

    final puntos = _calcularPuntos(_materialSeleccionado, peso);
    final ahora = DateTime.now();
    final hora =
        '${ahora.hour.toString().padLeft(2, '0')}:${ahora.minute.toString().padLeft(2, '0')}';

    try {
      await FirebaseFirestore.instance.collection('entregas_pendientes').add({
        'usuarioId': usuarioId,
        'entregaId': _entregaId,
        'material': _materialSeleccionado,
        'peso': peso.toStringAsFixed(1),
        'puntos': puntos,
        'confirmado': false,
        'fechaCreacion': FieldValue.serverTimestamp(),
        'centroId': _centroId,
      });

      setState(() {
        _entregaItems.insert(0, {
          'tiempo': hora,
          'usuarioId': usuarioId,
          'material': _materialSeleccionado,
          'peso': peso.toStringAsFixed(1),
          'puntos': puntos,
        });
        _pesoController.clear();
        _guardandoItem = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Material agregado. El usuario $usuarioId debe confirmarlo en su app.',
          ),
          backgroundColor: const Color(0xFF0E8C55),
        ),
      );
    } catch (e) {
      setState(() => _guardandoItem = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error al guardar: $e')));
    }
  }

  Map<String, double> get _totalesPorMaterial {
    final totals = <String, double>{};
    for (final material in _materialesDisponibles) {
      totals[material] = 0;
    }
    for (final item in _entregaItems) {
      final material = item['material'] as String;
      final peso = double.tryParse(item['peso'].toString()) ?? 0;
      totals[material] = (totals[material] ?? 0) + peso;
    }
    return totals;
  }

  double _porcentaje(String material) {
    final suma = _totalesPorMaterial.values.fold<double>(
      0,
      (sum, value) => sum + value,
    );
    if (suma == 0) return 0;
    return (_totalesPorMaterial[material] ?? 0) / suma;
  }

  Widget _buildBar(String label, Color color) {
    final value = _porcentaje(label);
    final kg = _totalesPorMaterial[label] ?? 0;
    if (kg == 0 && _entregaItems.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            Text(
              '${kg.toStringAsFixed(1)} kg',
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Stack(
          children: [
            Container(
              height: 20,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                return Container(
                  height: 20,
                  width: value * constraints.maxWidth,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(12),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${(value * 100).toStringAsFixed(0)}%',
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ],
    );
  }

  Color _colorMaterial(String material) {
    switch (material) {
      case 'PET':
        return const Color(0xFF48C774);
      case 'Vidrio':
        return const Color(0xFF3C8DCC);
      case 'Aluminio':
        return const Color(0xFFF5A623);
      case 'Cartón':
        return const Color(0xFF9B59B6);
      case 'Papel':
        return const Color(0xFF1ABC9C);
      case 'Electrónicos':
        return const Color(0xFFE74C3C);
      case 'Metal':
        return const Color(0xFF95A5A6);
      case 'Plástico':
        return const Color(0xFF00C853);
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset('assets/fondo_reciclaje.png', fit: BoxFit.cover),
          ),
          Positioned.fill(
            child: Container(color: Colors.black.withOpacity(0.18)),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Registrar nueva entrega',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.94),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoRow('ID entrega', _entregaId),
                        const SizedBox(height: 8),
                        _buildInfoRow('Fecha', _fechaEntrega),
                        const SizedBox(height: 8),
                        _buildInfoRow('Hora', _horaEntrega),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _entregaCreada ? null : _crearEntrega,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0E8C55),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(
                              _entregaCreada
                                  ? 'Entrega creada ✓'
                                  : 'Crear entrega',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (_entregaCreada) ...[
                    const SizedBox(height: 20),

                    const Text(
                      'ID del usuario (5 caracteres)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'El usuario puede ver su ID en la sección "Gana Puntos" de su app',
                      style: TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _usuarioIdController,
                      maxLength: 5,
                      textCapitalization: TextCapitalization.characters,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        letterSpacing: 4,
                      ),
                      decoration: InputDecoration(
                        labelText: 'ID del usuario (ej. AB3F9)',
                        counterText: '',
                        prefixIcon: const Icon(
                          Icons.person_pin,
                          color: Color(0xFF0E8C55),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.94),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tipo de material',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            value: _materialSeleccionado,
                            items: _materialesDisponibles
                                .map(
                                  (item) => DropdownMenuItem(
                                    value: item,
                                    child: Text(item),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) => setState(
                              () => _materialSeleccionado =
                                  value ?? _materialesDisponibles.first,
                            ),
                            decoration: InputDecoration(
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                              fillColor: Colors.white,
                              filled: true,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Peso',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _pesoController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'kg',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _guardandoItem ? null : _agregarItem,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0E8C55),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: _guardandoItem
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text(
                                      'Agregar a lista del usuario',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.amber.shade300),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  color: Colors.amber,
                                  size: 16,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'El usuario debe confirmar en su app para recibir los puntos.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),
                    const Text(
                      'Materiales de esta entrega',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_entregaItems.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.94),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Aquí aparecerán los materiales agregados a esta entrega.',
                        ),
                      )
                    else
                      Column(
                        children: _entregaItems.map((item) {
                          final material =
                              item['material'] as String? ?? 'Material';
                          return Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.94),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.03),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: _colorMaterial(material),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                        Icons.recycling,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          material,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          'Peso: ${item['peso']} kg',
                                          style: const TextStyle(
                                            color: Colors.black54,
                                            fontSize: 12,
                                          ),
                                        ),
                                        Text(
                                          'Usuario: ${item['usuarioId']}',
                                          style: const TextStyle(
                                            color: Colors.black45,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '+${item['puntos']} pts',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: _colorMaterial(material),
                                      ),
                                    ),
                                    Text(
                                      item['tiempo'],
                                      style: const TextStyle(
                                        color: Colors.black54,
                                        fontSize: 11,
                                      ),
                                    ),
                                    Container(
                                      margin: const EdgeInsets.only(top: 4),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.orange.shade100,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'Pendiente',
                                        style: TextStyle(
                                          fontSize: 9,
                                          color: Colors.orange,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),

                    const SizedBox(height: 20),
                    const Text(
                      'Resumen de materiales',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.94),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final material in _materialesDisponibles)
                            if (_totalesPorMaterial[material] != null &&
                                _totalesPorMaterial[material]! > 0)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _buildBar(
                                  material,
                                  _colorMaterial(material),
                                ),
                              ),
                          if (_entregaItems.isEmpty)
                            const Text(
                              'Agrega materiales para ver el resumen',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black45,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => setState(_reiniciarEntrega),
                        icon: const Icon(
                          Icons.add_circle_outline,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'Nueva entrega',
                          style: TextStyle(color: Colors.white),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white54),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.black54,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
