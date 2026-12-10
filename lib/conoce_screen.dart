import 'package:flutter/material.dart';

class ConoceScreen extends StatefulWidget {
  const ConoceScreen({super.key});

  @override
  State<ConoceScreen> createState() => _ConoceScreenState();
}

class _ConoceScreenState extends State<ConoceScreen> {
  // Datos de prueba para simular usuarios
  final List<Map<String, dynamic>> _usuarios = [
    {
      'nombre': 'Laura',
      'edad': 28,
      'distancia': 'A 2 km',
      'foto': 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=800',
      'intereses': ['🎵 Música', '🐕 Perros', '✈️ Viajes'],
    },
    {
      'nombre': 'Sofía',
      'edad': 25,
      'distancia': 'A 5 km',
      'foto': 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=800',
      'intereses': ['📚 Lectura', '🍳 Cocina', '🎨 Arte'],
    },
    {
      'nombre': 'Martina',
      'edad': 31,
      'distancia': 'A 1 km',
      'foto': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=800',
      'intereses': ['🏃 Fitness', '🎵 Música'],
    },
  ];

  int _indiceActual = 0;
  int _corazones = 12;
  static const int _corazonesMax = 15;

  static const Color _coralSuave = Color(0xFFFF8A8A);

  void _darLike() {
    if (_corazones <= 0) {
      _mostrarSinCorazones();
      return;
    }
    setState(() {
      _corazones--;
      _indiceActual++;
    });
  }

  void _rechazar() {
    setState(() {
      _indiceActual++;
    });
  }

  void _mostrarSinCorazones() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.favorite_border, size: 60, color: _coralSuave),
            const SizedBox(height: 16),
            const Text('Te quedaste sin corazones', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text(
              'Se regeneran con el tiempo o consigue Love Pass 🔴',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _coralSuave,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('Entendido'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hayUsuarios = _indiceActual < _usuarios.length;

    return SafeArea(
      child: Column(
        children: [
          // Header con corazones
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Conoce gente',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF333333)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: _coralSuave.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.favorite, color: _coralSuave, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        '$_corazones/$_corazonesMax',
                        style: const TextStyle(color: _coralSuave, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Área de la tarjeta
          Expanded(
            child: hayUsuarios
                ? _construirTarjeta(_usuarios[_indiceActual])
                : _construirEstadoVacio(),
          ),

          // Botones de acción
          if (hayUsuarios)
            Padding(
              padding: const EdgeInsets.only(bottom: 30, top: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _botonAccion(Icons.close_rounded, Colors.grey.shade400, _rechazar),
                  _botonAccion(Icons.favorite_rounded, _coralSuave, _darLike, esGrande: true),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _construirTarjeta(Map<String, dynamic> usuario) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Foto de fondo
            Image.network(usuario['foto'], fit: BoxFit.cover),
            
            // Degradado oscuro para legibilidad
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withValues(alpha: 0.8)],
                    stops: const [0.5, 1.0],
                  ),
                ),
              ),
            ),

            // Info del usuario
            Positioned(
              left: 24,
              right: 24,
              bottom: 30,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        usuario['nombre'],
                        style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${usuario['edad']}',
                        style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w300),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on, color: Colors.white70, size: 16),
                      const SizedBox(width: 4),
                      Text(usuario['distancia'], style: const TextStyle(color: Colors.white70, fontSize: 15)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('✨ Tenéis en común:', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: (usuario['intereses'] as List<String>).map((interes) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
                        ),
                        child: Text(interes, style: const TextStyle(color: Colors.white, fontSize: 13)),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirEstadoVacio() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text('No hay más personas cerca', style: TextStyle(fontSize: 18, color: Colors.grey.shade600, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('Vuelve más tarde para ver nuevos perfiles', style: TextStyle(color: Colors.grey.shade400)),
        ],
      ),
    );
  }

  Widget _botonAccion(IconData icono, Color color, VoidCallback onTap, {bool esGrande = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: esGrande ? 75 : 60,
        height: esGrande ? 75 : 60,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 5)),
          ],
        ),
        child: Icon(icono, color: color, size: esGrande ? 35 : 28),
      ),
    );
  }
}