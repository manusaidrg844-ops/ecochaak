
flutter run -d chrome --web-port 54631

// Clase matemática para dibujar la onda del encabezado de forma fluida
class WaveHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.lineTo(0, size.height - 60);

    // Primer punto de control para la bajada de la curva
    var firstControlPoint = Offset(size.width * 0.3, size.height - 70);
    var firstEndPoint = Offset(size.width * 0.65, size.height - 35);
    path.quadraticBezierTo(
      firstControlPoint.dx,
      firstControlPoint.dy, // ¡CORREGIDO! Cambiado de .indigo a .dy
      firstEndPoint.dx,
      firstEndPoint.dy,
    );

    // Segundo punto de control para la subida suave del lado derecho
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