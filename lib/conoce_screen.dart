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

  static const String _fotoDefault =
      'http://192.168.59.200:3000/uploads/fotos/perfil_sin_foto.png';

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
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _darLike() async {
    if (_indiceActual >= _candidatos.length) return;
    final candidato = _candidatos[_indiceActual];
    try {
      final res = await ApiService.darLike(
        int.parse(candidato['id'].toString()),
      );
      if (res['es_match'] == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('¡Match con ${candidato['nombre']}! 🎉'),
            backgroundColor: Colors.green,
          ),
        );
      }
      setState(() {
        _corazones--;
        _indiceActual++;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _rechazar() {
    setState(() => _indiceActual++);
  }

  Future<void> _bloquearUsuario(int usuarioId) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Bloquear usuario?'),
        content: const Text('No volverás a ver a esta persona.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Bloquear'),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      try {
        await ApiService.bloquearUsuario(usuarioId);
        if (mounted) {
          setState(() => _indiceActual++);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Usuario bloqueado'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $e'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    }
  }

  String _simboloGenero(String? genero) {
    switch (genero) {
      case 'Hombre':
        return '♂';
      case 'Mujer':
        return '♀';
      case 'No binario':
        return '⚧';
      default:
        return '○';
    }
  }

  void _verFotoGrande(String url) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            InteractiveViewer(child: Image.network(url, fit: BoxFit.contain)),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 32),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF8A8A).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.favorite,
                        color: Color(0xFFFF8A8A),
                        size: 18,
                      ),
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
    final distanciaKm = num.tryParse(u['distancia_km']?.toString() ?? '');
    final simbolo = _simboloGenero(u['genero']);
    final fotos = (u['fotos'] as List?) ?? [];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        color: Colors.white,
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
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  GestureDetector(
                    onTap: () => _verFotoGrande(fotoUrl),
                    child: Container(
                      height: 380,
                      width: double.infinity,
                      color: Colors.black,
                      child: Image.network(fotoUrl, fit: BoxFit.contain),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: GestureDetector(
                      onTap: () =>
                          _bloquearUsuario(int.parse(u['id'].toString())),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.block,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '$simbolo ${u['nombre'] ?? 'Sin nombre'}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (u['edad'] != null)
                          Text(
                            '${u['edad']}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w300,
                              color: Colors.grey,
                            ),
                          ),
                      ],
                    ),
                    if (u['ubicacion_texto'] != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 16,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${u['ubicacion_texto']}',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (distanciaKm != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.near_me_outlined,
                            size: 16,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${distanciaKm.round()} km de distancia',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (u['genero'] != null) _chipInfo('${u['genero']}'),
                        if (u['orientacion'] != null)
                          _chipInfo('${u['orientacion']}'),
                        if (u['intencion'] != null)
                          _chipInfo('${u['intencion']}'),
                        if (u['estado_civil'] != null)
                          _chipInfo('${u['estado_civil']}'),
                      ],
                    ),
                    if (interesesEnComun > 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF8A8A)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFFF8A8A)),
                        ),
                        child: Text(
                          '✨ $interesesEnComun intereses en común',
                          style: const TextStyle(
                            color: Color(0xFFFF8A8A),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    if (u['biografia'] != null &&
                        u['biografia'].toString().isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Sobre mí',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${u['biografia']}',
                        style: const TextStyle(fontSize: 14, height: 1.4),
                      ),
                    ],
                    if (intereses.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Intereses',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: intereses.map((i) {
                          final nombre = i['nombre'] ?? '';
                          final icono = i['icono'] ?? '';
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              '$icono $nombre',
                              style: const TextStyle(fontSize: 13),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    if (fotos.length > 1) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Fotos',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                              childAspectRatio: 1.0,
                            ),
                        itemCount: fotos.length,
                        itemBuilder: (context, i) {
                          final url =
                              'http://192.168.59.200:3000${fotos[i]['url']}';
                          return GestureDetector(
                            onTap: () => _verFotoGrande(url),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(url, fit: BoxFit.cover),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chipInfo(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        texto,
        style: const TextStyle(fontSize: 12, color: Colors.black87),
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
