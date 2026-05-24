import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class EcoCreatividadPage extends StatefulWidget {
  const EcoCreatividadPage({super.key});

  @override
  State<EcoCreatividadPage> createState() => EcoCreatividadPageState();
}

class EcoCreatividadPageState extends State<EcoCreatividadPage> {
  // Cantidad inicial de elementos a mostrar
  int itemsMostrar = 6;

  // Lista con los 50 tutoriales integrados
  final List<Map<String, dynamic>> tutoriales = [
    {
      'titulo': 'Organizadores y almacenamiento',
      'duracion': '15 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF9C27B0),
      'url': 'https://www.youtube.com/watch?v=EcddRz7-MpU',
    },
    {
      'titulo': 'Medios de transporte de juguete',
      'duracion': '20 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF4CAF50),
      'url': 'https://www.youtube.com/watch?v=RlbxmB6txWI',
    },
    {
      'titulo': 'Cuadros y marcos en 3D',
      'duracion': '25 min',
      'dificultad': 'Medio',
      'color': const Color(0xFFFF9800),
      'url': 'https://www.youtube.com/watch?v=bXzCJVIdrjc',
    },
    {
      'titulo': 'Juegos de mesa caseros',
      'duracion': '30 min',
      'dificultad': 'Medio',
      'color': const Color(0xFFE91E63),
      'url': 'https://www.youtube.com/watch?v=Cx2vm31y0IA',
    },
    {
      'titulo': 'Marionetas con rollos de papel',
      'duracion': '10 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF00BCD4),
      'url': 'https://www.youtube.com/watch?v=CLyDKwr43QY',
    },
    {
      'titulo': 'Guirnalda con cartón de huevos',
      'duracion': '15 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF3F51B5),
      'url': 'https://www.youtube.com/watch?v=v01Tm4C4YiY',
    },
    {
      'titulo': 'Organizadores de escritorio',
      'duracion': '12 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF673AB7),
      'url': 'https://www.youtube.com/watch?v=KSCtcMKAvDE',
    },
    {
      'titulo': 'Lámpara de diseño para cuarto',
      'duracion': '40 min',
      'dificultad': 'Difícil',
      'color': const Color(0xFF607D8B),
      'url': 'https://www.youtube.com/watch?v=f4MhfU9K2sY',
    },
    {
      'titulo': 'Centro de mesa navideño',
      'duracion': '20 min',
      'dificultad': 'Medio',
      'color': const Color(0xFF2196F3),
      'url': 'https://www.youtube.com/watch?v=u05AmiuTHJ8',
    },
    {
      'titulo': 'Alhajero con cajas de zapatos',
      'duracion': '18 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFFFF5722),
      'url': 'https://www.youtube.com/watch?v=uDNu1iZ0DSw',
    },
    {
      'titulo': 'Cajonera de cartón resistente',
      'duracion': '45 min',
      'dificultad': 'Difícil',
      'color': const Color(0xFF795548),
      'url': 'https://www.youtube.com/watch?v=O1HkQ-wP8Yc',
    },
    {
      'titulo': 'Castillo medieval con tubos',
      'duracion': '30 min',
      'dificultad': 'Medio',
      'color': const Color(0xFF8BC34A),
      'url': 'https://www.youtube.com/watch?v=bU3_lFvS0wY',
    },
    {
      'titulo': 'Repisas flotantes decorativas',
      'duracion': '35 min',
      'dificultad': 'Difícil',
      'color': const Color(0xFFCDDC39),
      'url': 'https://www.youtube.com/watch?v=2K4Vb5S67gE',
    },
    {
      'titulo': 'Marco de diseño para espejo',
      'duracion': '25 min',
      'dificultad': 'Medio',
      'color': const Color(0xFFFFC107),
      'url': 'https://www.youtube.com/watch?v=W79v5mG7cE8',
    },
    {
      'titulo': 'Organizador con cajas de cereal',
      'duracion': '15 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF009688),
      'url': 'https://www.youtube.com/watch?v=A3nF8xN9mUo',
    },
    {
      'titulo': 'Accesorios con tapas plásticas',
      'duracion': '10 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF03A9F4),
      'url': 'https://www.youtube.com/watch?v=4bWi4mA5EpA',
    },
    {
      'titulo': 'Macetas autorregables',
      'duracion': '15 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF4CAF50),
      'url': 'https://www.youtube.com/watch?v=F3_d7YFw-N0',
    },
    {
      'titulo': 'Monederos con bases de botella',
      'duracion': '20 min',
      'dificultad': 'Medio',
      'color': const Color(0xFFE91E63),
      'url': 'https://www.youtube.com/watch?v=Vd0X9W3n7eU',
    },
    {
      'titulo': 'Flores gigantes con botellas',
      'duracion': '25 min',
      'dificultad': 'Medio',
      'color': const Color(0xFFFF4081),
      'url': 'https://www.youtube.com/watch?v=U9v7n5_h8uM',
    },
    {
      'titulo': 'Lámpara con cucharas de plástico',
      'duracion': '35 min',
      'dificultad': 'Difícil',
      'color': const Color(0xFFFFEB3B),
      'url': 'https://www.youtube.com/watch?v=vV_XQ2P5m9c',
    },
    {
      'titulo': 'Cortina divisoria con botellas',
      'duracion': '50 min',
      'dificultad': 'Difícil',
      'color': const Color(0xFF9C27B0),
      'url': 'https://www.youtube.com/watch?v=2m5YV7oG1M8',
    },
    {
      'titulo': 'Comedero para aves con botella',
      'duracion': '12 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF00BCD4),
      'url': 'https://www.youtube.com/watch?v=z8XyD_V_fG4',
    },
    {
      'titulo': 'Huerto vertical con botellas',
      'duracion': '40 min',
      'dificultad': 'Difícil',
      'color': const Color(0xFF4CAF50),
      'url': 'https://www.youtube.com/watch?v=N678m7B9eCg',
    },
    {
      'titulo': 'Boliche con envases de yogur',
      'duracion': '15 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFFFF9800),
      'url': 'https://www.youtube.com/watch?v=Xv6_O4_n5O0',
    },
    {
      'titulo': 'Dispensador de cinta',
      'duracion': '10 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF607D8B),
      'url': 'https://www.youtube.com/watch?v=Y_mYmD9N6t8',
    },
    {
      'titulo': 'Portavelas con latas de atún',
      'duracion': '15 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF795548),
      'url': 'https://www.youtube.com/watch?v=4bWi4mA5EpA',
    },
    {
      'titulo': 'Organizadores de cocina',
      'duracion': '20 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF9E9E9E),
      'url': 'https://www.youtube.com/watch?v=J9H6P3eY-H0',
    },
    {
      'titulo': 'Frascos especieros magnéticos',
      'duracion': '25 min',
      'dificultad': 'Medio',
      'color': const Color(0xFF3F51B5),
      'url': 'https://www.youtube.com/watch?v=V8bF4XN9aI0',
    },
    {
      'titulo': 'Faroles calados con latas',
      'duracion': '30 min',
      'dificultad': 'Medio',
      'color': const Color(0xFFFF5722),
      'url': 'https://www.youtube.com/watch?v=pW7X9v8Y4Ew',
    },
    {
      'titulo': 'Vasos con botellas de vidrio',
      'duracion': '35 min',
      'dificultad': 'Difícil',
      'color': const Color(0xFF009688),
      'url': 'https://www.youtube.com/watch?v=XU5W9d5Nn8k',
    },
    {
      'titulo': 'Terrarios con frascos de café',
      'duracion': '20 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF8BC34A),
      'url': 'https://www.youtube.com/watch?v=7M4B7v9X8Yc',
    },
    {
      'titulo': 'Campanario de viento con latas',
      'duracion': '25 min',
      'dificultad': 'Medio',
      'color': const Color(0xFF9C27B0),
      'url': 'https://www.youtube.com/watch?v=O9B8V7xN9I0',
    },
    {
      'titulo': 'Dispensador de jabón Mason Jar',
      'duracion': '15 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF03A9F4),
      'url': 'https://www.youtube.com/watch?v=9_N6mG7YF8o',
    },
    {
      'titulo': 'Floreros con botellas de vino',
      'duracion': '20 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFFE91E63),
      'url': 'https://www.youtube.com/watch?v=W7N8m9V5C_E',
    },
    {
      'titulo': 'Alcancías con latas de leche',
      'duracion': '15 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFFFFC107),
      'url': 'https://www.youtube.com/watch?v=3V9B7x_M7N8',
    },
    {
      'titulo': 'Cestas trenzadas con periódico',
      'duracion': '45 min',
      'dificultad': 'Difícil',
      'color': const Color(0xFF795548),
      'url': 'https://www.youtube.com/watch?v=V7B8N9M5X7c',
    },
    {
      'titulo': 'Portarretratos con revistas',
      'duracion': '25 min',
      'dificultad': 'Medio',
      'color': const Color(0xFF673AB7),
      'url': 'https://www.youtube.com/watch?v=X8B7M9V5C7w',
    },
    {
      'titulo': 'Bolsas de regalo con calendario',
      'duracion': '10 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF4CAF50),
      'url': 'https://www.youtube.com/watch?v=2N7B8M9C5X4',
    },
    {
      'titulo': 'Hojas de papel reciclado',
      'duracion': '30 min',
      'dificultad': 'Medio',
      'color': const Color(0xFF9E9E9E),
      'url': 'https://www.youtube.com/watch?v=9V7B8M5X7C2',
    },
    {
      'titulo': 'Cuadros modernos con origami',
      'duracion': '25 min',
      'dificultad': 'Medio',
      'color': const Color(0xFFE91E63),
      'url': 'https://www.youtube.com/watch?v=1N7B8M9V5C3',
    },
    {
      'titulo': 'Posavasos con tiras de revista',
      'duracion': '15 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF00BCD4),
      'url': 'https://www.youtube.com/watch?v=4V7B8M9N5C6',
    },
    {
      'titulo': 'Bolsa de compras con playera',
      'duracion': '10 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF3F51B5),
      'url': 'https://www.youtube.com/watch?v=5V7B8M9N5C2',
    },
    {
      'titulo': 'Alfombra con tiras de ropa',
      'duracion': '50 min',
      'dificultad': 'Difícil',
      'color': const Color(0xFFFF5722),
      'url': 'https://www.youtube.com/watch?v=3V7B8M9N5C1',
    },
    {
      'titulo': 'Fundas de cojín con camisas',
      'duracion': '30 min',
      'dificultad': 'Medio',
      'color': const Color(0xFF2196F3),
      'url': 'https://www.youtube.com/watch?v=7V7B8M9N5C9',
    },
    {
      'titulo': 'Organizador colgante mezclilla',
      'duracion': '35 min',
      'dificultad': 'Medio',
      'color': const Color(0xFF795548),
      'url': 'https://www.youtube.com/watch?v=8V7B8M9N5C8',
    },
    {
      'titulo': 'Juguete para mascotas con jeans',
      'duracion': '12 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF8BC34A),
      'url': 'https://www.youtube.com/watch?v=2V7B8M9N5C7',
    },
    {
      'titulo': 'Espejo brillante con CD\'s',
      'duracion': '30 min',
      'dificultad': 'Medio',
      'color': const Color(0xFF009688),
      'url': 'https://www.youtube.com/watch?v=6V7B8M9N5C4',
    },
    {
      'titulo': 'Cajas con palitos de paleta',
      'duracion': '20 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFFFF9800),
      'url': 'https://www.youtube.com/watch?v=9V7B8M9N5C5',
    },
    {
      'titulo': 'Base para teléfono con palitos',
      'duracion': '15 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFF607D8B),
      'url': 'https://www.youtube.com/watch?v=1V7B8M9N5C0',
    },
    {
      'titulo': 'Salvamanteles con corchos',
      'duracion': '15 min',
      'dificultad': 'Fácil',
      'color': const Color(0xFFE91E63),
      'url': 'https://www.youtube.com/watch?v=4V7B8M9N5C1',
    },
  ];

