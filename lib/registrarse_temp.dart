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
  bool _isLoading = false;

  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _apellidoController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  String _tipoUsuario = 'Ciudadano';

  void _mostrarMensaje(String mensaje, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
      ),
    );
  }

  bool _validarCampos() {
    if (_isLoginMode) {
      if (_emailController.text.trim().isEmpty ||
          _passwordController.text.trim().isEmpty) {
        _mostrarMensaje("Por favor, llena el correo y la contraseña");
        return false;
      }
    } else {
      if (_nombreController.text.trim().isEmpty ||
          _apellidoController.text.trim().isEmpty ||
          _emailController.text.trim().isEmpty ||
          _passwordController.text.trim().isEmpty) {
        _mostrarMensaje("Por favor, llena todos los campos del formulario");
        return false;
      }
      if (_passwordController.text != _confirmPasswordController.text) {
        _mostrarMensaje("Las contraseñas no coinciden");
        return false;
      }
      if (_passwordController.text.length < 6) {
        _mostrarMensaje("La contraseña debe tener al menos 6 caracteres");
        return false;
      }
    }
    return true;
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
      _mostrarMensaje(
        "¡Felicidades! Has ganado $puntosIniciales puntos por registrarte.",
        isError: false,
      );
      await Future.delayed(const Duration(seconds: 2));
    }
  }

  Future<void> _autenticarConCorreo() async {
    if (!_validarCampos()) return;
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      if (_isLoginMode) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
        await _guardarUsuarioEnFirestore(isRegistro: false);
        _mostrarMensaje("Inicio de sesión exitoso", isError: false);
      } else {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
        await _guardarUsuarioEnFirestore(isRegistro: true);
      }
      await _irAVentanaSegunTipo();
    } on FirebaseAuthException catch (e) {
      String mensaje = "Error: ";
      switch (e.code) {
        case 'user-not-found':
          mensaje = "No existe una cuenta con este correo";
          break;
        case 'wrong-password':
          mensaje = "Contraseña incorrecta";
          break;
        case 'email-already-in-use':
          mensaje = "Este correo ya está registrado";
          break;
        case 'invalid-email':
          mensaje = "Correo electrónico inválido";
          break;
        case 'weak-password':
          mensaje = "La contraseña es muy débil";
          break;
        default:
          mensaje = e.message ?? "Error desconocido";
      }
      _mostrarMensaje(mensaje);
    } catch (e) {
      _mostrarMensaje("Error: ${e.toString()}");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _irAVentanaSegunTipo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (!mounted) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();
      final data = doc.data();
      final tipo =
          (data?['tipoUsuario'] as String?)?.toLowerCase() ??
          _tipoUsuario.toLowerCase();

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
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
              child: Column(
                children: [
                  const SizedBox(height: 15),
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
                  const SizedBox(height: 20),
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
                          onPressed: _isLoading ? null : _autenticarConCorreo,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00C853),
                            minimumSize: const Size(double.infinity, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                            elevation: 3,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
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
                        _isLoading = false;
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
                ],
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
