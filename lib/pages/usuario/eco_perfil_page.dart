import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

class EcoPerfilPage extends StatefulWidget {
  const EcoPerfilPage({super.key});

  @override
  State<EcoPerfilPage> createState() => _EcoPerfilPageState();
}

class _EcoPerfilPageState extends State<EcoPerfilPage> {
  int _totalPuntos = 0;
  int _totalKg = 0;
  int _arbolesSalvados = 0;
  List<Map<String, dynamic>> _reciclajes = [];
  String _userName = 'Usuario';
  String _userEmail = '';

  String _nombreDesdeDatos(Map<String, dynamic>? data, User user) {
    if (data != null) {
      final nombre = (data['nombre'] as String?)?.trim();
      final apellido = (data['apellido'] as String?)?.trim();
      if (nombre != null && nombre.isNotEmpty) {
        if (apellido != null && apellido.isNotEmpty) {
          return '$nombre $apellido';
        }
        return nombre;
      }
    }
    if (user.displayName != null && user.displayName!.isNotEmpty) {
      return user.displayName!;
    }
    if (user.email != null && user.email!.isNotEmpty) {
      return user.email!.split('@').first;
    }
    return 'Usuario';
  }

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final usuarioDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();
      final userData = usuarioDoc.data();
      final userName = _nombreDesdeDatos(userData, user);
      setState(() {
        _userName = userName;
        _userEmail = user.email ?? '';
      });
    } catch (_) {}

    final reciclajesSnapshot = await FirebaseFirestore.instance
        .collection('reciclajes')
        .where('usuarioId', isEqualTo: user.uid)
        .orderBy('fecha', descending: true)
        .get();

    int totalKg = 0;
    int totalArboles = 0;
    int totalPuntos = 0;
    List<Map<String, dynamic>> reciclajes = [];

    for (var doc in reciclajesSnapshot.docs) {
      final data = doc.data();
      final pesoRaw = data['peso'];
      double pesoDouble = 0;
      if (pesoRaw is num) {
        pesoDouble = pesoRaw.toDouble();
      } else if (pesoRaw is String) {
        pesoDouble = double.tryParse(pesoRaw) ?? 0;
      }
      totalKg += pesoDouble.toInt();
      int puntos = (data['puntos'] as num?)?.toInt() ?? 0;
      totalPuntos += puntos;
      int arboles = Random().nextInt((puntos ~/ 10) + 1) + 1;
      totalArboles += arboles;
      reciclajes.add({...data, 'arboles': arboles, 'pesoDouble': pesoDouble});
    }

    setState(() {
      _totalPuntos = totalPuntos;
      _totalKg = totalKg;
      _arbolesSalvados = totalArboles;
      _reciclajes = reciclajes;
    });
  }

  // Agrupa los reciclajes por fecha (día) y hora de entrega
  Map<String, List<Map<String, dynamic>>> _agruparPorFecha() {
    final Map<String, List<Map<String, dynamic>>> grupos = {};
    for (final r in _reciclajes) {
      String fecha = 'Sin fecha';
      if (r['fecha'] != null) {
        final dt = (r['fecha'] as Timestamp).toDate();
        fecha =
            '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
      }
      grupos.putIfAbsent(fecha, () => []).add(r);
    }
    return grupos;
  }

  void _mostrarTicket(
    BuildContext context,
    String fecha,
    List<Map<String, dynamic>> items,
  ) {
    int totalPuntosEntrega = items.fold(0, (sum, r) {
      return sum + ((r['puntos'] as num?)?.toInt() ?? 0);
    });
    int totalArbolesEntrega = items.fold(0, (sum, r) {
      return sum + ((r['arboles'] as num?)?.toInt() ?? 0);
    });

    String hora = '';
    if (items.first['fecha'] != null) {
      final dt = (items.first['fecha'] as Timestamp).toDate();
      hora =
          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }

    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.18),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Cabecera del ticket
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF2BB673), Color(0xFF0E8C55)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.recycling, color: Colors.white, size: 32),
                    const SizedBox(height: 8),
                    const Text(
                      'TICKET DE RECICLAJE',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$fecha  •  $hora',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              // Línea dentada
              _buildDashedDivider(),

              // Items del ticket
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Column(
                  children: [
                    ...items.map((item) {
                      final material =
                          item['material'] as String? ?? 'Material';
                      final peso = item['pesoDouble'] as double? ?? 0;
                      final puntos = (item['puntos'] as num?)?.toInt() ?? 0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: _colorMaterial(
                                  material,
                                ).withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.recycling,
                                color: _colorMaterial(material),
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    material,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    '${peso.toStringAsFixed(1)} kg',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.black45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '+$puntos pts',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: _colorMaterial(material),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),

              _buildDashedDivider(),

              // Totales
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total puntos',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '$totalPuntosEntrega pts',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Color(0xFF0E8C55),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.park,
                              color: Color(0xFF2BB673),
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'Árboles salvados',
                              style: TextStyle(color: Colors.black54),
                            ),
                          ],
                        ),
                        Text(
                          '$totalArbolesEntrega 🌳',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Cerrar',
                    style: TextStyle(color: Colors.black54),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashedDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: List.generate(
          30,
          (i) => Expanded(
            child: Container(
              height: 1,
              color: i.isEven ? Colors.grey.shade300 : Colors.transparent,
            ),
          ),
        ),
      ),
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
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final grupos = _agruparPorFecha();

    return Scaffold(
      body: Stack(
        children: [
          // ── FONDO ─────────────────────────────────────────────
          Positioned.fill(
            child: Image.asset('assets/fondo_usuario.png', fit: BoxFit.cover),
          ),
          Positioned.fill(
            child: Container(color: Colors.black.withOpacity(0.18)),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 80),
              child: Column(
                children: [
                  // ── HEADER PERFIL ──────────────────────────────
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.92),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.10),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Avatar + nombre + email
                        Row(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFF2BB673),
                                    Color(0xFF004D2C),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 34,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _userName,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF004D2C),
                                    ),
                                  ),
                                  if (_userEmail.isNotEmpty)
                                    Text(
                                      _userEmail,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black45,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Puntos totales destacados
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            vertical: 16,
                            horizontal: 20,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF2BB673), Color(0xFF0E8C55)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'ECO PUNTOS TOTALES',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$_totalPuntos pts',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 30,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const Icon(
                                Icons.eco,
                                color: Colors.white54,
                                size: 40,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Stats: KG y Árboles
                        Row(
                          children: [
                            Expanded(
                              child: _StatCard(
                                icon: Icons.inventory_2_outlined,
                                label: 'Material',
                                value: '$_totalKg kg',
                                color: const Color(0xFF3C8DCC),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _StatCard(
                                icon: Icons.park,
                                label: 'Árboles salvados',
                                value: '$_arbolesSalvados 🌳',
                                color: const Color(0xFF2BB673),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Cerrar sesión
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => _cerrarSesion(context),
                            icon: const Icon(Icons.logout, size: 18),
                            label: const Text('CERRAR SESIÓN'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.redAccent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── HISTORIAL DE VISITAS ───────────────────────
                  if (grupos.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 4,
                      ),
                      child: Row(
                        children: const [
                          Icon(Icons.history, color: Colors.white, size: 18),
                          SizedBox(width: 8),
                          Text(
                            'HISTORIAL DE VISITAS',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...grupos.entries.map((entry) {
                      final fecha = entry.key;
                      final items = entry.value;
                      int puntosDelDia = items.fold(
                        0,
                        (sum, r) => sum + ((r['puntos'] as num?)?.toInt() ?? 0),
                      );
                      String hora = '';
                      if (items.first['fecha'] != null) {
                        final dt = (items.first['fecha'] as Timestamp).toDate();
                        hora =
                            '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                      }

                      return GestureDetector(
                        onTap: () => _mostrarTicket(context, fecha, items),
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 5,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.92),
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.07),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF0E8C55,
                                  ).withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.receipt_long,
                                  color: Color(0xFF0E8C55),
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      fecha,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: Color(0xFF004D2C),
                                      ),
                                    ),
                                    if (hora.isNotEmpty)
                                      Text(
                                        'Registrado a las $hora',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.black45,
                                        ),
                                      ),
                                    Text(
                                      '${items.length} material${items.length > 1 ? 'es' : ''}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.black45,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '+$puntosDelDia pts',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: Color(0xFF0E8C55),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Icon(
                                    Icons.arrow_forward_ios,
                                    size: 13,
                                    color: Colors.black38,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 20),
                  ] else ...[
                    Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.88),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 44,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Aún no tienes visitas registradas.',
                            style: TextStyle(
                              color: Colors.black45,
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _cerrarSesion(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Cerrar sesión'),
        content: const Text('¿Estás seguro que deseas cerrar sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.popUntil(context, (route) => route.isFirst);
              }
            },
            child: const Text(
              'Cerrar sesión',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Widget auxiliar para estadísticas ──────────────────────────────
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(fontSize: 10, color: Colors.black45),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
