import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

class CentroResumenPage extends StatefulWidget {
  const CentroResumenPage({super.key});

  @override
  State<CentroResumenPage> createState() => _CentroResumenPageState();
}

class _CentroResumenPageState extends State<CentroResumenPage> {
  bool _loading = true;
  String _centroId = '';
  String _centroNombre = '';

  double _kgSemana = 0;
  int _clientesSemana = 0;
  double _kgHoy = 0;
  int _clientesHoy = 0;

  List<double> _kgPorDia = List.filled(7, 0);
  List<int> _clientesPorDia = List.filled(7, 0);

  List<Map<String, dynamic>> _personasSemana = [];

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _loading = true);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _loading = false);
      return;
    }

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();
      final userData = userDoc.data();

      final centroId = userData?['centroId'] as String?;
      if (centroId == null) {
        print("Error: Usuario no tiene centroId asignado");
        setState(() => _loading = false);
        return;
      }

      final centroNombre = userData?['nombreCentro'] as String? ?? 'Mi Centro';

      setState(() {
        _centroId = centroId;
        _centroNombre = centroNombre;
      });

      final now = DateTime.now();
      final inicioSemana = now.subtract(Duration(days: now.weekday - 1));
      final inicioSemanaDate = DateTime(
        inicioSemana.year,
        inicioSemana.month,
        inicioSemana.day,
      );
      final hoyDate = DateTime(now.year, now.month, now.day);
      final finSemanaDate = inicioSemanaDate.add(const Duration(days: 7));

      print(
        'Consultando reciclajes desde: $inicioSemanaDate hasta: $finSemanaDate',
      );
      print('CentroId: $centroId');

      final recSnap = await FirebaseFirestore.instance
          .collection('reciclajes')
          .where('centroId', isEqualTo: centroId)
          .where(
            'fecha',
            isGreaterThanOrEqualTo: Timestamp.fromDate(inicioSemanaDate),
          )
          .where('fecha', isLessThan: Timestamp.fromDate(finSemanaDate))
          .get();

      print('Reciclajes encontrados: ${recSnap.docs.length}');

      for (var doc in recSnap.docs) {
        print('Reciclaje: ${doc.data()}');
      }

      final epSnap = await FirebaseFirestore.instance
          .collection('entregas_pendientes')
          .where('centroId', isEqualTo: centroId)
          .where(
            'fechaCreacion',
            isGreaterThanOrEqualTo: Timestamp.fromDate(inicioSemanaDate),
          )
          .where('fechaCreacion', isLessThan: Timestamp.fromDate(finSemanaDate))
          .where('confirmado', isEqualTo: true)
          .get();

      print('Entregas pendientes confirmadas: ${epSnap.docs.length}');

      final Map<String, Map<String, dynamic>> personaMap = {};

      double kgSemana = 0;
      double kgHoy = 0;
      final List<double> kgDia = List.filled(7, 0);
      final Map<int, Set<String>> clientesDia = {
        for (int i = 0; i < 7; i++) i: {},
      };

      for (final doc in recSnap.docs) {
        final data = doc.data();
        final fecha = (data['fecha'] as Timestamp?)?.toDate();
        if (fecha == null) continue;

        double peso = 0;
        final pesoRaw = data['peso'];
        if (pesoRaw is num) peso = pesoRaw.toDouble();
        if (pesoRaw is String) peso = double.tryParse(pesoRaw) ?? 0;

        final uid = data['usuarioId'] as String? ?? '';
        final material = data['material'] as String? ?? 'Material';
        final puntos = (data['puntos'] as num?)?.toInt() ?? 0;
        final diaIndex = (fecha.weekday - 1).clamp(0, 6);

        kgSemana += peso;
        kgDia[diaIndex] += peso;
        clientesDia[diaIndex]?.add(uid);

        if (fecha.year == hoyDate.year &&
            fecha.month == hoyDate.month &&
            fecha.day == hoyDate.day) {
          kgHoy += peso;
        }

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
        final fecha = (data['fechaCreacion'] as Timestamp?)?.toDate();
        if (fecha == null) continue;

        double peso = 0;
        final pesoRaw = data['peso'];
        if (pesoRaw is num) peso = pesoRaw.toDouble();
        if (pesoRaw is String) peso = double.tryParse(pesoRaw) ?? 0;

        final uid = data['usuarioId'] as String? ?? '';
        final material = data['material'] as String? ?? 'Material';
        final puntos = (data['puntos'] as num?)?.toInt() ?? 0;
        final entregaId = data['entregaId'] as String? ?? '';
        final diaIndex = (fecha.weekday - 1).clamp(0, 6);

        kgSemana += peso;
        kgDia[diaIndex] += peso;
        clientesDia[diaIndex]?.add(uid);

        if (fecha.year == hoyDate.year &&
            fecha.month == hoyDate.month &&
            fecha.day == hoyDate.day) {
          kgHoy += peso;
        }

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

        final yaExiste = (personaMap[uid]!['entregas'] as List).any(
          (e) => e['entregaId'] == entregaId,
        );
        if (!yaExiste) {
          (personaMap[uid]!['entregas'] as List).add({
            'fecha': fecha,
            'material': material,
            'peso': peso,
            'puntos': puntos,
            'confirmado': true,
            'entregaId': entregaId,
            'fuente': 'entrega_pendiente',
          });
        }
      }

      for (final p in personaMap.values) {
        (p['entregas'] as List).sort((a, b) {
          final fa = a['fecha'] as DateTime;
          final fb = b['fecha'] as DateTime;
          return fb.compareTo(fa);
        });
      }

      final personas = personaMap.values.toList()
        ..sort(
          (a, b) => (b['totalKg'] as double).compareTo(a['totalKg'] as double),
        );

      final clientesPorDia = List.generate(
        7,
        (i) => clientesDia[i]?.length ?? 0,
      );

      final clientesHoySet = clientesDia[hoyDate.weekday - 1] ?? {};
      final clientesHoy = clientesHoySet.length;

      print('Total Kg semana: $kgSemana');
      print('Total Clientes semana: ${personaMap.keys.length}');
      print('Kg por día: $kgDia');

      setState(() {
        _kgSemana = kgSemana;
        _clientesSemana = personaMap.keys.length;
        _kgHoy = kgHoy;
        _clientesHoy = clientesHoy;
        _kgPorDia = kgDia;
        _clientesPorDia = clientesPorDia;
        _personasSemana = personas;
        _loading = false;
      });
    } catch (e) {
      print('Error cargando datos: $e');
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error al cargar datos: $e')));
      }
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
                      '${entregas.length} entrega(s) esta semana',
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
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2BB673), Color(0xFF0E8C55)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'RESUMEN DEL CENTRO',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _centroNombre,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'RESUMEN DE LA SEMANA',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF004D2C),
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _BigCard(
                            icon: Icons.inventory_2_outlined,
                            value: '${_kgSemana.toStringAsFixed(1)} Kg',
                            label: 'Kg Recogidos',
                            gradient: const LinearGradient(
                              colors: [Color(0xFF4A90E2), Color(0xFF357ABD)],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _PersonasCircleCard(cantidad: _clientesSemana),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _SmallStatCard(
                            icon: Icons.today,
                            value: '${_kgHoy.toStringAsFixed(1)} kg',
                            label: 'Kg hoy',
                            color: const Color(0xFF0E8C55),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _SmallStatCard(
                            icon: Icons.person_outline,
                            value: '$_clientesHoy',
                            label: 'Personas hoy',
                            color: const Color(0xFF9B59B6),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _CardContenedor(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.trending_up,
                                color: const Color(0xFF0E8C55),
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Kg recogidos por día',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Color(0xFF004D2C),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _BarChart(
                            values: _kgPorDia,
                            labels: const [
                              'Lun',
                              'Mar',
                              'Mié',
                              'Jue',
                              'Vie',
                              'Sáb',
                              'Dom',
                            ],
                            color: const Color(0xFF2BB673),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _CardContenedor(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.people_outline,
                                color: const Color(0xFF9B59B6),
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Personas atendidas por día',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Color(0xFF004D2C),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _BarChart(
                            values: _clientesPorDia
                                .map((e) => e.toDouble())
                                .toList(),
                            labels: const [
                              'Lun',
                              'Mar',
                              'Mié',
                              'Jue',
                              'Vie',
                              'Sáb',
                              'Dom',
                            ],
                            color: const Color(0xFF9B59B6),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_personasSemana.isNotEmpty) ...[
                      const Text(
                        'PERSONAS ATENDIDAS ESTA SEMANA',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF004D2C),
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ..._personasSemana.map((persona) {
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
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: Center(
                                    child: Text(
                                      uid.substring(0, min(2, uid.length)),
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
                                  crossAxisAlignment: CrossAxisAlignment.end,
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
                                        borderRadius: BorderRadius.circular(10),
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
                      _CardContenedor(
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
                                'Sin personas atendidas esta semana',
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
            ),
    );
  }
}

class _BigCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final LinearGradient gradient;

  const _BigCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 34),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _PersonasCircleCard extends StatelessWidget {
  final int cantidad;
  const _PersonasCircleCard({required this.cantidad});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFAB47BC), Color(0xFF7B1FA2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.15),
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: Center(
              child: Text(
                '$cantidad',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Clientes Atendidos',
            style: TextStyle(color: Colors.white70, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _SmallStatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _SmallStatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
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
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: color,
                ),
              ),
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: Colors.black45),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CardContenedor extends StatelessWidget {
  final Widget child;
  const _CardContenedor({required this.child});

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

class _BarChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  final Color color;

  const _BarChart({
    required this.values,
    required this.labels,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final maxVal = values.isEmpty ? 1.0 : values.reduce(max);
    return SizedBox(
      height: 120,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(values.length, (i) {
          final ratio = maxVal > 0 ? values[i] / maxVal : 0.0;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (values[i] > 0)
                    Text(
                      values[i] % 1 == 0
                          ? '${values[i].toInt()}'
                          : values[i].toStringAsFixed(1),
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  const SizedBox(height: 3),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 600),
                    height: 80 * ratio,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    labels[i],
                    style: const TextStyle(fontSize: 10, color: Colors.black45),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
