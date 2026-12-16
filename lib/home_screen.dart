import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'services/api_service.dart';
import 'conoce_screen.dart';
import 'chat_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _indiceActual = 1;

  final _pantallas = const [
    PerfilScreen(),
    ConoceScreen(),
    ChatScreen(),
    AjustesScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF5F2), Color(0xFFFFFBF7)],
          ),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _pantallas[_indiceActual],
        ),
      ),
      bottomNavigationBar: _BarraAmigable(
        indiceActual: _indiceActual,
        onTap: (i) => setState(() => _indiceActual = i),
      ),
    );
  }
}

class _BarraAmigable extends StatelessWidget {
  final int indiceActual;
  final ValueChanged<int> onTap;
  const _BarraAmigable({required this.indiceActual, required this.onTap});

  static const _coral = Color(0xFFFF6B6B);
  static const _gris = Color(0xFFA0A0A8);

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.person_outline_rounded, Icons.person_rounded, 'Perfil'),
      (Icons.local_fire_department_outlined, Icons.local_fire_department_rounded, 'Conoce'),
      (Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, 'Chat'),
      (Icons.settings_outlined, Icons.settings_rounded, 'Ajustes'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: _coral.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 72,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(items.length, (i) {
                final activo = i == indiceActual;
                return GestureDetector(
                  onTap: () => onTap(i),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: activo ? _coral.withValues(alpha: 0.15) : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          activo ? items[i].$2 : items[i].$1,
                          color: activo ? _coral : _gris,
                          size: 28,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          items[i].$3,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: activo ? FontWeight.bold : FontWeight.w500,
                            color: activo ? _coral : _gris,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// PERFIL
// ─────────────────────────────────────────────
class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});
  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  Map<String, dynamic>? _perfil;
  bool _cargando = true;
  bool _subiendo = false;
  final ImagePicker _picker = ImagePicker();

  static const int _maxFotosGaleria = 6;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final data = await ApiService.obtenerPerfil();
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
          SnackBar(content: Text('Error cargando perfil: $e')),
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
    if (ahora.month < fecha.month || (ahora.month == fecha.month && ahora.day < fecha.day)) {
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

  Future<void> _subirFoto({bool esPerfil = false}) async {
    if (_subiendo) return;
    setState(() => _subiendo = true);
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        final bytes = await image.readAsBytes();
        await ApiService.subirFoto(bytes, image.name, esPerfil: esPerfil);
        await _cargar();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(esPerfil ? 'Foto de perfil actualizada' : 'Foto subida'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al subir foto: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _subiendo = false);
    }
  }

  Future<void> _borrarFoto(int fotoId) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Borrar foto'),
        content: const Text('¿Estás seguro de que quieres borrar esta foto?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      await ApiService.borrarFoto(fotoId);
      await _cargar();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto borrada'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al borrar foto: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _editarPerfil() async {
    final nombreCtrl = TextEditingController(text: _perfil!['nombre'] ?? '');
    final bioCtrl = TextEditingController(text: _perfil!['biografia'] ?? '');
    final ubicacionCtrl = TextEditingController(text: _perfil!['ubicacion_texto'] ?? '');
    String? genero = _perfil!['genero'];
    String? orientacion = _perfil!['orientacion'];
    String? busca = _perfil!['busca'];
    String? intencion = _perfil!['intencion'];
    String? estadoCivil = _perfil!['estado_civil'];
    DateTime? fechaNacimiento = _perfil!['fecha_nacimiento'] != null
        ? DateTime.tryParse(_perfil!['fecha_nacimiento'].toString())
        : null;

    final resultado = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text('Editar perfil'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nombreCtrl, decoration: const InputDecoration(labelText: 'Nombre')),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: fechaNacimiento ?? DateTime(2000),
                      firstDate: DateTime(1950),
                      lastDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
                      builder: (context, child) {
                        return Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.light(primary: Color(0xFFFF8A8A)),
                          ),
                          child: child!,
                        );
                      },
                    );
                    if (picked != null) {
                      setStateDialog(() => fechaNacimiento = picked);
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Fecha de nacimiento',
                      suffixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(
                      fechaNacimiento != null
                          ? '${fechaNacimiento!.day}/${fechaNacimiento!.month}/${fechaNacimiento!.year}'
                          : 'Selecciona una fecha',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(controller: bioCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Biografía')),
                const SizedBox(height: 12),
                TextField(controller: ubicacionCtrl, decoration: const InputDecoration(labelText: 'Ubicación')),
                const SizedBox(height: 16),
                const Align(alignment: Alignment.centerLeft, child: Text('Género', style: TextStyle(fontWeight: FontWeight.bold))),
                Wrap(
                  spacing: 8,
                  children: ['Hombre', 'Mujer', 'No binario', 'Otro'].map((g) {
                    return ChoiceChip(
                      label: Text(g),
                      selected: genero == g,
                      onSelected: (val) => setStateDialog(() => genero = g),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Align(alignment: Alignment.centerLeft, child: Text('Orientación', style: TextStyle(fontWeight: FontWeight.bold))),
                Wrap(
                  spacing: 8,
                  children: ['Heterosexual', 'Gay', 'Lesbiana', 'Bisexual', 'Pansexual'].map((o) {
                    return ChoiceChip(
                      label: Text(o),
                      selected: orientacion == o,
                      onSelected: (val) => setStateDialog(() => orientacion = o),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Align(alignment: Alignment.centerLeft, child: Text('Busca', style: TextStyle(fontWeight: FontWeight.bold))),
                Wrap(
                  spacing: 8,
                  children: ['Hombres', 'Mujeres', 'Todos'].map((b) {
                    return ChoiceChip(
                      label: Text(b),
                      selected: busca == b,
                      onSelected: (val) => setStateDialog(() => busca = b),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Align(alignment: Alignment.centerLeft, child: Text('Intención', style: TextStyle(fontWeight: FontWeight.bold))),
                Wrap(
                  spacing: 8,
                  children: ['seria', 'casual', 'amistad'].map((i) {
                    return ChoiceChip(
                      label: Text(i),
                      selected: intencion == i,
                      onSelected: (val) => setStateDialog(() => intencion = i),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Align(alignment: Alignment.centerLeft, child: Text('Estado civil', style: TextStyle(fontWeight: FontWeight.bold))),
                Wrap(
                  spacing: 8,
                  children: ['Soltero/a', 'En pareja', 'Casado/a', 'Divorciado/a', 'Viudo/a', 'Prefiero no decirlo'].map((e) {
                    return ChoiceChip(
                      label: Text(e),
                      selected: estadoCivil == e,
                      onSelected: (val) => setStateDialog(() => estadoCivil = e),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Guardar')),
          ],
        ),
      ),
    );

    if (resultado == true) {
      try {
        String? fechaFormateada;
        if (fechaNacimiento != null) {
          fechaFormateada = '${fechaNacimiento!.year.toString().padLeft(4, '0')}-'
              '${fechaNacimiento!.month.toString().padLeft(2, '0')}-'
              '${fechaNacimiento!.day.toString().padLeft(2, '0')}';
        }

        await ApiService.actualizarPerfil({
          'nombre': nombreCtrl.text.trim(),
          'biografia': bioCtrl.text.trim(),
          'ubicacion_texto': ubicacionCtrl.text.trim(),
          'genero': genero,
          'orientacion': orientacion,
          'busca': busca,
          'intencion': intencion,
          'fecha_nacimiento': fechaFormateada,
          'estado_civil': estadoCivil,
        });
        await _cargar();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Perfil actualizado'), backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.redAccent),
          );
        }
      }
    }
  }

  void _verFotoGrande(String url) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            InteractiveViewer(
              child: Image.network(url, fit: BoxFit.contain),
            ),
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
    if (_perfil == null) return const Center(child: Text('No se pudo cargar el perfil'));

    final fotos = (_perfil!['fotos'] as List?) ?? [];
    final intereses = (_perfil!['intereses'] as List?) ?? [];
    final fotoPerfil = fotos.isNotEmpty ? fotos.first['url'] : null;
    final fotoPerfilId = fotos.isNotEmpty ? fotos.first['id'] : null;
    final fotosGaleria = fotos.length > 1 ? fotos.sublist(1) : [];
    final edad = _calcularEdad();
    final simbolo = _simboloGenero(_perfil!['genero']);

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _cargar,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Stack(
                children: [
                  GestureDetector(
                    onTap: _subiendo ? null : () => _subirFoto(esPerfil: true),
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFFF8A8A), width: 4),
                      ),
                      child: ClipOval(
                        child: fotoPerfil != null
                            ? Image.network('http://192.168.59.200:3000$fotoPerfil', fit: BoxFit.cover)
                            : Container(
                                color: const Color(0xFFFFE5E5),
                                child: const Icon(Icons.person, size: 80, color: Color(0xFFFF8A8A)),
                              ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: _subiendo ? null : () => _subirFoto(esPerfil: true),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFF8A8A),
                          shape: BoxShape.circle,
                        ),
                        child: _subiendo
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                      ),
                    ),
                  ),
                  if (fotoPerfilId != null)
                    Positioned(
                      top: 0,
                      left: 0,
                      child: GestureDetector(
                        onTap: () => _borrarFoto(int.parse(fotoPerfilId.toString())),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.delete, color: Colors.white, size: 18),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                '$simbolo ${_perfil!['nombre'] ?? 'Sin nombre'}${edad > 0 ? ', $edad' : ''}',
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              if (_perfil!['ubicacion_texto'] != null)
                Text('📍 ${_perfil!['ubicacion_texto']}'),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _editarPerfil,
                icon: const Icon(Icons.edit, size: 18),
                label: const Text('Editar perfil'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF8A8A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                ),
              ),
              const SizedBox(height: 16),
              if (_perfil!['biografia'] != null && _perfil!['biografia'].toString().isNotEmpty)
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
                    _filaInfo('Corazones', '❤️ ${_perfil!['corazones']}/${_perfil!['corazones_max']}'),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (intereses.isNotEmpty) ...[
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Mis intereses', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: intereses.map((i) => Chip(label: Text(i['nombre']))).toList(),
                ),
              ],
              const SizedBox(height: 16),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Mis fotos', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
                itemCount: _maxFotosGaleria,
                itemBuilder: (context, i) {
                  if (i < fotosGaleria.length) {
                    final foto = fotosGaleria[i];
                    final url = 'http://192.168.59.200:3000${foto['url']}';
                    final fotoId = int.parse(foto['id'].toString());
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        GestureDetector(
                          onTap: () => _verFotoGrande(url),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(url, fit: BoxFit.cover),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () => _borrarFoto(fotoId),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.delete, color: Colors.white, size: 16),
                            ),
                          ),
                        ),
                      ],
                    );
                  }
                  return InkWell(
                    onTap: _subiendo ? null : () => _subirFoto(),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: const Center(
                        child: Icon(Icons.add, color: Colors.grey, size: 32),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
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
}

// ─────────────────────────────────────────────
// AJUSTES
// ─────────────────────────────────────────────
class AjustesScreen extends StatelessWidget {
  const AjustesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Ajustes', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Cerrar sesión'),
              onTap: () async {
                await ApiService.cerrarSesion();
                if (context.mounted) {
                  Navigator.pushReplacementNamed(context, '/');
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Política de privacidad'),
              onTap: () {},
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Acerca de Cafune'),
              onTap: () {},
            ),
          ],
        ),
      ),
    );
  }
}