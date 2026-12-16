import 'package:flutter/material.dart';
import 'services/api_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  List<dynamic> _matches = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final data = await ApiService.obtenerMatches();
      if (mounted) {
        setState(() {
          _matches = data;
          _cargando = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) return const Center(child: CircularProgressIndicator());
    if (_matches.isEmpty) return const Center(child: Text('Aún no tienes matches'));

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _cargar,
        child: ListView.builder(
          itemCount: _matches.length,
          itemBuilder: (context, i) {
            final m = _matches[i];
            return ListTile(
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFFF8A8A).withValues(alpha: 0.2),
                child: Text(
                  (m['nombre'] ?? '?')[0].toUpperCase(),
                  style: const TextStyle(color: Color(0xFFFF8A8A)),
                ),
              ),
              title: Text(m['nombre'] ?? ''),
              subtitle: Text(m['biografia'] ?? ''),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatDetalle(
                      matchId: int.parse(m['match_id'].toString()),
                      nombre: m['nombre'] ?? '',
                    ),
                  ),
                );
              },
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
  const ChatDetalle({super.key, required this.matchId, required this.nombre});

  @override
  State<ChatDetalle> createState() => _ChatDetalleState();
}

class _ChatDetalleState extends State<ChatDetalle> {
  final _msgCtrl = TextEditingController();
  List<dynamic> _mensajes = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final data = await ApiService.obtenerMensajes(widget.matchId);
      if (mounted) setState(() => _mensajes = data);
    } catch (e) {
      debugPrint('Error cargando mensajes: $e');
    }
  }

  Future<void> _enviar() async {
    if (_msgCtrl.text.trim().isEmpty) return;
    await ApiService.enviarMensaje(widget.matchId, _msgCtrl.text.trim());
    _msgCtrl.clear();
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.nombre)),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: _mensajes.length,
              itemBuilder: (context, i) {
                final m = _mensajes[i];
                return ListTile(
                  title: Text(m['contenido'] ?? ''),
                  subtitle: Text(m['de_nombre'] ?? ''),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(child: TextField(controller: _msgCtrl, decoration: const InputDecoration(hintText: 'Mensaje...'))),
                IconButton(icon: const Icon(Icons.send), onPressed: _enviar),
              ],
            ),
          ),
        ],
      ),
    );
  }
}