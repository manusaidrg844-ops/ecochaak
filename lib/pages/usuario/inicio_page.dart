import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class InicioPage extends StatefulWidget {
  const InicioPage({super.key});

  @override
  State<InicioPage> createState() => _InicioPageState();
}

class _InicioPageState extends State<InicioPage> {
  String _userName = 'Usuario';

  @override
  void initState() {
    super.initState();
    _cargarNombreUsuario();
  }

  Future<void> _cargarNombreUsuario() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();

      final userData = doc.data();
      final nombre = _nombreDesdeDatos(userData, user);

      setState(() {
        _userName = nombre;
      });
    } catch (_) {
      // Mantener nombre por defecto si falla la lectura
    }
  }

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

  Widget _buildHeader({required String title}) {
    return ClipPath(
      clipper: WaveHeaderClipper(),
      child: Container(
        width: double.infinity,
        height: 290,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2BB673), Color(0xFF0E8C55)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '"TRANSFORMA TUS RESIDUOS EN RECURSOS"',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 35),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String label,
    required IconData icon,
    required Color color,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.black87, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  textAlign: TextAlign.justify,
                  style: TextStyle(
                    color: Colors.grey[800],
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F8),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 80),
        child: Column(
          children: [
            _buildHeader(title: 'HOLA, $_userName!'),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'SABIAS QUE....',
                style: TextStyle(
                  color: Colors.black87,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.3,
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 15,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildSectionCard(
                    label: 'RECICLAR',
                    icon: Icons.recycling,
                    color: const Color(0xFFE8F9E7),
                    description:
                        'Convierte envases, papel y vidrio en nuevos productos. El reciclaje reduce hasta un 70% de energía comparado con la producción desde materia prima virgen y evita que toneladas de residuos contaminen ríos, suelos y la atmósfera.',
                  ),
                  const SizedBox(height: 12),
                  _buildSectionCard(
                    label: 'REUTILIZAR',
                    icon: Icons.autorenew,
                    color: const Color(0xFFF0F9E7),
                    description:
                        'Darle una segunda vida a objetos como frascos, ropa o muebles. Reutilizar reduce el consumo de recursos, prolonga la vida útil de los materiales y fomenta ideas creativas para transformar residuos en soluciones sostenibles.',
                  ),
                  const SizedBox(height: 12),
                  _buildSectionCard(
                    label: 'REDUCIR',
                    icon: Icons.wind_power,
                    color: const Color(0xFFFFF5E1),
                    description:
                        'Evita productos de un solo uso, elige envases reutilizables y compra solo lo necesario. Reducir es la acción más poderosa porque disminuye la basura, la huella de carbono y protege ecosistemas enteros al consumir menos recursos.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WaveHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.lineTo(0, size.height - 60);

    var firstControlPoint = Offset(size.width * 0.3, size.height - 70);
    var firstEndPoint = Offset(size.width * 0.65, size.height - 35);
    path.quadraticBezierTo(
      firstControlPoint.dx,
      firstControlPoint.dy,
      firstEndPoint.dx,
      firstEndPoint.dy,
    );

    var secondControlPoint = Offset(size.width * 0.85, size.height - 10);
    var secondEndPoint = Offset(size.width, size.height - 40);
    path.quadraticBezierTo(
      secondControlPoint.dx,
      secondControlPoint.dy,
      secondEndPoint.dx,
      secondEndPoint.dy,
    );

    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
