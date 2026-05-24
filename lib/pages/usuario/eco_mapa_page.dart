import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../url_launcher_stub.dart'
    if (dart.library.html) '../../url_launcher_web.dart';

class EcoMapaPage extends StatefulWidget {
  const EcoMapaPage({super.key});

  @override
  State<EcoMapaPage> createState() => _EcoMapaPageState();
}

class _EcoMapaPageState extends State<EcoMapaPage>
    with SingleTickerProviderStateMixin {
  static const LatLng _defaultCenter = LatLng(18.4615, -97.3928);
  final MapController _mapController = MapController();
  double _currentZoom = 14.0;
  bool _loadingCentros = true;

  List<Map<String, dynamic>> _recyclingCenters = [];

  late final AnimationController _bounceController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat(reverse: true);

  late final Animation<double> _bounceAnimation =
      Tween<double>(begin: 0.0, end: 14.0).animate(
        CurvedAnimation(parent: _bounceController, curve: Curves.easeInOutSine),
      );

  @override
  void initState() {
    super.initState();
    _cargarCentros();
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  Future<void> _cargarCentros() async {
    setState(() => _loadingCentros = true);
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('centros')
          .get();

      final centros = snapshot.docs
          .map((doc) {
            final data = doc.data();
            return {
              'id': doc.id,
              'name': data['nombre'] as String? ?? 'Centro de Reciclaje',
              'address': data['direccion'] as String? ?? 'Sin dirección',
              'lat': (data['lat'] as num?)?.toDouble() ?? 0.0,
              'lng': (data['lng'] as num?)?.toDouble() ?? 0.0,
              'abierto': data['abierto'] as bool? ?? true,
              'horario': data['horario'] as String? ?? 'No especificado',
              'email': data['email'] as String? ?? '',
              'telefono': data['telefono'] as String? ?? '',
              'materiales':
                  (data['materiales'] as List<dynamic>?)
                      ?.map((m) => m.toString())
                      .toList() ??
                  [],
            };
          })
          .where((c) => c['lat'] != 0.0 && c['lng'] != 0.0)
          .toList();

      setState(() {
        _recyclingCenters = centros;
        _loadingCentros = false;
      });
    } catch (_) {
      setState(() => _loadingCentros = false);
    }
  }

  LatLng get _mapCenter {
    if (_recyclingCenters.isEmpty) return _defaultCenter;
    final lat =
        (_recyclingCenters
            .map((c) => c['lat'] as double)
            .reduce((a, b) => a + b)) /
        _recyclingCenters.length;
    final lng =
        (_recyclingCenters
            .map((c) => c['lng'] as double)
            .reduce((a, b) => a + b)) /
        _recyclingCenters.length;
    return LatLng(lat, lng);
  }

  Future<void> _openGoogleMaps(double lat, double lng) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );
    if (await launchUrlInBrowser(uri)) return;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _zoomIn() {
    setState(() {
      _currentZoom = (_currentZoom + 1).clamp(12.0, 18.0);
      _mapController.move(_mapController.camera.center, _currentZoom);
    });
  }

  void _zoomOut() {
    setState(() {
      _currentZoom = (_currentZoom - 1).clamp(12.0, 18.0);
      _mapController.move(_mapController.camera.center, _currentZoom);
    });
  }

  void _mostrarInfoCentro(Map<String, dynamic> center) {
    final materiales = center['materiales'] as List<String>;
    final abierto = center['abierto'] as bool;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Línea superior decorativa
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Nombre y badge abierto/cerrado
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    center['name'] as String,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF004D2C),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: abierto
                        ? const Color(0xFF0E8C55).withOpacity(0.12)
                        : Colors.red.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    abierto ? 'ABIERTO' : 'CERRADO',
                    style: TextStyle(
                      color: abierto
                          ? const Color(0xFF0E8C55)
                          : Colors.redAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Dirección
            _infoFila(Icons.location_on_outlined, center['address'] as String),
            const SizedBox(height: 8),

            // Horario
            if ((center['horario'] as String).isNotEmpty) ...[
              _infoFila(Icons.schedule_outlined, center['horario'] as String),
              const SizedBox(height: 8),
            ],

            // Email
            if ((center['email'] as String).isNotEmpty) ...[
              _infoFila(Icons.email_outlined, center['email'] as String),
              const SizedBox(height: 8),
            ],

            // Teléfono
            if ((center['telefono'] as String).isNotEmpty) ...[
              _infoFila(Icons.phone_outlined, center['telefono'] as String),
              const SizedBox(height: 8),
            ],

            // Materiales
            if (materiales.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'MATERIALES ACEPTADOS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0E8C55),
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: materiales.map((m) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E8C55).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      m,
                      style: const TextStyle(
                        color: Color(0xFF0E8C55),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: 20),

            // Botón Google Maps
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _openGoogleMaps(
                    center['lat'] as double,
                    center['lng'] as double,
                  );
                },
                icon: const Icon(Icons.map_outlined, color: Colors.white),
                label: const Text(
                  'Abrir en Google Maps',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0E8C55),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _infoFila(IconData icon, String texto) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF0E8C55)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texto,
            style: const TextStyle(fontSize: 13, color: Colors.black87),
          ),
        ),
      ],
    );
  }

  Marker _buildMarker(Map<String, dynamic> center) {
    final abierto = center['abierto'] as bool;
    return Marker(
      width: 50,
      height: 65,
      point: LatLng(center['lat'] as double, center['lng'] as double),
      child: GestureDetector(
        onTap: () => _mostrarInfoCentro(center),
        child: AnimatedBuilder(
          animation: _bounceAnimation,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, -_bounceAnimation.value),
              child: child,
            );
          },
          child: Icon(
            Icons.location_on,
            color: abierto ? Colors.red[700] : Colors.grey,
            size: 48,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 209, 209, 209),
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF0BBE4B),
                    Color.fromARGB(255, 243, 244, 248),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Image.asset(
              'assets/fondo_usuario.png',
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),
          Positioned.fill(
            child: Container(color: Colors.black.withOpacity(0.08)),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── TÍTULO ───────────────────────────────────────
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ECO-MAPA',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'CENTROS DE RECICLAJE CERCANOS',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // ── MAPA ─────────────────────────────────────────
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _loadingCentros
                                    ? 'Cargando centros...'
                                    : '${_recyclingCenters.length} centro(s) encontrado(s)',
                                style: TextStyle(
                                  color: Colors.grey[800],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: _cargarCentros,
                              child: const Icon(
                                Icons.refresh,
                                color: Color(0xFF0E8C55),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.location_on, color: Colors.green),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 320,
                          child: _loadingCentros
                              ? const Center(
                                  child: CircularProgressIndicator(
                                    color: Color(0xFF0E8C55),
                                  ),
                                )
                              : Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(22),
                                      child: FlutterMap(
                                        mapController: _mapController,
                                        options: MapOptions(
                                          initialCenter: _mapCenter,
                                          initialZoom: _currentZoom,
                                          maxZoom: 18.0,
                                          minZoom: 12.0,
                                        ),
                                        children: [
                                          TileLayer(
                                            urlTemplate:
                                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                            userAgentPackageName:
                                                'com.example.ecochaak',
                                          ),
                                          MarkerLayer(
                                            markers: _recyclingCenters
                                                .map(_buildMarker)
                                                .toList(),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Positioned(
                                      top: 12,
                                      right: 12,
                                      child: Column(
                                        children: [
                                          _zoomButton('+', _zoomIn),
                                          const SizedBox(height: 8),
                                          _zoomButton('-', _zoomOut),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.info, color: Colors.green),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Toca los marcadores para ver horarios, materiales aceptados y más.',
                                  style: TextStyle(
                                    color: Colors.green[800],
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── LISTA DE CENTROS ──────────────────────────────
                  if (!_loadingCentros && _recyclingCenters.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        'CENTROS DISPONIBLES',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ..._recyclingCenters.map((center) {
                      final abierto = center['abierto'] as bool;
                      final materiales = center['materiales'] as List<String>;
                      return GestureDetector(
                        onTap: () => _mostrarInfoCentro(center),
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 5,
                          ),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.95),
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.06),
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
                                  color: abierto
                                      ? const Color(
                                          0xFF0E8C55,
                                        ).withOpacity(0.12)
                                      : Colors.grey.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.recycling,
                                  color: abierto
                                      ? const Color(0xFF0E8C55)
                                      : Colors.grey,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      center['name'] as String,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: Color(0xFF004D2C),
                                      ),
                                    ),
                                    Text(
                                      center['address'] as String,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black45,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (materiales.isNotEmpty)
                                      Text(
                                        materiales.take(3).join(' • '),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: const Color(
                                            0xFF0E8C55,
                                          ).withOpacity(0.8),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                              ),
                              Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: abierto
                                          ? const Color(
                                              0xFF0E8C55,
                                            ).withOpacity(0.12)
                                          : Colors.red.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      abierto ? 'ABIERTO' : 'CERRADO',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: abierto
                                            ? const Color(0xFF0E8C55)
                                            : Colors.redAccent,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Icon(
                                    Icons.arrow_forward_ios,
                                    size: 12,
                                    color: Colors.black38,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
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

  Widget _zoomButton(String label, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 4,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0E8C55),
            ),
          ),
        ),
      ),
    );
  }
}
