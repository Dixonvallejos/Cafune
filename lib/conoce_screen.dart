import 'package:flutter/material.dart';
import 'services/api_service.dart';

class ConoceScreen extends StatefulWidget {
  const ConoceScreen({super.key});
  @override
  State<ConoceScreen> createState() => _ConoceScreenState();
}

class _ConoceScreenState extends State<ConoceScreen> {
  List<dynamic> _candidatos = [];
  int _indiceActual = 0;
  bool _cargando = true;
  int _corazones = 15;

  static const String _fotoDefault = 'http://192.168.59.200:3000/uploads/fotos/perfil_sin_foto.png';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final candidatos = await ApiService.obtenerCandidatos();
      final perfil = await ApiService.obtenerPerfil();
      if (mounted) {
        setState(() {
          _candidatos = candidatos;
          _corazones = perfil['corazones'] ?? 15;
          _cargando = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _cargando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _darLike() async {
    if (_indiceActual >= _candidatos.length) return;
    final candidato = _candidatos[_indiceActual];
    try {
      final res = await ApiService.darLike(int.parse(candidato['id'].toString()));
      if (res['es_match'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('¡Match con ${candidato['nombre']}! 🎉'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
      setState(() {
        _corazones--;
        _indiceActual++;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  void _rechazar() {
    setState(() => _indiceActual++);
  }

  String _simboloGenero(String? genero) {
    switch (genero) {
      case 'Hombre': return '♂';
      case 'Mujer': return '♀';
      case 'No binario': return '⚧';
      default: return '○';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) return const Center(child: CircularProgressIndicator());

    final hayUsuarios = _indiceActual < _candidatos.length;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Conoce gente',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF8A8A).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.favorite, color: Color(0xFFFF8A8A), size: 18),
                      const SizedBox(width: 6),
                      Text(
                        '$_corazones',
                        style: const TextStyle(
                          color: Color(0xFFFF8A8A),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: hayUsuarios
                ? _tarjeta(_candidatos[_indiceActual])
                : _estadoVacio(),
          ),
          if (hayUsuarios)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  FloatingActionButton(
                    onPressed: _rechazar,
                    backgroundColor: Colors.grey,
                    child: const Icon(Icons.close),
                  ),
                  FloatingActionButton(
                    onPressed: _darLike,
                    backgroundColor: const Color(0xFFFF8A8A),
                    child: const Icon(Icons.favorite),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _tarjeta(dynamic u) {
    final fotoUrl = u['foto_principal'] != null
        ? 'http://192.168.59.200:3000${u['foto_principal']}'
        : _fotoDefault;
    final intereses = (u['intereses'] as List?) ?? [];
    final interesesEnComun = u['intereses_en_comun'] != null
        ? int.tryParse(u['intereses_en_comun'].toString()) ?? 0
        : 0;
    final simbolo = _simboloGenero(u['genero']);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(fotoUrl, fit: BoxFit.cover),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withValues(alpha: 0.85)],
                    stops: const [0.3, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$simbolo ${u['nombre'] ?? 'Sin nombre'}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (u['edad'] != null)
                        Text(
                          '${u['edad']}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                    ],
                  ),
                  if (u['ubicacion_texto'] != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on, color: Colors.white70, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '${u['ubicacion_texto']}',
                          style: const TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),
                  ],
                  if (u['biografia'] != null && u['biografia'].toString().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      '${u['biografia']}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (u['genero'] != null) _chipInfo('${u['genero']}'),
                      if (u['orientacion'] != null) _chipInfo('${u['orientacion']}'),
                      if (u['intencion'] != null) _chipInfo('${u['intencion']}'),
                      if (u['estado_civil'] != null) _chipInfo('${u['estado_civil']}'),
                    ],
                  ),
                  if (interesesEnComun > 0) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF8A8A).withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFFF8A8A)),
                      ),
                      child: Text(
                        '✨ $interesesEnComun intereses en común',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  if (intereses.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: intereses.map((i) {
                        final nombre = i['nombre'] ?? '';
                        final icono = i['icono'] ?? '';
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$icono $nombre',
                            style: const TextStyle(color: Colors.white, fontSize: 11),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chipInfo(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        texto,
        style: const TextStyle(color: Colors.white, fontSize: 11),
      ),
    );
  }

  Widget _estadoVacio() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline, size: 80, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'No hay más personas cerca',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Vuelve más tarde para ver nuevos perfiles',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}