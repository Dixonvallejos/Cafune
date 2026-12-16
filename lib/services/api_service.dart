import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'http://192.168.59.200:3000/api';

  static String? _token;

  static Future<void> guardarToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  static Future<String?> cargarToken() async {
    if (_token != null) return _token;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token');
    return _token;
  }

  static Future<void> cerrarSesion() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  static Future<Map<String, String>> _headers({bool auth = true}) async {
    final headers = {'Content-Type': 'application/json'};
    if (auth) {
      final token = await cargarToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  // ── AUTH ──
  static Future<Map<String, dynamic>> registro({
    required String email,
    required String password,
    required String nombre,
    required String fechaNacimiento,
    required String genero,
    required String orientacion,
    required String busca,
    String? biografia,
    String? ubicacion,
    String? intencion,
    String? estadoCivil,
    List<int>? intereses,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: await _headers(auth: false),
      body: jsonEncode({
        'email': email,
        'password': password,
        'nombre': nombre,
        'fecha_nacimiento': fechaNacimiento,
        'genero': genero,
        'orientacion': orientacion,
        'busca': busca,
        'biografia': biografia,
        'ubicacion_texto': ubicacion,
        'intencion': intencion,
        'estado_civil': estadoCivil,
        'intereses': intereses,
      }),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode == 201) {
      await guardarToken(data['token']);
      return data;
    }
    throw Exception(data['error'] ?? 'Error en registro');
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: await _headers(auth: false),
      body: jsonEncode({'email': email, 'password': password}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode == 200) {
      await guardarToken(data['token']);
      return data;
    }
    throw Exception(data['error'] ?? 'Credenciales inválidas');
  }

  // ── PERFIL ──
  static Future<Map<String, dynamic>> obtenerPerfil() async {
    final res = await http.get(
      Uri.parse('$baseUrl/perfil'),
      headers: await _headers(),
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception('Error al obtener perfil');
  }

  static Future<Map<String, dynamic>> actualizarPerfil(Map<String, dynamic> datos) async {
    final res = await http.put(
      Uri.parse('$baseUrl/perfil'),
      headers: await _headers(),
      body: jsonEncode(datos),
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception('Error al actualizar perfil');
  }

  // ── FOTOS ──
  static Future<Map<String, dynamic>> subirFoto(
    List<int> bytes,
    String filename, {
    bool esPerfil = false,
  }) async {
    final token = await cargarToken();
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/fotos'));
    req.headers['Authorization'] = 'Bearer $token';
    req.fields['es_perfil'] = esPerfil.toString();
    req.files.add(http.MultipartFile.fromBytes('foto', bytes, filename: filename));
    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode == 201) return jsonDecode(res.body);
    throw Exception('Error al subir foto (${res.statusCode}): ${res.body}');
  }

  static Future<void> borrarFoto(int fotoId) async {
    final res = await http.delete(
      Uri.parse('$baseUrl/fotos/$fotoId'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Error al borrar foto: ${res.body}');
    }
  }

  // ── CANDIDATOS ──
  static Future<List<dynamic>> obtenerCandidatos() async {
    final res = await http.get(
      Uri.parse('$baseUrl/candidatos'),
      headers: await _headers(),
    );
    if (res.statusCode == 200) {
      return jsonDecode(res.body)['candidatos'] ?? [];
    }
    throw Exception('Error al obtener candidatos');
  }

  // ── LIKES ──
  static Future<Map<String, dynamic>> darLike(int aUsuarioId) async {
    final res = await http.post(
      Uri.parse('$baseUrl/likes'),
      headers: await _headers(),
      body: jsonEncode({'a_usuario_id': aUsuarioId}),
    );
    return jsonDecode(res.body);
  }

  // ── MATCHES ──
  static Future<List<dynamic>> obtenerMatches() async {
    final res = await http.get(
      Uri.parse('$baseUrl/matches'),
      headers: await _headers(),
    );
    if (res.statusCode == 200) return jsonDecode(res.body)['matches'] ?? [];
    throw Exception('Error al obtener matches');
  }

  // ── CHAT ──
  static Future<List<dynamic>> obtenerMensajes(int matchId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/chat/$matchId/mensajes'),
      headers: await _headers(),
    );
    if (res.statusCode == 200) return jsonDecode(res.body)['mensajes'] ?? [];
    throw Exception('Error al obtener mensajes');
  }

  static Future<Map<String, dynamic>> enviarMensaje(int matchId, String contenido) async {
    final res = await http.post(
      Uri.parse('$baseUrl/chat/$matchId/mensajes'),
      headers: await _headers(),
      body: jsonEncode({'contenido': contenido}),
    );
    if (res.statusCode == 201) return jsonDecode(res.body);
    throw Exception('Error al enviar mensaje');
  }
}