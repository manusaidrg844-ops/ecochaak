import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;

class CentroConfigPage extends StatefulWidget {
  const CentroConfigPage({super.key});

  @override
  State<CentroConfigPage> createState() => _CentroConfigPageState();
}

class _CentroConfigPageState extends State<CentroConfigPage> {
  bool _loading = true;
  bool _guardando = false;
  bool _cerrandoSesion = false;
  String _centroId = '';

  final _nombreCtrl = TextEditingController();
  final _direccionCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _horarioCtrl = TextEditingController();

  final MapController _mapController = MapController();
  static const LatLng _defaultCenter = LatLng(18.4615, -97.3928);
  LatLng _pinLocation = _defaultCenter;
  bool _mapReady = false;

  final _busquedaCtrl = TextEditingController();
  List<Map<String, dynamic>> _sugerencias = [];
  bool _buscando = false;

  bool _estaAbierto = true;

  final List<String> _todosLosMateriales = [
    'PET',
    'Vidrio',
    'Aluminio',
    'Cartón',
    'Papel',
    'Electrónicos',
    'Metal',
    'Plástico',
  ];
  Set<String> _materialesSeleccionados = {};

  List<Map<String, dynamic>> _areas = [];
  final List<String> _areasDefault = [
    'Contenedor PET',
    'Contenedor Vidrio',
    'Contenedor Aluminio',
    'Contenedor Cartón',
    'Área de Clasificación',
    'Almacén Temporal',
  ];

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _direccionCtrl.dispose();
    _emailCtrl.dispose();
    _telefonoCtrl.dispose();
    _horarioCtrl.dispose();
    _busquedaCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();
      final centroId = userDoc.data()?['centroId'] as String? ?? user.uid;
      setState(() => _centroId = centroId);

      final centroDoc = await FirebaseFirestore.instance
          .collection('centros')
          .doc(centroId)
          .get();

      if (centroDoc.exists) {
        final data = centroDoc.data()!;
        _nombreCtrl.text = data['nombre'] as String? ?? '';
        _direccionCtrl.text = data['direccion'] as String? ?? '';
        _emailCtrl.text = data['email'] as String? ?? '';
        _telefonoCtrl.text = data['telefono'] as String? ?? '';
        _horarioCtrl.text = data['horario'] as String? ?? '';

        final lat = (data['lat'] as num?)?.toDouble();
        final lng = (data['lng'] as num?)?.toDouble();
        if (lat != null && lng != null) {
          _pinLocation = LatLng(lat, lng);
        }

        _estaAbierto = data['abierto'] as bool? ?? true;

        final matsRaw = data['materiales'] as List<dynamic>? ?? [];
        _materialesSeleccionados = matsRaw.map((m) => m.toString()).toSet();

        final areasRaw = data['areas'] as List<dynamic>? ?? [];
        if (areasRaw.isNotEmpty) {
          _areas = areasRaw
              .map((a) => Map<String, dynamic>.from(a as Map))
              .toList();
        } else {
          _areas = _areasDefault
              .map((n) => {'nombre': n, 'porcentaje': 0})
              .toList();
        }
      } else {
        _areas = _areasDefault
            .map((n) => {'nombre': n, 'porcentaje': 0})
            .toList();
        _materialesSeleccionados = {'PET', 'Vidrio', 'Aluminio', 'Cartón'};
      }

