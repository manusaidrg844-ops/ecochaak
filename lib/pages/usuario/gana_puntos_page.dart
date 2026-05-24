import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class GanaPuntosPage extends StatefulWidget {
  const GanaPuntosPage({super.key});

  @override
  State<GanaPuntosPage> createState() => _GanaPuntosPageState();
}

class _GanaPuntosPageState extends State<GanaPuntosPage> {
  String _userId5 = '-----';
  String _userName = '';
  bool _loadingUser = true;

  // Items pendientes de confirmar (los pone la recicladora en Firestore)
  List<Map<String, dynamic>> _itemsPendientes = [];
  bool _loadingItems = false;
  bool _confirmando = false;

  @override
  void initState() {
    super.initState();
    _cargarUsuario();
  }

  /// Obtiene los primeros 5 caracteres del UID como ID visible
  Future<void> _cargarUsuario() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _loadingUser = false);
      return;
    }

    // ID de 5 dígitos = primeros 5 caracteres del UID en mayúsculas
    final id5 = user.uid.substring(0, 5).toUpperCase();

    try {
      final doc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();
      final data = doc.data();
      final nombre = (data?['nombre'] as String?)?.trim() ?? '';
      final apellido = (data?['apellido'] as String?)?.trim() ?? '';
      setState(() {
        _userId5 = id5;
        _userName = nombre.isNotEmpty
            ? '$nombre${apellido.isNotEmpty ? ' $apellido' : ''}'
            : user.displayName ?? user.email?.split('@').first ?? 'Usuario';
        _loadingUser = false;
      });
    } catch (_) {
      setState(() {
        _userId5 = id5;
        _loadingUser = false;
      });
    }

    // Cargar items pendientes de confirmar para este usuario
    await _cargarItemsPendientes(user.uid);
  }

  Future<void> _cargarItemsPendientes(String uid) async {
    setState(() => _loadingItems = true);
    try {
      // La recicladora guarda entregas pendientes en la colección
      // 'entregas_pendientes' con campo 'usuarioId' = primeros 5 del UID
      final id5 = uid.substring(0, 5).toUpperCase();
      final snapshot = await FirebaseFirestore.instance
          .collection('entregas_pendientes')
          .where('usuarioId', isEqualTo: id5)
          .where('confirmado', isEqualTo: false)
          .get();

      final items = snapshot.docs.map((doc) {
        return {'docId': doc.id, ...doc.data()};
      }).toList();

      setState(() {
        _itemsPendientes = items;
        _loadingItems = false;
      });
    } catch (_) {
      setState(() => _loadingItems = false);
    }
  }

  Future<void> _confirmarEntrega() async {
    if (_itemsPendientes.isEmpty) return;
    setState(() => _confirmando = true);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final batch = FirebaseFirestore.instance.batch();
      int totalPuntos = 0;

      for (final item in _itemsPendientes) {
        final docId = item['docId'] as String;
        final puntos = (item['puntos'] as num?)?.toInt() ?? 0;
        totalPuntos += puntos;

        // Marcar como confirmado
        final ref = FirebaseFirestore.instance
            .collection('entregas_pendientes')
            .doc(docId);
        batch.update(ref, {'confirmado': true});

        // Guardar en historial de reciclajes del usuario
        final reciclajeRef = FirebaseFirestore.instance
            .collection('reciclajes')
            .doc();
        batch.set(reciclajeRef, {
          'usuarioId': user.uid,
          'material': item['material'],
          'peso': item['peso'],
          'puntos': puntos,
          'fecha': FieldValue.serverTimestamp(),
        });
      }

      // Sumar puntos al perfil del usuario
      final userRef = FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid);
      batch.update(userRef, {'puntos': FieldValue.increment(totalPuntos)});

      await batch.commit();

      if (mounted) {
        setState(() {
          _itemsPendientes = [];
          _confirmando = false;
        });
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text('¡Puntos ganados!'),
            content: Text(
              'Has confirmado tu entrega y ganado $totalPuntos puntos. ¡Sigue reciclando!',
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0E8C55),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  '¡Genial!',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      setState(() => _confirmando = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error al confirmar: $e')));
      }
    }
  }

  void _rechazarEntrega() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('¿Rechazar entrega?'),
        content: const Text(
          'Si los materiales no son correctos, avisa al centro de reciclaje para que los corrija.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Entrega rechazada. Contacta al centro de reciclaje.',
                  ),
                ),
              );
            },
            child: const Text(
              'Rechazar',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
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
    return Scaffold(
      body: Stack(
        children: [
          // Fondo
          Positioned.fill(
            child: Image.asset('assets/fondo_usuario.png', fit: BoxFit.cover),
          ),
          Positioned.fill(
            child: Container(color: Colors.black.withOpacity(0.15)),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── HEADER ──────────────────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2BB673), Color(0xFF0E8C55)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'GANA PUNTOS!!!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Muestra tu ID en el punto de reciclaje',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── ID DEL USUARIO ───────────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: _loadingUser
                        ? const Center(child: CircularProgressIndicator())
                        : Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF004D2C),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.person,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _userName,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const Text(
                                          'Tu ID de usuario',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.black54,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 18,
                                  horizontal: 16,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF2F6F1),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFF0E8C55),
                                    width: 2,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      _userId5,
                                      style: const TextStyle(
                                        fontSize: 36,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 8,
                                        color: Color(0xFF004D2C),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    GestureDetector(
                                      onTap: () {
                                        Clipboard.setData(
                                          ClipboardData(text: _userId5),
                                        );
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'ID copiado al portapapeles',
                                            ),
                                          ),
                                        );
                                      },
                                      child: const Icon(
                                        Icons.copy,
                                        color: Color(0xFF0E8C55),
                                        size: 22,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'Dale este ID al centro de reciclaje',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.black45,
                                ),
                              ),
                            ],
                          ),
                  ),

                  const SizedBox(height: 24),

                  // ── LISTA DE ITEMS PENDIENTES ────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'LISTA DE MATERIALES',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          final user = FirebaseAuth.instance.currentUser;
                          if (user != null) {
                            _cargarItemsPendientes(user.uid);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.refresh,
                                color: Colors.white,
                                size: 16,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Actualizar',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: _loadingItems
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: CircularProgressIndicator(),
                            ),
                          )
                        : _itemsPendientes.isEmpty
                        ? Column(
                            children: [
                              Icon(
                                Icons.inbox_outlined,
                                size: 48,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'No hay materiales pendientes de confirmar.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.black45,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Cuando vayas al centro de reciclaje, los materiales aparecerán aquí para que los confirmes.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.black38,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              ..._itemsPendientes.map((item) {
                                final material =
                                    item['material'] as String? ?? 'Material';
                                final peso = item['peso'] ?? '0';
                                final puntos =
                                    (item['puntos'] as num?)?.toInt() ?? 0;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _colorMaterial(
                                      material,
                                    ).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: _colorMaterial(
                                        material,
                                      ).withOpacity(0.4),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: _colorMaterial(material),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.recycling,
                                          color: Colors.white,
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              material,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                            Text(
                                              'Peso: $peso kg',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.black54,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            '+$puntos pts',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                              color: _colorMaterial(material),
                                            ),
                                          ),
                                          const Text(
                                            'pendiente',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: Colors.orange,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                  ),

                  // ── BOTONES CONFIRMAR / RECHAZAR ─────────────────
                  if (_itemsPendientes.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.95),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '¿Son correctos los materiales que están en tu lista?',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'SÍ - Presiona el botón verde\nNO - Presiona rechazar',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _confirmando
                                  ? null
                                  : _confirmarEntrega,
                              icon: _confirmando
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.check_circle_outline,
                                      color: Colors.white,
                                    ),
                              label: Text(
                                _confirmando
                                    ? 'Confirmando...'
                                    : 'PRODUCTOS CORRECTOS',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0E8C55),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _confirmando ? null : _rechazarEntrega,
                              icon: const Icon(
                                Icons.cancel_outlined,
                                color: Colors.redAccent,
                              ),
                              label: const Text(
                                'NO SON MIS MATERIALES',
                                style: TextStyle(
                                  color: Colors.redAccent,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.redAccent),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                        ],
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
}
