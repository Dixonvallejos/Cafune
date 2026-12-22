import 'package:flutter/material.dart';
import 'services/api_service.dart';

class PerfilPublicoScreen extends StatefulWidget {
  final int usuarioId;
  final String? nombre;

  const PerfilPublicoScreen({super.key, required this.usuarioId, this.nombre});

  @override
  State<PerfilPublicoScreen> createState() => _PerfilPublicoScreenState();
}

class _PerfilPublicoScreenState extends State<PerfilPublicoScreen> {
  Map<String, dynamic>? _perfil;
  bool _cargando = true;
  bool _procesando = false;

  static const String _fotoDefault =
      'http://192.168.59.200:3000/uploads/fotos/perfil_sin_foto.png';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final data = await ApiService.obtenerPerfilPublico(widget.usuarioId);
      if (mounted) {
        setState(() {
          _perfil = data;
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

  int _calcularEdad() {
    if (_perfil == null || _perfil!['fecha_nacimiento'] == null) return 0;
    final fecha = DateTime.tryParse(_perfil!['fecha_nacimiento'].toString());
    if (fecha == null) return 0;
    final ahora = DateTime.now();
    int edad = ahora.year - fecha.year;
    if (ahora.month < fecha.month ||
        (ahora.month == fecha.month && ahora.day < fecha.day)) {
      edad--;
    }
    return edad;
  }

  String _simboloGenero(String? genero) {
    switch (genero) {
      case 'Hombre': return '♂';
      case 'Mujer': return '♀';
      case 'No binario': return '⚧';
      default: return '○';
    }
  }

  Future<void> _darLike() async {
    if (_procesando) return;
    setState(() => _procesando = true);
    try {
      final res = await ApiService.darLike(widget.usuarioId);
      if (mounted) {
        Navigator.pop(context);
        if (res['es_match'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('¡Match con ${_perfil!['nombre']}! 🎉'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Like enviado')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  void _rechazar() {
    Navigator.pop(context);
  }

  void _verFotoGrande(String url) {
    showDialog(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black.withValues(alpha: 0.92),
        child: Stack(
          children: [
            // Ocupa toda la pantalla y centra la imagen al máximo tamaño posible
            SizedBox.expand(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Image.network(
                    url,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            // Botón de cerrar arriba a la derecha
            Positioned(
              top: 16,
              right: 16,
              child: SafeArea(
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    padding: const EdgeInsets.all(10),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filaInfo(String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(etiqueta, style: const TextStyle(color: Colors.grey, fontSize: 14)),
          Text(valor, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_perfil == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Perfil')),
        body: const Center(child: Text('No se pudo cargar el perfil')),
      );
    }

    final fotos = (_perfil!['fotos'] as List?) ?? [];
    final intereses = (_perfil!['intereses'] as List?) ?? [];
    final fotoPrincipal = fotos.isNotEmpty ? fotos.first['url'] : null;
    final edad = _calcularEdad();
    final simbolo = _simboloGenero(_perfil!['genero']);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
        title: Text(widget.nombre ?? _perfil!['nombre'] ?? 'Perfil'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'bloquear') {
                final confirmar = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('¿Bloquear usuario?'),
                    content: const Text(
                      'No volverás a ver a esta persona en la app.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancelar'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                        ),
                        child: const Text('Bloquear'),
                      ),
                    ],
                  ),
                );

                if (confirmar == true) {
                  try {
                    await ApiService.bloquearUsuario(widget.usuarioId);
                    if (mounted) {
                      Navigator.pop(context);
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
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'bloquear',
                child: Row(
                  children: [
                    Icon(Icons.block, color: Colors.red),
                    SizedBox(width: 8),
                    Text(
                      'Bloquear',
                      style: TextStyle(color: Colors.red),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // ── FOTO PRINCIPAL GRANDE ──
            GestureDetector(
              onTap: () {
                final url = fotoPrincipal != null
                    ? 'http://192.168.59.200:3000$fotoPrincipal'
                    : _fotoDefault;
                _verFotoGrande(url);
              },
              child: Container(
                width: double.infinity,
                height: 420,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.network(
                    fotoPrincipal != null
                        ? 'http://192.168.59.200:3000$fotoPrincipal'
                        : _fotoDefault,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '$simbolo ${_perfil!['nombre'] ?? 'Sin nombre'}${edad > 0 ? ', $edad' : ''}',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            if (_perfil!['ubicacion_texto'] != null)
              Text('📍 ${_perfil!['ubicacion_texto']}'),
            const SizedBox(height: 16),
            if (_perfil!['biografia'] != null &&
                _perfil!['biografia'].toString().isNotEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade100),
                ),
                child: Text(_perfil!['biografia'], textAlign: TextAlign.center),
              ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade100),
              ),
              child: Column(
                children: [
                  _filaInfo('Género', _perfil!['genero'] ?? '-'),
                  _filaInfo('Orientación', _perfil!['orientacion'] ?? '-'),
                  _filaInfo('Busca', _perfil!['busca'] ?? '-'),
                  _filaInfo('Intención', _perfil!['intencion'] ?? '-'),
                  _filaInfo('Estado civil', _perfil!['estado_civil'] ?? '-'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (intereses.isNotEmpty) ...[
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Intereses',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: intereses.map((i) {
                  final nombre = i['nombre'] ?? '';
                  final icono = i['icono'] ?? '';
                  return Chip(label: Text('$icono $nombre'));
                }).toList(),
              ),
            ],
            const SizedBox(height: 16),
            if (fotos.length > 1) ...[
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Fotos',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1.0,
                ),
                itemCount: fotos.length,
                itemBuilder: (context, i) {
                  final url = 'http://192.168.59.200:3000${fotos[i]['url']}';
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
            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              FloatingActionButton(
                heroTag: 'rechazar_publico',
                onPressed: _procesando ? null : _rechazar,
                backgroundColor: Colors.grey,
                child: const Icon(Icons.close),
              ),
              FloatingActionButton(
                heroTag: 'like_publico',
                onPressed: _procesando ? null : _darLike,
                backgroundColor: const Color(0xFFFF8A8A),
                child: _procesando
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.favorite),
              ),
            ],
          ),
        ),
      ),
    );
  }
}