  void _cargarMasVideos() {
    setState(() {
      if (itemsMostrar + 6 <= tutoriales.length) {
        itemsMostrar += 6;
      } else {
        itemsMostrar = tutoriales.length;
      }
    });
  }

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir el enlace')),
        );
      }
    }
  }

  Color _getDificultadColor(String dificultad) {
    switch (dificultad) {
      case 'Fácil':
        return const Color(0xFF48C774);
      case 'Medio':
        return const Color(0xFFFDB913);
      case 'Difícil':
        return const Color(0xFFE74C3C);
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Imagen de Fondo
          Positioned.fill(
            child: Image.asset('assets/fondo_usuario.png', fit: BoxFit.cover),
          ),
          Positioned.fill(
            child: Container(color: Colors.black.withOpacity(0.18)),
          ),

          SafeArea(
            child: CustomScrollView(
              slivers: [
                // Header Banner
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF9C27B0), Color(0xFFE91E63)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.lightbulb_outline,
                                color: Colors.white,
                                size: 32,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '¿QUÉ QUIERES CREAR HOY?',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Te enseñamos manualidades para hacer proyectos de reciclaje',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.white.withOpacity(0.9),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'TUTORIALES',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),

                // Grid renderizado dinámicamente según 'itemsMostrar'
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.72,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final tutorial = tutoriales[index];
                      return Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: Colors.white,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 90,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: tutorial['color'],
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(16),
                                ),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.play_arrow,
                                  color: Colors.white,
                                  size: 40,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      tutorial['titulo'],
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.schedule,
                                              size: 12,
                                              color: Colors.grey,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              tutorial['duracion'],
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _getDificultadColor(
                                              tutorial['dificultad'],
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            tutorial['dificultad'],
                                            style: const TextStyle(
                                              fontSize: 9,
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(6),
                              child: SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: () => _launchURL(tutorial['url']),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: tutorial['color'],
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.video_library,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Ver video',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }, childCount: itemsMostrar),
                  ),
                ),

                // Botón de paginación local (Cargar más)
                if (itemsMostrar < tutoriales.length)
                  SliverPadding(
                    padding: const EdgeInsets.all(24),
                    sliver: SliverToBoxAdapter(
                      child: Center(
                        child: ElevatedButton.icon(
                          onPressed: _cargarMasVideos,
                          icon: const Icon(Icons.refresh, color: Colors.white),
                          label: const Text(
                            'Cargar más videos',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF9C27B0),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            elevation: 4,
                          ),
                        ),
                      ),
                    ),
                  ),

                if (itemsMostrar >= tutoriales.length)
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
