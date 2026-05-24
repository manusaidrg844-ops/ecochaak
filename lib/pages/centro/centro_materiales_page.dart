import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CentroEstadisticasPage extends StatefulWidget {
  const CentroEstadisticasPage({super.key});

  @override
  State<CentroEstadisticasPage> createState() => _CentroEstadisticasPageState();
}

class _CentroEstadisticasPageState extends State<CentroEstadisticasPage> {
  bool _loading = true;
  String _centroId = '';
  String _centroNombre = '';

  List<double> _kgPorSemana = [0, 0, 0, 0];
  int _totalEntregasMes = 0;
  double _totalKgMes = 0;

  List<Map<String, dynamic>> _areas = [];
  int _areasLlenas = 0;
  int _areasDisponibles = 0;

  List<Map<String, dynamic>> _personasMes = [];

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _loading = true);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      print("Error: No hay usuario autenticado");
      setState(() => _loading = false);
      return;
    }

    try {
      print("UID del usuario: ${user.uid}");

      final userDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();
      final userData = userDoc.data();

      print("Datos del usuario: $userData");

      final centroId = userData?['centroId'] as String?;
      if (centroId == null) {
        print("Error: Usuario no tiene centroId asignado");
        setState(() => _loading = false);
        return;
      }

      final centroNombre = userData?['nombreCentro'] as String? ?? 'Mi Centro';

      print("CentroId: $centroId");
      print("CentroNombre: $centroNombre");

      setState(() {
        _centroId = centroId;
        _centroNombre = centroNombre;
      });

      final now = DateTime.now();
      final inicioMes = DateTime(now.year, now.month, 1);
      final finMes = DateTime(now.year, now.month + 1, 0);

      print("Consultando reciclajes desde: $inicioMes hasta: $finMes");

      final recSnap = await FirebaseFirestore.instance
          .collection('reciclajes')
          .where('centroId', isEqualTo: centroId)
          .where('fecha', isGreaterThanOrEqualTo: Timestamp.fromDate(inicioMes))
          .get();

      print("Reciclajes encontrados: ${recSnap.docs.length}");

      for (var doc in recSnap.docs) {
        print("Reciclaje: ${doc.data()}");
      }

      final epSnap = await FirebaseFirestore.instance
          .collection('entregas_pendientes')
          .where('centroId', isEqualTo: centroId)
          .where(
            'fechaCreacion',
            isGreaterThanOrEqualTo: Timestamp.fromDate(inicioMes),
          )
          .get();

      print("Entregas pendientes encontradas: ${epSnap.docs.length}");

      for (var doc in epSnap.docs) {
        print("Entrega pendiente: ${doc.data()}");
      }

      final Map<String, Map<String, dynamic>> personaMap = {};
      List<double> kgSemana = [0, 0, 0, 0];
      double totalKg = 0;
      int totalEntregas = 0;

      int getSemanaIndex(DateTime fecha) {
        int dia = fecha.day;
        if (dia <= 7) return 0;
        if (dia <= 14) return 1;
        if (dia <= 21) return 2;
        return 3;
      }

      for (final doc in recSnap.docs) {
        final data = doc.data();
        final fecha = (data['fecha'] as Timestamp?)?.toDate();
        if (fecha == null) continue;

        double peso = (data['peso'] is num)
            ? (data['peso'] as num).toDouble()
            : double.tryParse(data['peso']?.toString() ?? '0') ?? 0;
        final uid = data['usuarioId'] as String? ?? '';
        final material = data['material'] as String? ?? 'Material';
        final puntos = (data['puntos'] as num?)?.toInt() ?? 0;
        final semanaIdx = getSemanaIndex(fecha);

        kgSemana[semanaIdx] += peso;
        totalKg += peso;
        totalEntregas++;

        print(
          "Procesando reciclaje: uid=$uid, peso=$peso, material=$material, semana=$semanaIdx",
        );

        if (!personaMap.containsKey(uid)) {
          personaMap[uid] = {
            'usuarioId': uid,
            'totalKg': 0.0,
            'totalPuntos': 0,
            'entregas': <Map<String, dynamic>>[],
          };
        }
        personaMap[uid]!['totalKg'] =
            (personaMap[uid]!['totalKg'] as double) + peso;
        personaMap[uid]!['totalPuntos'] =
            (personaMap[uid]!['totalPuntos'] as int) + puntos;
        (personaMap[uid]!['entregas'] as List).add({
          'fecha': fecha,
          'material': material,
          'peso': peso,
          'puntos': puntos,
          'confirmado': true,
          'fuente': 'reciclaje',
          'entregaId': doc.id,
        });
      }

      for (final doc in epSnap.docs) {
        final data = doc.data();
        final confirmado = data['confirmado'] as bool? ?? false;
        if (!confirmado) {
          print("Entrega pendiente no confirmada, saltando");
          continue;
        }

        final fecha = (data['fechaCreacion'] as Timestamp?)?.toDate();
        if (fecha == null) continue;

        double peso = (data['peso'] is num)
            ? (data['peso'] as num).toDouble()
            : double.tryParse(data['peso']?.toString() ?? '0') ?? 0;
        final uid5 = data['usuarioId'] as String? ?? '';
        final material = data['material'] as String? ?? 'Material';
        final puntos = (data['puntos'] as num?)?.toInt() ?? 0;
        final entregaId = data['entregaId'] as String? ?? '';
        final semanaIdx = getSemanaIndex(fecha);

        kgSemana[semanaIdx] += peso;
        totalKg += peso;
        totalEntregas++;

        print(
          "Procesando entrega pendiente: uid=$uid5, peso=$peso, material=$material, semana=$semanaIdx",
        );

        if (!personaMap.containsKey(uid5)) {
          personaMap[uid5] = {
            'usuarioId': uid5,
            'totalKg': 0.0,
            'totalPuntos': 0,
            'entregas': <Map<String, dynamic>>[],
          };
        }
        personaMap[uid5]!['totalKg'] =
            (personaMap[uid5]!['totalKg'] as double) + peso;
        personaMap[uid5]!['totalPuntos'] =
            (personaMap[uid5]!['totalPuntos'] as int) + puntos;
        (personaMap[uid5]!['entregas'] as List).add({
          'fecha': fecha,
          'material': material,
          'peso': peso,
          'puntos': puntos,
          'confirmado': true,
          'fuente': 'entrega_pendiente',
          'entregaId': entregaId,
        });
      }

      for (final p in personaMap.values) {
        (p['entregas'] as List).sort(
          (a, b) => (b['fecha'] as DateTime).compareTo(a['fecha'] as DateTime),
        );
      }

      final List<Map<String, dynamic>> personas = personaMap.values.toList()
        ..sort(
          (a, b) => (b['totalKg'] as double).compareTo(a['totalKg'] as double),
        );

      print("Total Kg mes: $totalKg");
      print("Total Entregas mes: $totalEntregas");
      print("Personas únicas: ${personas.length}");
      print("Kg por semana: $kgSemana");

      List<Map<String, dynamic>> areas = [];
      try {
        final centroDoc = await FirebaseFirestore.instance
            .collection('centros')
            .doc(centroId)
            .get();
        final centroData = centroDoc.data();
        final areasRaw = centroData?['areas'] as List<dynamic>? ?? [];
        areas = areasRaw
            .map((a) => Map<String, dynamic>.from(a as Map))
            .toList();
        print("Áreas encontradas: ${areas.length}");
      } catch (e) {
        print("Error cargando áreas: $e");
      }

      if (areas.isEmpty) {
        areas = [
          {'nombre': 'Sin áreas configuradas', 'porcentaje': 0},
        ];
      }

      int llenas = 0;
      int disponibles = 0;
      for (final a in areas) {
        final pct = (a['porcentaje'] as num?)?.toInt() ?? 0;
        if (pct >= 80) {
          llenas++;
        } else {
          disponibles++;
        }
      }

      setState(() {
        _kgPorSemana = kgSemana;
        _totalKgMes = totalKg;
        _totalEntregasMes = totalEntregas;
        _areas = areas;
        _areasLlenas = llenas;
        _areasDisponibles = disponibles;
        _personasMes = personas;
        _loading = false;
      });
    } catch (e) {
      print("Error cargando datos: $e");
      setState(() => _loading = false);
    }
  }

  void _mostrarDetallePersona(Map<String, dynamic> persona) {
    final entregas = persona['entregas'] as List<dynamic>;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        maxChildSize: 0.92,
        minChildSize: 0.4,
        builder: (_, controller) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2BB673), Color(0xFF0E8C55)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          persona['usuarioId'].toString().substring(
                            0,
                            min(2, persona['usuarioId'].toString().length),
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ID: ${persona['usuarioId']}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              _badgeBlanco(
                                '${(persona['totalKg'] as double).toStringAsFixed(1)} kg',
                              ),
                              const SizedBox(width: 8),
                              _badgeBlanco('${persona['totalPuntos']} pts'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Icon(
                      Icons.receipt_long,
                      color: Color(0xFF0E8C55),
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${entregas.length} entrega(s) en el mes',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Color(0xFF004D2C),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  controller: controller,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  itemCount: entregas.length,
                  itemBuilder: (_, i) {
                    final e = entregas[i] as Map<String, dynamic>;
                    final fecha = e['fecha'] as DateTime;
                    final material = e['material'] as String? ?? 'Material';
                    final peso = (e['peso'] as num?)?.toDouble() ?? 0;
                    final puntos = (e['puntos'] as num?)?.toInt() ?? 0;
                    final entregaId = e['entregaId'] as String? ?? '';

                    final diasSemana = [
                      'Lun',
                      'Mar',
                      'Mié',
                      'Jue',
                      'Vie',
                      'Sáb',
                      'Dom',
                    ];
                    final diaStr = diasSemana[(fecha.weekday - 1).clamp(0, 6)];
                    final horaStr =
                        '${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}';
                    final fechaStr =
                        '$diaStr ${fecha.day}/${fecha.month} a las $horaStr';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FFFE),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF0E8C55).withOpacity(0.2),
                        ),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0E8C55).withOpacity(0.07),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(15),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.schedule,
                                  size: 14,
                                  color: const Color(0xFF0E8C55),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  fechaStr,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0E8C55),
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF0E8C55,
                                    ).withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'Confirmado',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF0E8C55),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: _colorMaterial(
                                      material,
                                    ).withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.recycling,
                                    color: _colorMaterial(material),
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
                                          fontSize: 15,
                                          color: Color(0xFF004D2C),
                                        ),
                                      ),
                                      Text(
                                        '${peso.toStringAsFixed(1)} kg entregados',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.black54,
                                        ),
                                      ),
                                      if (entregaId.isNotEmpty)
                                        Text(
                                          'ID: $entregaId',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: Colors.black38,
                                            fontFamily: 'monospace',
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '+$puntos',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 20,
                                        color: _colorMaterial(material),
                                      ),
                                    ),
                                    const Text(
                                      'puntos',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.black45,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badgeBlanco(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.25),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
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
      case 'Metal':
        return const Color(0xFF95A5A6);
      case 'Papel':
        return const Color(0xFF1ABC9C);
      case 'Electrónicos':
        return const Color(0xFFE74C3C);
      default:
        return Colors.grey;
    }
  }

  Color _colorPorcentaje(int pct) {
    if (pct >= 80) return const Color(0xFFE74C3C);
    if (pct >= 50) return const Color(0xFFF5A623);
    return const Color(0xFF2BB673);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0FAF4),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF0E8C55)),
            )
          : RefreshIndicator(
              onRefresh: _cargarDatos,
              color: const Color(0xFF0E8C55),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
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
                            'ESTADÍSTICAS',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _centroNombre,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          const Text(
                            'Análisis mensual del centro',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _StatCard(
                                  icon: Icons.scale_outlined,
                                  value: '${_totalKgMes.toStringAsFixed(1)} kg',
                                  label: 'Total del mes',
                                  color: const Color(0xFF0E8C55),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _StatCard(
                                  icon: Icons.receipt_outlined,
                                  value: '$_totalEntregasMes',
                                  label: 'Entregas del mes',
                                  color: const Color(0xFF4A90E2),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _Card(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _tituloCard(
                                  Icons.trending_up,
                                  'PERFORMANCE SEMANAL / MENSUAL',
                                ),
                                const SizedBox(height: 16),
                                ...List.generate(4, (i) {
                                  final kg = _kgPorSemana[i];
                                  final maxKg = _kgPorSemana.reduce(max);
                                  final ratio = maxKg > 0 ? kg / maxKg : 0.0;
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: Row(
                                      children: [
                                        SizedBox(
                                          width: 50,
                                          child: Text(
                                            'Sem ${i + 1}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.black54,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            child: LinearProgressIndicator(
                                              value: ratio,
                                              minHeight: 14,
                                              backgroundColor:
                                                  Colors.grey.shade200,
                                              valueColor:
                                                  const AlwaysStoppedAnimation(
                                                    Color(0xFF2BB673),
                                                  ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        SizedBox(
                                          width: 52,
                                          child: Text(
                                            '${kg.toStringAsFixed(1)} kg',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF004D2C),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _AreaStatusCard(
                                  cantidad: _areasLlenas,
                                  label: 'ÁREAS LLENAS',
                                  sublabel: '≥ 80% de capacidad',
                                  icon: Icons.error_outline,
                                  color: const Color(0xFFE74C3C),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _AreaStatusCard(
                                  cantidad: _areasDisponibles,
                                  label: 'ÁREAS DISPONIBLES',
                                  sublabel: '< 80% de capacidad',
                                  icon: Icons.check_circle_outline,
                                  color: const Color(0xFF2BB673),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _Card(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _tituloCard(
                                  Icons.warehouse_outlined,
                                  'ESTADO DE ÁREAS',
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Según la configuración guardada en tu centro',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.black38,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ..._areas.map((area) {
                                  final nombre =
                                      area['nombre'] as String? ?? 'Área';
                                  final pct =
                                      (area['porcentaje'] as num?)?.toInt() ??
                                      0;
                                  final color = _colorPorcentaje(pct);
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                nombre,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: color.withOpacity(0.15),
                                                borderRadius:
                                                    BorderRadius.circular(20),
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
                                        const SizedBox(height: 6),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          child: LinearProgressIndicator(
                                            value: pct / 100,
                                            minHeight: 8,
                                            backgroundColor:
                                                Colors.grey.shade200,
                                            valueColor: AlwaysStoppedAnimation(
                                              color,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          if (_personasMes.isNotEmpty) ...[
                            const Text(
                              'PERSONAS ATENDIDAS ESTE MES',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF004D2C),
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ..._personasMes.map((persona) {
                              final totalKg = (persona['totalKg'] as double)
                                  .toStringAsFixed(1);
                              final totalPuntos = persona['totalPuntos'] as int;
                              final uid = persona['usuarioId'] as String;
                              final entregas = persona['entregas'] as List;
                              return GestureDetector(
                                onTap: () => _mostrarDetallePersona(persona),
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.05),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFF2BB673),
                                              Color(0xFF0E8C55),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            13,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            uid.substring(
                                              0,
                                              min(2, uid.length),
                                            ),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'ID: $uid',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                                color: Color(0xFF004D2C),
                                              ),
                                            ),
                                            Text(
                                              '${entregas.length} entrega(s) • $totalKg kg',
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
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(
                                                0xFF0E8C55,
                                              ).withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              '+$totalPuntos pts',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                                color: Color(0xFF0E8C55),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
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
                          ] else if (!_loading) ...[
                            _Card(
                              child: Center(
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.people_outline,
                                      size: 40,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Sin personas atendidas este mes',
                                      style: TextStyle(
                                        color: Colors.grey.shade500,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _tituloCard(IconData icon, String texto) => Row(
    children: [
      Icon(icon, color: const Color(0xFF0E8C55), size: 18),
      const SizedBox(width: 8),
      Text(
        texto,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13,
          color: Color(0xFF004D2C),
          letterSpacing: 0.5,
        ),
      ),
    ],
  );
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 20,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Colors.black45),
          ),
        ],
      ),
    );
  }
}

class _AreaStatusCard extends StatelessWidget {
  final int cantidad;
  final String label;
  final String sublabel;
  final IconData icon;
  final Color color;
  const _AreaStatusCard({
    required this.cantidad,
    required this.label,
    required this.sublabel,
    required this.icon,
    required this.color,
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(height: 8),
          Text(
            '$cantidad',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            sublabel,
            style: const TextStyle(color: Colors.white60, fontSize: 10),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
