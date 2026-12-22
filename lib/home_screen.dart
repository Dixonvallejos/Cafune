import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'services/api_service.dart';
import 'conoce_screen.dart';
import 'chat_screen.dart';
import 'perfil_publico_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _indiceActual = 1;
  Timer? _notifTimer;
  int _totalNoLeidos = 0;
  WebSocketChannel? _wsChannel;
  StreamSubscription? _wsSub;
  Timer? _wsRetryTimer;
  OverlayEntry? _notifEntry;
  final List<Map<String, dynamic>> _notificacionesPendientes = [];

  final _pantallas = const [
    PerfilScreen(),
    ConoceScreen(),
    LikesVisitasScreen(),
    ChatScreen(),
    AjustesScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _conectarWebSocket();
    // Polling de respaldo corto por si el WebSocket se desconecta.
    _notifTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _verificarNotificaciones(),
    );
  }

  Future<void> _conectarWebSocket() async {
    await ApiService.cargarToken();
    _wsChannel = ApiService.conectarWS();
    if (_wsChannel == null) return;

    _wsSub = _wsChannel!.stream.listen(
      (data) async {
        try {
          final msg = jsonDecode(data);
          if (msg['type'] == 'mensaje_nuevo') {
            final mensaje = msg['mensaje'];
            final matchId = msg['matchId'];

            if (_indiceActual == 3) return;

            final matches = await ApiService.obtenerMatches();
            dynamic match;
            for (final m in matches) {
              if (m['match_id'].toString() == matchId.toString()) {
                match = m;
                break;
              }
            }

            if (match != null && mensaje != null) {
              final nueva = {
                'nombre': match['nombre'],
                'foto': match['foto_principal'],
                'mensaje': mensaje['contenido'] ?? 'Te escribió',
                'usuario_id': match['usuario_id'],
              };
              if (!_notificacionesPendientes.any(
                (e) =>
                    e['usuario_id'] == nueva['usuario_id'] &&
                    e['mensaje'] == nueva['mensaje'],
              )) {
                _notificacionesPendientes.add(nueva);
              }
              _mostrarNotificaciones();
            }
          }
        } catch (_) {}
      },
      onDone: _programarReconexionWebSocket,
      onError: (_) => _programarReconexionWebSocket(),
    );
  }

  void _programarReconexionWebSocket() {
    if (!mounted) return;
    _wsRetryTimer?.cancel();
    _wsRetryTimer = Timer(const Duration(seconds: 3), () {
      _wsSub?.cancel();
      _wsChannel?.sink.close();
      _conectarWebSocket();
    });
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    _wsChannel?.sink.close();
    _wsRetryTimer?.cancel();
    _notifTimer?.cancel();
    _notifEntry?.remove();
    super.dispose();
  }

  Future<void> _verificarNotificaciones() async {
    try {
      final matches = await ApiService.obtenerMatches();
      int total = 0;
      final nuevas = <Map<String, dynamic>>[];
      for (final m in matches) {
        final n = int.tryParse(m['no_leidos']?.toString() ?? '0') ?? 0;
        total += n;
        if (n > 0) {
          nuevas.add({
            'nombre': m['nombre'],
            'foto': m['foto_principal'],
            'mensaje': m['ultimo_mensaje'] ?? 'Te escribió',
            'usuario_id': m['usuario_id'],
          });
        }
      }

      if (total > _totalNoLeidos && _indiceActual != 3 && nuevas.isNotEmpty) {
        for (final n in nuevas) {
          if (!_notificacionesPendientes.any(
            (e) =>
                e['usuario_id'] == n['usuario_id'] &&
                e['mensaje'] == n['mensaje'],
          )) {
            _notificacionesPendientes.add(n);
          }
        }
        _mostrarNotificaciones();
      }
      _totalNoLeidos = total;
    } catch (_) {}
  }

  void _mostrarNotificaciones() {
    if (_notifEntry != null) {
      _notifEntry!.remove();
      _notifEntry = null;
    }

    _notifEntry = OverlayEntry(
      builder: (context) => Positioned(
        bottom: MediaQuery.of(context).padding.bottom + 88,
        right: 16,
        child: Material(
          color: Colors.transparent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: _notificacionesPendientes.map((n) {
              return Container(
                width: 240,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                  border: Border.all(color: const Color(0xFFF0F0F0)),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.network(
                        n['foto'] != null
                            ? 'http://192.168.59.200:3000${n['foto']}'
                            : 'http://192.168.59.200:3000/uploads/fotos/perfil_sin_foto.png',
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            n['nombre'] ?? 'Nuevo mensaje',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            n['mensaje'] ?? 'Te escribió',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(_notifEntry!);

    Future.delayed(const Duration(seconds: 4), () {
      if (_notifEntry != null) {
        _notifEntry!.remove();
        _notifEntry = null;
        _notificacionesPendientes.clear();
      }
    });
  }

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

// ─────────────────────────────────────────────
// BARRA INFERIOR
// ─────────────────────────────────────────────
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
      (
        Icons.local_fire_department_outlined,
        Icons.local_fire_department_rounded,
        'Conoce',
      ),
      (Icons.favorite_border_rounded, Icons.favorite_rounded, 'Likes'),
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: activo
                          ? _coral.withValues(alpha: 0.15)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          activo ? items[i].$2 : items[i].$1,
                          color: activo ? _coral : _gris,
                          size: 26,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          items[i].$3,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: activo
                                ? FontWeight.bold
                                : FontWeight.w500,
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
// LIKES Y VISITAS
// ─────────────────────────────────────────────
class LikesVisitasScreen extends StatefulWidget {
  const LikesVisitasScreen({super.key});
  @override
  State<LikesVisitasScreen> createState() => _LikesVisitasScreenState();
}

class _LikesVisitasScreenState extends State<LikesVisitasScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _likes = [];
  List<dynamic> _visitas = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final likes = await ApiService.obtenerLikesRecibidos();
      final visitas = await ApiService.obtenerVistas();
      if (mounted) {
        setState(() {
          _likes = likes;
          _visitas = visitas;
          _cargando = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _cargando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _darLikeDesdeLista(dynamic persona) async {
    try {
      final res = await ApiService.darLike(int.parse(persona['id'].toString()));
      if (!mounted) return;
      if (res['es_match'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('¡Match con ${persona['nombre']}! 🎉'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Like enviado')));
      }
      _cargar();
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

  Future<void> _abrirPerfil(dynamic persona) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PerfilPublicoScreen(
          usuarioId: int.parse(persona['id'].toString()),
          nombre: persona['nombre'],
        ),
      ),
    );
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Likes y Visitas',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),
                IconButton(icon: const Icon(Icons.refresh), onPressed: _cargar),
              ],
            ),
          ),
          TabBar(
            controller: _tabController,
            labelColor: const Color(0xFFFF8A8A),
            unselectedLabelColor: Colors.grey,
            indicatorColor: const Color(0xFFFF8A8A),
            tabs: const [
              Tab(icon: Icon(Icons.favorite), text: 'Me gusta'),
              Tab(icon: Icon(Icons.visibility), text: 'Visitas'),
            ],
          ),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _listaPersonas(
                        _likes,
                        Icons.favorite,
                        const Color(0xFFFF8A8A),
                        'Aún no tenés likes recibidos',
                      ),
                      _listaPersonas(
                        _visitas,
                        Icons.visibility,
                        const Color(0xFF6B9FFF),
                        'Aún no tenés visitas',
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _listaPersonas(
    List<dynamic> personas,
    IconData icono,
    Color color,
    String mensajeVacio,
  ) {
    if (personas.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icono, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              mensajeVacio,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: personas.length,
      itemBuilder: (context, i) {
        final p = personas[i];
        final fotoUrl = p['foto_principal'] != null
            ? 'http://192.168.59.200:3000${p['foto_principal']}'
            : 'http://192.168.59.200:3000/uploads/fotos/perfil_sin_foto.png';

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(12),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                fotoUrl,
                width: 60,
                height: 60,
                fit: BoxFit.cover,
              ),
            ),
            title: Text(
              '${p['nombre'] ?? 'Sin nombre'}${p['edad'] != null ? ', ${p['edad']}' : ''}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              p['ubicacion_texto'] ?? p['biografia'] ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(icono, color: color),
                  onPressed: () => _darLikeDesdeLista(p),
                ),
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
                          await ApiService.bloquearUsuario(
                            int.parse(p['id'].toString()),
                          );
                          _cargar();

                          if (mounted) {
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
                          Text('Bloquear', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            onTap: () => _abrirPerfil(p),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
// PERFIL PROPIO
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
  static const String _fotoDefault =
      'http://192.168.59.200:3000/uploads/fotos/perfil_sin_foto.png';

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
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error cargando perfil: $e')));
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
              content: Text(
                esPerfil ? 'Foto de perfil actualizada' : 'Foto subida',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al subir foto: $e'),
            backgroundColor: Colors.redAccent,
          ),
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
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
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
          const SnackBar(
            content: Text('Foto borrada'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al borrar foto: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _editarPerfil() async {
    final nombreCtrl = TextEditingController(text: _perfil!['nombre'] ?? '');
    final bioCtrl = TextEditingController(text: _perfil!['biografia'] ?? '');
    final ubicacionCtrl = TextEditingController(
      text: _perfil!['ubicacion_texto'] ?? '',
    );
    double? latitud = double.tryParse(_perfil!['latitud']?.toString() ?? '');
    double? longitud = double.tryParse(_perfil!['longitud']?.toString() ?? '');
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
                TextField(
                  controller: nombreCtrl,
                  decoration: const InputDecoration(labelText: 'Nombre'),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: fechaNacimiento ?? DateTime(2000),
                      firstDate: DateTime(1950),
                      lastDate: DateTime.now().subtract(
                        const Duration(days: 365 * 18),
                      ),
                      builder: (context, child) {
                        return Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.light(
                              primary: Color(0xFFFF8A8A),
                            ),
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
                TextField(
                  controller: bioCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Biografía'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ubicacionCtrl,
                  onChanged: (_) {
                    latitud = null;
                    longitud = null;
                    setStateDialog(() {});
                  },
                  decoration: const InputDecoration(labelText: 'Ubicación'),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () async {
                      try {
                        var permission = await Geolocator.checkPermission();
                        if (permission == LocationPermission.denied) {
                          permission = await Geolocator.requestPermission();
                        }
                        if (permission == LocationPermission.denied ||
                            permission == LocationPermission.deniedForever) {
                          throw Exception('Permiso de ubicación denegado');
                        }

                        final position = await Geolocator.getCurrentPosition(
                          locationSettings: const LocationSettings(
                            accuracy: LocationAccuracy.high,
                            timeLimit: Duration(seconds: 10),
                          ),
                        );
                        setStateDialog(() {
                          latitud = position.latitude;
                          longitud = position.longitude;
                        });
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('No se pudo obtener ubicación: $e'),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.my_location),
                    label: Text(
                      latitud != null && longitud != null
                          ? 'Actualizar ubicación GPS'
                          : 'Usar ubicación GPS',
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    latitud != null && longitud != null
                        ? 'Coordenadas listas para buscar por distancia'
                        : 'Opcional: sin GPS, priorizaremos intereses',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 16),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Género',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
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
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Orientación',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  children:
                      [
                        'Heterosexual',
                        'Gay',
                        'Lesbiana',
                        'Bisexual',
                        'Pansexual',
                      ].map((o) {
                        return ChoiceChip(
                          label: Text(o),
                          selected: orientacion == o,
                          onSelected: (val) =>
                              setStateDialog(() => orientacion = o),
                        );
                      }).toList(),
                ),
                const SizedBox(height: 16),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Busca',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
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
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Intención',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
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
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Estado civil',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  children:
                      [
                        'Soltero/a',
                        'En pareja',
                        'Casado/a',
                        'Divorciado/a',
                        'Viudo/a',
                        'Prefiero no decirlo',
                      ].map((e) {
                        return ChoiceChip(
                          label: Text(e),
                          selected: estadoCivil == e,
                          onSelected: (val) =>
                              setStateDialog(() => estadoCivil = e),
                        );
                      }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (resultado == true) {
      try {
        String? fechaFormateada;
        if (fechaNacimiento != null) {
          fechaFormateada =
              '${fechaNacimiento!.year.toString().padLeft(4, '0')}-'
              '${fechaNacimiento!.month.toString().padLeft(2, '0')}-'
              '${fechaNacimiento!.day.toString().padLeft(2, '0')}';
        }

        await ApiService.actualizarPerfil({
          'nombre': nombreCtrl.text.trim(),
          'biografia': bioCtrl.text.trim(),
          'ubicacion_texto': ubicacionCtrl.text.trim(),
          'latitud': latitud,
          'longitud': longitud,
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
            const SnackBar(
              content: Text('Perfil actualizado'),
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

  void _verFotoGrande(String url) {
    showDialog(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black.withValues(alpha: 0.92),
        child: Stack(
          children: [
            SizedBox.expand(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Image.network(url, fit: BoxFit.contain),
                ),
              ),
            ),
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

  @override
  Widget build(BuildContext context) {
    if (_cargando) return const Center(child: CircularProgressIndicator());
    if (_perfil == null)
      return const Center(child: Text('No se pudo cargar el perfil'));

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
                        border: Border.all(
                          color: const Color(0xFFFF8A8A),
                          width: 4,
                        ),
                      ),
                      child: ClipOval(
                        child: fotoPerfil != null
                            ? Image.network(
                                'http://192.168.59.200:3000$fotoPerfil',
                                fit: BoxFit.cover,
                              )
                            : Image.network(_fotoDefault, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: _subiendo
                          ? null
                          : () => _subirFoto(esPerfil: true),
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
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.camera_alt,
                                color: Colors.white,
                                size: 18,
                              ),
                      ),
                    ),
                  ),
                  if (fotoPerfilId != null)
                    Positioned(
                      top: 0,
                      left: 0,
                      child: GestureDetector(
                        onTap: () =>
                            _borrarFoto(int.parse(fotoPerfilId.toString())),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.delete,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                '$simbolo ${_perfil!['nombre'] ?? 'Sin nombre'}${edad > 0 ? ', $edad' : ''}',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                ),
              ),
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
                  child: Text(
                    _perfil!['biografia'],
                    textAlign: TextAlign.center,
                  ),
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
                    _filaInfo(
                      'Corazones',
                      '❤️ ${_perfil!['corazones']}/${_perfil!['corazones_max']}',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (intereses.isNotEmpty) ...[
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Mis intereses',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: intereses
                      .map((i) => Chip(label: Text(i['nombre'])))
                      .toList(),
                ),
              ],
              const SizedBox(height: 16),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Mis fotos',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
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
                              child: const Icon(
                                Icons.delete,
                                color: Colors.white,
                                size: 16,
                              ),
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
          Text(
            etiqueta,
            style: const TextStyle(color: Colors.grey, fontSize: 14),
          ),
          Text(valor, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// AJUSTES
// ─────────────────────────────────────────────
class AjustesScreen extends StatefulWidget {
  const AjustesScreen({super.key});

  @override
  State<AjustesScreen> createState() => _AjustesScreenState();
}

class _AjustesScreenState extends State<AjustesScreen> {
  int _radioBusquedaKm = ApiService.radioBusquedaPredeterminadoKm;

  @override
  void initState() {
    super.initState();
    _cargarRadioBusqueda();
  }

  Future<void> _cargarRadioBusqueda() async {
    try {
      final radio = await ApiService.cargarRadioBusquedaKm();
      if (mounted) setState(() => _radioBusquedaKm = radio);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar distancia: $e')),
        );
      }
    }
  }

  Future<void> _guardarRadioBusqueda(double radio) async {
    final radioKm = radio.round();
    setState(() => _radioBusquedaKm = radioKm);
    try {
      await ApiService.guardarRadioBusquedaKm(radioKm);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar distancia: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ajustes',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.location_on_outlined),
                        SizedBox(width: 8),
                        Text(
                          'Distancia para conocer personas',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Hasta $_radioBusquedaKm km de distancia',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                    Slider(
                      value: _radioBusquedaKm.toDouble(),
                      min: 5,
                      max: 500,
                      divisions: 99,
                      label: '$_radioBusquedaKm km',
                      onChanged: (radio) {
                        setState(() => _radioBusquedaKm = radio.round());
                      },
                      onChangeEnd: _guardarRadioBusqueda,
                    ),
                    Text(
                      'El radio se guardará en este dispositivo. El filtrado '
                      'por distancia se activará al conectar el servidor.',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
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
              leading: const Icon(Icons.block, color: Colors.red),
              title: const Text('Usuarios bloqueados'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BloqueadosScreen()),
                );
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

// ─────────────────────────────────────────────
// USUARIOS BLOQUEADOS
// ─────────────────────────────────────────────
class BloqueadosScreen extends StatefulWidget {
  const BloqueadosScreen({super.key});

  @override
  State<BloqueadosScreen> createState() => _BloqueadosScreenState();
}

class _BloqueadosScreenState extends State<BloqueadosScreen> {
  List<dynamic> _bloqueados = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final data = await ApiService.obtenerBloqueados();
      if (mounted) {
        setState(() {
          _bloqueados = data;
          _cargando = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _cargando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar usuarios bloqueados: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _desbloquear(int usuarioId) async {
    try {
      await ApiService.desbloquearUsuario(usuarioId);
      await _cargar();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Usuario desbloqueado'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Usuarios bloqueados')),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _bloqueados.isEmpty
          ? const Center(child: Text('No tenés usuarios bloqueados'))
          : ListView.builder(
              itemCount: _bloqueados.length,
              itemBuilder: (context, i) {
                final b = _bloqueados[i];
                final fotoUrl = b['foto_principal'] != null
                    ? 'http://192.168.59.200:3000${b['foto_principal']}'
                    : 'http://192.168.59.200:3000/uploads/fotos/perfil_sin_foto.png';

                return ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.network(
                      fotoUrl,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                    ),
                  ),
                  title: Text(b['nombre'] ?? ''),
                  trailing: TextButton(
                    onPressed: () =>
                        _desbloquear(int.parse(b['id'].toString())),
                    child: const Text('Desbloquear'),
                  ),
                );
              },
            ),
    );
  }
}
