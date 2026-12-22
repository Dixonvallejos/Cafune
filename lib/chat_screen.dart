import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'services/api_service.dart';
import 'perfil_publico_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  List<dynamic> _matches = [];
  bool _cargando = true;
  String? _errorCarga;
  Timer? _timer;
  Timer? _wsRetryTimer;
  WebSocketChannel? _wsChannel;
  StreamSubscription<dynamic>? _wsSub;
  final Set<int> _usuariosBloqueados = {};
  bool _bloqueadosCargados = false;

  static const String _fotoDefault =
      'http://192.168.59.200:3000/uploads/fotos/perfil_sin_foto.png';

  @override
  void initState() {
    super.initState();
    _cargar();
    _conectarWebSocket();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _cargar());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _wsRetryTimer?.cancel();
    _wsSub?.cancel();
    _wsChannel?.sink.close();
    super.dispose();
  }

  Future<void> _conectarWebSocket() async {
    await ApiService.cargarToken();
    _wsChannel = ApiService.conectarWS();
    if (_wsChannel == null) return;

    _wsSub = _wsChannel!.stream.listen(
      (data) {
        try {
          final msg = jsonDecode(data);
          if (msg['type'] == 'mensaje_nuevo' && mounted) {
            _cargar();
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

  Future<void> _cargar({bool refrescarBloqueados = false}) async {
    try {
      final data = await ApiService.obtenerMatches();
      if (!_bloqueadosCargados || refrescarBloqueados) {
        final bloqueados = await ApiService.obtenerBloqueados();
        _usuariosBloqueados
          ..clear()
          ..addAll(
            bloqueados
                .map(
                  (b) => int.tryParse((b['id'] ?? b['usuario_id']).toString()),
                )
                .whereType<int>(),
          );
        _bloqueadosCargados = true;
      }
      if (mounted) {
        setState(() {
          _matches = data.where((match) {
            final usuarioId = int.tryParse(
              (match['usuario_id'] ?? match['id']).toString(),
            );
            return usuarioId == null ||
                !_usuariosBloqueados.contains(usuarioId);
          }).toList();
          _cargando = false;
          _errorCarga = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _cargando = false;
          _errorCarga = e.toString();
        });
      }
    }
  }

  String _formatearNoLeidos(int n) => n > 4 ? '+4' : '$n';

  Future<void> _bloquearUsuario(int usuarioId) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Bloquear usuario?'),
        content: const Text('No volverás a ver a esta persona en la app.'),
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
        _usuariosBloqueados.add(usuarioId);
        if (mounted) {
          setState(() {
            _matches.removeWhere(
              (match) =>
                  int.tryParse(
                    (match['usuario_id'] ?? match['id']).toString(),
                  ) ==
                  usuarioId,
            );
          });
        }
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

  @override
  Widget build(BuildContext context) {
    if (_cargando) return const Center(child: CircularProgressIndicator());
    if (_errorCarga != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('No se pudieron cargar tus chats.'),
              const SizedBox(height: 8),
              Text(
                _errorCarga!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => _cargar(refrescarBloqueados: true),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (_matches.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 80,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 16),
            Text(
              'Aún no tenés matches',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Cuando hagas match, aparecerán acá',
              style: TextStyle(color: Colors.grey.shade400),
            ),
          ],
        ),
      );
    }

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _cargar,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _matches.length,
          itemBuilder: (context, i) {
            final m = _matches[i];
            final fotoUrl = m['foto_principal'] != null
                ? 'http://192.168.59.200:3000${m['foto_principal']}'
                : _fotoDefault;
            final noLeidos =
                int.tryParse(m['no_leidos']?.toString() ?? '0') ?? 0;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                leading: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PerfilPublicoScreen(
                          usuarioId: int.parse(m['usuario_id'].toString()),
                          nombre: m['nombre'],
                        ),
                      ),
                    );
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: Image.network(
                      fotoUrl,
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                title: Text(
                  m['nombre'] ?? '',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  m['ultimo_mensaje'] ?? m['biografia'] ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (noLeidos > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          _formatearNoLeidos(noLeidos),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'bloquear') {
                          _bloquearUsuario(
                            int.parse(m['usuario_id'].toString()),
                          );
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
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatDetalle(
                        matchId: int.parse(m['match_id'].toString()),
                        nombre: m['nombre'] ?? '',
                        fotoUrl: fotoUrl,
                        usuarioId: int.parse(m['usuario_id'].toString()),
                      ),
                    ),
                  );
                  _cargar(refrescarBloqueados: true);
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class ChatDetalle extends StatefulWidget {
  final int matchId;
  final String nombre;
  final String fotoUrl;
  final int usuarioId;

  const ChatDetalle({
    super.key,
    required this.matchId,
    required this.nombre,
    required this.fotoUrl,
    required this.usuarioId,
  });

  @override
  State<ChatDetalle> createState() => _ChatDetalleState();
}

class _ChatDetalleState extends State<ChatDetalle> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _focusNode = FocusNode();
  List<dynamic> _mensajes = [];
  Timer? _timer;
  int? _miId;
  WebSocketChannel? _wsChannel;
  StreamSubscription? _wsSub;
  Timer? _wsRetryTimer;

  static const List<String> _emojis = [
    '😀',
    '😂',
    '😍',
    '🥰',
    '😘',
    '😎',
    '🤔',
    '😅',
    '😭',
    '😡',
    '🥳',
    '🤗',
    '😴',
    '🤤',
    '🙃',
    '😇',
    '❤️',
    '💕',
    '💖',
    '💘',
    '💔',
    '👍',
    '👎',
    '👏',
    '🙏',
    '💪',
    '🎉',
    '🔥',
    '✨',
    '🌟',
    '💯',
    '🍕',
  ];

  @override
  void initState() {
    super.initState();
    _cargarId();
    _cargar();
    _conectarWebSocket();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _cargar());
  }

  Future<void> _cargarId() async {
    _miId = await ApiService.cargarUsuarioId();
  }

  Future<void> _conectarWebSocket() async {
    await ApiService.cargarToken();
    _wsChannel = ApiService.conectarWS();
    if (_wsChannel == null) return;

    _wsChannel!.sink.add(
      jsonEncode({
        'type': 'suscribir',
        'matchIds': [widget.matchId],
      }),
    );

    _wsSub = _wsChannel!.stream.listen(
      (data) {
        try {
          final msg = jsonDecode(data);
          if (msg['type'] == 'mensaje_nuevo' &&
              msg['matchId'].toString() == widget.matchId.toString()) {
            final nuevo = msg['mensaje'];
            if (nuevo != null) {
              final yaEsta = _mensajes.any((m) => m['id'] == nuevo['id']);
              if (!yaEsta) {
                setState(() {
                  _mensajes.add({
                    'id': nuevo['id'],
                    'contenido': nuevo['contenido'],
                    'de_usuario_id': nuevo['de_usuario_id'],
                    'de_nombre': nuevo['de_nombre'] ?? '',
                    'creado_en': nuevo['creado_en'],
                  });
                });
                Future.delayed(const Duration(milliseconds: 100), () {
                  if (_scrollCtrl.hasClients) {
                    _scrollCtrl.animateTo(
                      _scrollCtrl.position.maxScrollExtent,
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOut,
                    );
                  }
                });
              }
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
    _timer?.cancel();
    _wsRetryTimer?.cancel();
    _wsSub?.cancel();
    _wsChannel?.sink.close();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    try {
      final data = await ApiService.obtenerMensajes(widget.matchId);
      if (mounted) {
        setState(() => _mensajes = data);
        Future.delayed(const Duration(milliseconds: 100), () {
          if (_scrollCtrl.hasClients) {
            _scrollCtrl.animateTo(
              _scrollCtrl.position.maxScrollExtent,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
            );
          }
        });
      }
    } catch (e) {
      debugPrint('Error cargando mensajes: $e');
    }
  }

  Future<void> _enviar() async {
    if (_msgCtrl.text.trim().isEmpty) return;
    final contenido = _msgCtrl.text.trim();
    _msgCtrl.clear();
    await ApiService.enviarMensaje(widget.matchId, contenido);
    _cargar();
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _focusNode.requestFocus();
    });
  }

  void _mostrarEmojis() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Elegí un emoji',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _emojis.map((e) {
                return GestureDetector(
                  onTap: () {
                    _msgCtrl.text = _msgCtrl.text + e;
                    Navigator.pop(context);
                    Future.delayed(const Duration(milliseconds: 100), () {
                      if (mounted) _focusNode.requestFocus();
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0F2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(e, style: const TextStyle(fontSize: 24)),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copiarMensaje(String texto) async {
    await Clipboard.setData(ClipboardData(text: texto));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mensaje copiado'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  Future<void> _abrirLink(String url) async {
    final uri = Uri.parse(url);
    try {
      await launchUrl(
        uri,
        mode: LaunchMode.platformDefault,
        webOnlyWindowName: '_blank',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('No se pudo abrir: $url')));
      }
    }
  }

  Future<void> _bloquearUsuario() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Bloquear usuario?'),
        content: const Text('No volverás a ver a esta persona en la app.'),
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

  List<InlineSpan> _construirTexto(String texto, bool esMio) {
    final regex = RegExp(r'(https?:\/\/[^\s]+)');
    final matches = regex.allMatches(texto);
    final spans = <InlineSpan>[];
    int lastIndex = 0;
    final colorBase = esMio ? Colors.white : Colors.black;
    final colorLink = esMio ? Colors.white : Colors.blue;

    for (final match in matches) {
      if (match.start > lastIndex) {
        spans.add(
          TextSpan(
            text: texto.substring(lastIndex, match.start),
            style: TextStyle(color: colorBase),
          ),
        );
      }
      final url = match.group(0)!;
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: _HoverLink(
            texto: url,
            color: colorLink,
            onTap: () => _abrirLink(url),
          ),
        ),
      );
      lastIndex = match.end;
    }

    if (lastIndex < texto.length) {
      spans.add(
        TextSpan(
          text: texto.substring(lastIndex),
          style: TextStyle(color: colorBase),
        ),
      );
    }

    return spans;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFBF7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
        title: InkWell(
          borderRadius: BorderRadius.circular(30),
          splashColor: const Color(0xFFFF8A8A).withValues(alpha: 0.2),
          highlightColor: const Color(0xFFFF8A8A).withValues(alpha: 0.1),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PerfilPublicoScreen(
                  usuarioId: widget.usuarioId,
                  nombre: widget.nombre,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.network(
                    widget.fotoUrl,
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 10),
                Text(widget.nombre),
              ],
            ),
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'bloquear') _bloquearUsuario();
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFF0F0F0), height: 1),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFFF5F2), Color(0xFFFFFBF7)],
                ),
              ),
              child: ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.all(16),
                itemCount: _mensajes.length,
                itemBuilder: (context, i) {
                  final m = _mensajes[i];
                  final esMio =
                      _miId != null &&
                      m['de_usuario_id'].toString() == _miId.toString();
                  final contenido = m['contenido'] ?? '';

                  return Align(
                    alignment: esMio
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: GestureDetector(
                      onLongPress: () => _copiarMensaje(contenido),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: esMio ? const Color(0xFFFF8A8A) : Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(esMio ? 16 : 4),
                            bottomRight: Radius.circular(esMio ? 4 : 16),
                          ),
                          boxShadow: esMio
                              ? []
                              : [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                        ),
                        child: Column(
                          crossAxisAlignment: esMio
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            RichText(
                              text: TextSpan(
                                style: TextStyle(
                                  fontSize: 15,
                                  color: esMio ? Colors.white : Colors.black,
                                ),
                                children: _construirTexto(contenido, esMio),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              esMio ? 'Tú' : (m['de_nombre'] ?? ''),
                              style: TextStyle(
                                fontSize: 11,
                                color: esMio
                                    ? Colors.white70
                                    : Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.emoji_emotions_outlined,
                    color: Color(0xFFFF8A8A),
                  ),
                  onPressed: _mostrarEmojis,
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFFFF0F2),
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    focusNode: _focusNode,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _enviar(),
                    decoration: InputDecoration(
                      hintText: 'Mensaje...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: const Color(0xFFFF8A8A),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: _enviar,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HoverLink extends StatefulWidget {
  final String texto;
  final Color color;
  final VoidCallback onTap;

  const _HoverLink({
    required this.texto,
    required this.color,
    required this.onTap,
  });

  @override
  State<_HoverLink> createState() => _HoverLinkState();
}

class _HoverLinkState extends State<_HoverLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Text(
          widget.texto,
          style: TextStyle(
            color: widget.color,
            decoration: TextDecoration.underline,
            decorationColor: widget.color,
            fontWeight: _hover ? FontWeight.bold : FontWeight.w600,
            fontSize: _hover ? 15.5 : 15,
          ),
        ),
      ),
    );
  }
}
