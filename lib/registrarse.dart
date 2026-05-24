import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
import 'pages/usuario/inicio_page.dart';
import 'pages/usuario/eco_mapa_page.dart';
import 'pages/usuario/hacer_page.dart';
import 'pages/usuario/eco_creatividad_page.dart';
import 'pages/usuario/eco_perfil_page.dart';
import 'pages/centro/centro_resumen_page.dart';
import 'pages/centro/centro_escanear_page.dart';
import 'pages/centro/centro_materiales_page.dart';
import 'pages/centro/centro_detalle_page.dart';

class RegistrarsePage extends StatefulWidget {
  const RegistrarsePage({super.key});

  @override
  State<RegistrarsePage> createState() => _RegistrarsePageState();
}

class _RegistrarsePageState extends State<RegistrarsePage> {
  bool _isLoginMode = true;

  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _apellidoController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  String _tipoUsuario = 'Ciudadano';

  bool _validarCamposCorreo() {
    if (_isLoginMode) {
      if (_emailController.text.trim().isEmpty ||
          _passwordController.text.trim().isEmpty) {
        _mostrarError("Por favor, llena el correo y la contraseña");
        return false;
      }
    } else {
      if (_nombreController.text.trim().isEmpty ||
          _apellidoController.text.trim().isEmpty ||
          _emailController.text.trim().isEmpty ||
          _passwordController.text.trim().isEmpty) {
        _mostrarError("Por favor, llena todos los campos del formulario");
        return false;
      }
      if (_passwordController.text != _confirmPasswordController.text) {
        _mostrarError("Las contraseñas no coinciden");
        return false;
      }
    }
    return true;
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.redAccent),
    );
  }

  void _mostrarExito(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.green),
    );
  }

  Future<void> _guardarUsuarioEnFirestore({required bool isRegistro}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final Map<String, dynamic> datos = {
      'uid': user.uid,
      'email': user.email ?? _emailController.text.trim(),
      'provider': 'email',
      'fotoUrl': '',
      'fechaRegistro': FieldValue.serverTimestamp(),
      'centroId': user.uid,
    };

    int? puntosIniciales;
    if (isRegistro) {
      puntosIniciales = Random().nextInt(11) + 5;
      datos['puntos'] = puntosIniciales;
      datos['tipoUsuario'] = _tipoUsuario.toLowerCase();
    }

    if (_nombreController.text.trim().isNotEmpty) {
      datos['nombre'] = _nombreController.text.trim();
    }
    if (_apellidoController.text.trim().isNotEmpty) {
      datos['apellido'] = _apellidoController.text.trim();
    }

    await FirebaseFirestore.instance
        .collection('usuarios')
        .doc(user.uid)
        .set(datos, SetOptions(merge: !isRegistro));

    if (isRegistro && mounted && puntosIniciales != null) {
      _mostrarExito(
        "¡Felicidades! Has ganado $puntosIniciales puntos por registrarte.",
      );
      await Future.delayed(const Duration(seconds: 2));
    }

    await _irAVentanaSegunTipo();
  }

  Future<void> _autenticarConCorreo() async {
    if (!_validarCamposCorreo()) return;

    try {
      if (_isLoginMode) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
        await _guardarUsuarioEnFirestore(isRegistro: false);
      } else {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
        await _guardarUsuarioEnFirestore(isRegistro: true);
      }
    } catch (e) {
      _mostrarError("Error: ${e.toString()}");
    }
  }

  Future<void> _irAVentanaSegunTipo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();
      final data = doc.data();
      final tipo =
          (data?['tipoUsuario'] as String?)?.toLowerCase() ??
          _tipoUsuario.toLowerCase();

      if (!mounted) return;

      if (tipo == 'centro' || tipo == 'recicladora') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const CentroHomePage()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomePage()),
        );
      }
    } catch (_) {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/fondouno.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          Container(color: Colors.black.withOpacity(0.3)),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 20,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 20),
                    Text(
                      _isLoginMode ? "INICIO DE SESIÓN" : "CREAR CUENTA",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2.5,
                      ),
                    ),
                    const SizedBox(height: 30),
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.2),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.black26,
                              borderRadius: BorderRadius.circular(25),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => setState(
                                      () => _tipoUsuario = 'Ciudadano',
                                    ),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: _tipoUsuario == 'Ciudadano'
                                            ? const Color(0xFF00C853)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(25),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        "Ciudadano",
                                        style: TextStyle(
                                          color: _tipoUsuario == 'Ciudadano'
                                              ? Colors.white
                                              : Colors.white60,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () =>
                                        setState(() => _tipoUsuario = 'Centro'),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: _tipoUsuario == 'Centro'
                                            ? const Color(0xFF00C853)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(25),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        "Centro de Reciclaje",
                                        style: TextStyle(
                                          color: _tipoUsuario == 'Centro'
                                              ? Colors.white
                                              : Colors.white60,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (!_isLoginMode) ...[
                            _inputField(
                              controller: _nombreController,
                              label: "Nombre(s)",
                              icon: Icons.person,
                            ),
                            const SizedBox(height: 12),
                            _inputField(
                              controller: _apellidoController,
                              label: "Apellidos",
                              icon: Icons.person_outline,
                            ),
                            const SizedBox(height: 12),
                          ],
                          _inputField(
                            controller: _emailController,
                            label: "Correo electrónico",
                            icon: Icons.email,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 12),
                          _inputField(
                            controller: _passwordController,
                            label: "Contraseña",
                            icon: Icons.lock,
                            obscureText: true,
                          ),
                          const SizedBox(height: 12),
                          if (!_isLoginMode) ...[
                            _inputField(
                              controller: _confirmPasswordController,
                              label: "Confirmar contraseña",
                              icon: Icons.lock_clock_outlined,
                              obscureText: true,
                            ),
                            const SizedBox(height: 12),
                          ],
                          const SizedBox(height: 20),
                          ElevatedButton(
                            onPressed: _autenticarConCorreo,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00C853),
                              minimumSize: const Size(double.infinity, 50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                              elevation: 3,
                            ),
                            child: Text(
                              _isLoginMode
                                  ? 'ENTRAR CON CORREO'
                                  : 'REGISTRAR CON CORREO',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 25),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _isLoginMode = !_isLoginMode;
                        });
                      },
                      child: Text(
                        _isLoginMode
                            ? "¿No tienes cuenta? Regístrate aquí"
                            : "¿Ya tienes una cuenta? Inicia Sesión",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: Colors.white70),
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.black.withOpacity(0.25),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Colors.white30),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFF00C853), width: 2),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const InicioPage(),
      const EcoMapaPage(),
      const HacerPage(),
      const EcoCreatividadPage(),
      const EcoPerfilPage(),
    ];

    return Scaffold(
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: const Color(0xFF004D2C),
        unselectedItemColor: Colors.black54,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        type: BottomNavigationBarType.fixed,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Inicio'),
          BottomNavigationBarItem(icon: Icon(Icons.location_on), label: 'Mapa'),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline),
            label: 'Hacer',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.lightbulb),
            label: 'Creatividad',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}

class CentroHomePage extends StatefulWidget {
  const CentroHomePage({super.key});

  @override
  State<CentroHomePage> createState() => _CentroHomePageState();
}

class _CentroHomePageState extends State<CentroHomePage> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const CentroResumenPage(),
      const CentroEscanearPage(),
      const CentroEstadisticasPage(),
      const CentroConfigPage(),
    ];

    return Scaffold(
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: const Color(0xFF004D2C),
        unselectedItemColor: Colors.black54,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        type: BottomNavigationBarType.fixed,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Resumen',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner),
            label: 'Escanear',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.pie_chart),
            label: 'Materiales',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.location_on),
            label: 'Detalle',
          ),
        ],
      ),
    );
  }
}