      setState(() {
        _loading = false;
        _mapReady = true;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _buscarDireccion(String query) async {
    if (query.trim().length < 3) {
      setState(() => _sugerencias = []);
      return;
    }
    setState(() => _buscando = true);
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search'
        '?q=${Uri.encodeQueryComponent(query)}'
        '&format=json&addressdetails=1&limit=5&countrycodes=mx',
      );
      final response = await http.get(
        uri,
        headers: {'Accept-Language': 'es', 'User-Agent': 'EcoChaak/1.0'},
      );
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        setState(() {
          _sugerencias = data
              .map(
                (e) => {
                  'display': e['display_name'] as String,
                  'lat': double.parse(e['lat'] as String),
                  'lng': double.parse(e['lon'] as String),
                },
              )
              .toList();
        });
      }
    } catch (_) {
    } finally {
      setState(() => _buscando = false);
    }
  }

  void _seleccionarSugerencia(Map<String, dynamic> lugar) {
    final lat = lugar['lat'] as double;
    final lng = lugar['lng'] as double;
    setState(() {
      _pinLocation = LatLng(lat, lng);
      _busquedaCtrl.text = lugar['display'] as String;
      _sugerencias = [];
    });
    _mapController.move(_pinLocation, 16.0);
  }

  Future<void> _guardarCambios() async {
    if (_nombreCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El nombre del centro es obligatorio')),
      );
      return;
    }

    setState(() => _guardando = true);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final datos = {
        'nombre': _nombreCtrl.text.trim(),
        'direccion': _direccionCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'telefono': _telefonoCtrl.text.trim(),
        'horario': _horarioCtrl.text.trim(),
        'abierto': _estaAbierto,
        'materiales': _materialesSeleccionados.toList(),
        'areas': _areas,
        'lat': _pinLocation.latitude,
        'lng': _pinLocation.longitude,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('centros')
          .doc(_centroId)
          .set(datos, SetOptions(merge: true));

      await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .update({'nombreCentro': _nombreCtrl.text.trim()});

      if (mounted) {
        setState(() => _guardando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('¡Cambios guardados exitosamente!'),
            backgroundColor: Color(0xFF0E8C55),
          ),
        );
      }
    } catch (e) {
      setState(() => _guardando = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error al guardar: $e')));
      }
    }
  }

  Future<void> _cerrarSesion() async {
    setState(() => _cerrandoSesion = true);
    try {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
      }
    } catch (e) {
      setState(() => _cerrandoSesion = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error al cerrar sesión: $e')));
    }
  }

  void _mostrarDialogoCerrarSesion() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Cerrar Sesión'),
        content: const Text('¿Estás seguro de que deseas cerrar sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _cerrarSesion();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Cerrar Sesión'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0FAF4),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF0E8C55)),
            )
          : SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF2BB673), Color(0xFF0E8C55)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'CONFIGURACIÓN DEL CENTRO',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _nombreCtrl.text.isEmpty
                              ? 'Configura tu centro de reciclaje'
                              : _nombreCtrl.text,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _seccion('INFORMACIÓN DEL CENTRO'),
                        _campo(
                          controller: _nombreCtrl,
                          label: 'Nombre del centro',
                          icon: Icons.store_outlined,
                        ),
                        _campo(
                          controller: _direccionCtrl,
                          label: 'Dirección visible (texto)',
                          icon: Icons.location_on_outlined,
                        ),

                        const SizedBox(height: 8),
                        _seccion('CONTACTO'),
                        _campo(
                          controller: _emailCtrl,
                          label: 'Email',
                          icon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        _campo(
                          controller: _telefonoCtrl,
                          label: 'Teléfono',
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                        ),

                        const SizedBox(height: 8),
                        _seccion('HORARIO'),
                        _campo(
                          controller: _horarioCtrl,
                          label: 'Horario (ej: Lun-Vie: 8am-5pm, Sáb: 9am-2pm)',
                          icon: Icons.schedule_outlined,
                          maxLines: 3,
                        ),

                        const SizedBox(height: 8),
                        _seccion('UBICACIÓN EN EL MAPA'),
                        const Text(
                          'Busca tu colonia, calle o lugar y mueve el pin para ajustar la posición exacta.',
                          style: TextStyle(fontSize: 12, color: Colors.black45),
                        ),
                        const SizedBox(height: 10),

                        TextField(
                          controller: _busquedaCtrl,
                          decoration: InputDecoration(
                            hintText:
                                'Buscar (ej: Col. Emiliano Zapata, Tehuacán)',
                            prefixIcon: const Icon(
                              Icons.search,
                              color: Color(0xFF0E8C55),
                              size: 20,
                            ),
                            suffixIcon: _buscando
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Color(0xFF0E8C55),
                                      ),
                                    ),
                                  )
                                : _busquedaCtrl.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.clear,
                                      size: 18,
                                      color: Colors.black38,
                                    ),
                                    onPressed: () {
                                      _busquedaCtrl.clear();
                                      setState(() => _sugerencias = []);
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: Colors.grey.shade200,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: Colors.grey.shade200,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFF0E8C55),
                                width: 1.5,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                          onChanged: _buscarDireccion,
                        ),

                        if (_sugerencias.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.grey.shade200),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.06),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              children: _sugerencias.asMap().entries.map((
                                entry,
                              ) {
                                final idx = entry.key;
                                final lugar = entry.value;
                                return InkWell(
                                  onTap: () => _seleccionarSugerencia(lugar),
                                  borderRadius: BorderRadius.circular(
                                    idx == 0
                                        ? 14
                                        : idx == _sugerencias.length - 1
                                        ? 14
                                        : 0,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.place_outlined,
                                          color: Color(0xFF0E8C55),
                                          size: 18,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            lugar['display'] as String,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.black87,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),

                        const SizedBox(height: 10),

                        Container(
                          height: 280,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Stack(
                              children: [
                                FlutterMap(
                                  mapController: _mapController,
                                  options: MapOptions(
                                    initialCenter: _pinLocation,
                                    initialZoom: 15.0,
                                    maxZoom: 19.0,
                                    minZoom: 10.0,
                                    onTap: (tapPos, latlng) {
                                      setState(() => _pinLocation = latlng);
                                    },
                                  ),
                                  children: [
                                    TileLayer(
                                      urlTemplate:
                                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                      userAgentPackageName:
                                          'com.example.ecochaak',
                                    ),
                                    MarkerLayer(
                                      markers: [
                                        Marker(
                                          width: 48,
                                          height: 56,
                                          point: _pinLocation,
                                          child: const Icon(
                                            Icons.location_on,
                                            color: Color(0xFF0E8C55),
                                            size: 48,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Positioned(
                                  bottom: 10,
                                  left: 10,
                                  right: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.92),
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.08),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.touch_app,
                                          size: 16,
                                          color: Color(0xFF0E8C55),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            'Toca el mapa para mover el pin exactamente a tu ubicación',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey[700],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 10,
                                  right: 10,
                                  child: Column(
                                    children: [
                                      _zoomBtn('+', () {
                                        final cam = _mapController.camera;
                                        _mapController.move(
                                          cam.center,
                                          (cam.zoom + 1).clamp(10, 19),
                                        );
                                      }),
                                      const SizedBox(height: 6),
                                      _zoomBtn('-', () {
                                        final cam = _mapController.camera;
                                        _mapController.move(
                                          cam.center,
                                          (cam.zoom - 1).clamp(10, 19),
                                        );
                                      }),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0E8C55).withOpacity(0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.gps_fixed,
                                size: 14,
                                color: Color(0xFF0E8C55),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Pin: ${_pinLocation.latitude.toStringAsFixed(5)}, ${_pinLocation.longitude.toStringAsFixed(5)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF0E8C55),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),
                        _seccion('ESTADO ACTUAL'),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.power_settings_new,
                                color: Color(0xFF0E8C55),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'ABIERTO',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      'Controla la disponibilidad del centro',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.black45,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: _estaAbierto,
                                onChanged: (v) =>
                                    setState(() => _estaAbierto = v),
                                activeThumbColor: const Color(0xFF0E8C55),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),
                        _seccion('MATERIALES ACEPTADOS'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _todosLosMateriales.map((m) {
                            final seleccionado = _materialesSeleccionados
                                .contains(m);
                            return GestureDetector(
                              onTap: () => setState(() {
                                if (seleccionado) {
                                  _materialesSeleccionados.remove(m);
                                } else {
                                  _materialesSeleccionados.add(m);
                                }
                              }),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: seleccionado
                                      ? const Color(0xFF0E8C55)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(30),
                                  border: Border.all(
                                    color: seleccionado
                                        ? const Color(0xFF0E8C55)
                                        : Colors.grey.shade300,
                                  ),
                                ),
                                child: Text(
                                  m,
                                  style: TextStyle(
                                    color: seleccionado
                                        ? Colors.white
                                        : Colors.black54,
                                    fontWeight: seleccionado
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 16),
                        _seccion('ESTADO DE ÁREAS (%)'),
                        const Text(
                          'Actualiza el porcentaje de llenado de cada área.',
                          style: TextStyle(fontSize: 12, color: Colors.black45),
                        ),
                        const SizedBox(height: 10),
                        ..._areas.asMap().entries.map((entry) {
                          final i = entry.key;
                          final area = entry.value;
                          final nombre = area['nombre'] as String? ?? 'Área';
                          final pct =
                              (area['porcentaje'] as num?)?.toInt() ?? 0;
                          final color = pct >= 80
                              ? const Color(0xFFE74C3C)
                              : pct >= 50
                              ? const Color(0xFFF5A623)
                              : const Color(0xFF2BB673);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      nombre,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: color.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '$pct%',
                                        style: TextStyle(
                                          color: color,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Slider(
                                  value: pct.toDouble(),
                                  min: 0,
                                  max: 100,
                                  divisions: 20,
                                  activeColor: color,
                                  inactiveColor: Colors.grey.shade200,
                                  onChanged: (v) => setState(
                                    () => _areas[i]['porcentaje'] = v.toInt(),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),

                        const SizedBox(height: 20),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _guardando ? null : _guardarCambios,
                            icon: _guardando
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.save_outlined,
                                    color: Colors.white,
                                  ),
                            label: Text(
                              _guardando ? 'Guardando...' : 'GUARDAR CAMBIOS',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0E8C55),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _cerrandoSesion
                                ? null
                                : _mostrarDialogoCerrarSesion,
                            icon: _cerrandoSesion
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.logout, color: Colors.white),
                            label: Text(
                              _cerrandoSesion ? 'Cerrando...' : 'CERRAR SESIÓN',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                          ),
                        ),

                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _seccion(String titulo) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Text(
        titulo,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Color(0xFF0E8C55),
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _campo({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: const Color(0xFF0E8C55), size: 20),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF0E8C55), width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _zoomBtn(String label, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 3,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0E8C55),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
