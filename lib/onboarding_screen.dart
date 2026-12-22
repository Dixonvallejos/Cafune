import 'dart:io';
import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import 'home_screen.dart';
import 'services/api_service.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _pasoActual = 0;
  final int _totalPasos = 7;

  static const Color _coral = Color(0xFFFF8A8A);
  static const Color _textoOscuro = Color(0xFF333333);

  final _nombreController = TextEditingController();
  final _anioNacimientoController = TextEditingController();
  final _bioController = TextEditingController();
  final _ubicacionController = TextEditingController();
  double? _latitud;
  double? _longitud;

  String? _generoSeleccionado;
  String? _orientacionSeleccionada;
  String? _buscaSeleccionado;
  String? _intencionSeleccionada;
  String? _estadoCivilSeleccionado;

  final Map<String, List<String>> _categoriasIntereses = {
    'Deportes': [
      'Fútbol',
      'Artes Marciales',
      'Boxeo',
      'Gimnasio',
      'Ciclismo',
      'Running',
    ],
    'Música': ['Pop', 'Rock', 'Reggaeton', 'Indie', 'Clásica', 'Jazz'],
    'Cine y Series': [
      'Acción',
      'Comedia',
      'Terror',
      'Ciencia Ficción',
      'Anime',
      'Documentales',
    ],
    'Animales': ['Perros', 'Gatos', 'Aves', 'Animales Exóticos'],
  };
  final List<String> _interesesSeleccionados = [];

  DateTime? _fechaNacimientoCompleta;
  String? _fechaNacimiento;

  final ImagePicker _picker = ImagePicker();
  final List<XFile> _fotosSeleccionadas = [];

  List<Map<String, String>> _sugerenciasUbicacion = [];
  bool _buscandoUbicacion = false;
  Timer? _debounce;
  bool _isLoading = false;

  Future<void> _buscarUbicaciones(String query) async {
    if (query.trim().length < 3) {
      setState(() => _sugerenciasUbicacion = []);
      return;
    }

    setState(() => _buscandoUbicacion = true);

    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search?format=json&q=${Uri.encodeComponent(query)}&countrycodes=ar&limit=6&addressdetails=1',
      );
      final response = await http.get(
        url,
        headers: {'User-Agent': 'CafuneApp/1.0 (contacto@cafune.app)'},
      );

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        final List<Map<String, String>> resultados = [];

        for (final item in data) {
          final address = item['address'];
          if (address == null) continue;

          final ciudad =
              address['city'] ??
              address['town'] ??
              address['village'] ??
              address['state'] ??
              '';
          final provincia = address['state'] ?? '';
          final barrio =
              address['suburb'] ??
              address['neighbourhood'] ??
              address['city_district'] ??
              '';

          String nombreMostrado;
          if (barrio.isNotEmpty && ciudad.isNotEmpty) {
            nombreMostrado = '$barrio, $ciudad';
          } else if (ciudad.isNotEmpty) {
            nombreMostrado = ciudad;
          } else {
            nombreMostrado = item['display_name'] ?? '';
          }

          if (!resultados.any((r) => r['nombre'] == nombreMostrado)) {
            resultados.add({
              'nombre': nombreMostrado,
              'provincia': provincia,
              'ciudad': ciudad,
              'barrio': barrio,
              'latitud': item['lat']?.toString() ?? '',
              'longitud': item['lon']?.toString() ?? '',
            });
          }
        }

        if (mounted) {
          setState(() => _sugerenciasUbicacion = resultados);
        }
      }
    } catch (e) {
      debugPrint('Error buscando ubicaciones: $e');
    }

    if (mounted) {
      setState(() => _buscandoUbicacion = false);
    }
  }

  void _onUbicacionChanged(String value) {
    _latitud = null;
    _longitud = null;
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () {
      _buscarUbicaciones(value);
    });
  }

  Future<String> _obtenerNombreUbicacion(double lat, double lng) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng&zoom=14&addressdetails=1',
      );
      final response = await http.get(
        url,
        headers: {'User-Agent': 'CafuneApp/1.0 (contacto@cafune.app)'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final address = data['address'];
        if (address != null) {
          final barrio =
              address['suburb'] ??
              address['neighbourhood'] ??
              address['city_district'];
          final ciudad =
              address['city'] ??
              address['town'] ??
              address['village'] ??
              address['state'];
          if (barrio != null && ciudad != null) {
            return '$barrio, $ciudad';
          } else if (ciudad != null) {
            return ciudad;
          }
        }
      }
    } catch (e) {
      debugPrint('Error geocodificación: $e');
    }
    return '$lat, $lng';
  }

  Future<void> _seleccionarFoto() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() => _fotosSeleccionadas.add(image));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al seleccionar imagen: $e')),
        );
      }
    }
  }

  void _siguientePaso() {
    if (_pasoActual == 0) {
      if (_nombreController.text.trim().isEmpty) {
        _mostrarError('Por favor, escribe tu nombre');
        return;
      }
      if (_fechaNacimiento == null) {
        _mostrarError('Por favor, selecciona tu fecha de nacimiento');
        return;
      }
      if (_generoSeleccionado == null) {
        _mostrarError('Por favor, selecciona tu género');
        return;
      }
    }

    if (_pasoActual == 1) {
      if (_orientacionSeleccionada == null) {
        _mostrarError('Por favor, selecciona tu orientación sexual');
        return;
      }
      if (_buscaSeleccionado == null) {
        _mostrarError('Por favor, selecciona a quién buscas');
        return;
      }
    }

    if (_pasoActual == 2) {
      if (_bioController.text.trim().length < 20) {
        _mostrarError('Escribe una biografía de al menos 20 caracteres');
        return;
      }
    }

    if (_pasoActual == 3) {
      if (_interesesSeleccionados.length < 2) {
        _mostrarError('Selecciona al menos 2 intereses');
        return;
      }
    }

    if (_pasoActual == 4) {
      if (_ubicacionController.text.trim().isEmpty) {
        _mostrarError('Por favor, selecciona tu ubicación');
        return;
      }
    }

    if (_pasoActual == 5) {
      if (_intencionSeleccionada == null) {
        _mostrarError('Por favor, selecciona qué estás buscando');
        return;
      }
      if (_estadoCivilSeleccionado == null) {
        _mostrarError('Por favor, selecciona tu estado civil');
        return;
      }
    }

    if (_pasoActual == 6) {
      if (_fotosSeleccionadas.isEmpty) {
        _mostrarError('Sube al menos una foto para tu perfil');
        return;
      }
    }

    if (_pasoActual < _totalPasos - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _finalizarOnboarding();
    }
  }

  Future<void> _finalizarOnboarding() async {
    setState(() => _isLoading = true);

    try {
      String fechaFormateada = '2000-01-01';
      if (_fechaNacimientoCompleta != null) {
        fechaFormateada =
            '${_fechaNacimientoCompleta!.year.toString().padLeft(4, '0')}-'
            '${_fechaNacimientoCompleta!.month.toString().padLeft(2, '0')}-'
            '${_fechaNacimientoCompleta!.day.toString().padLeft(2, '0')}';
      }

      await ApiService.actualizarPerfil({
        'nombre': _nombreController.text.trim(),
        'biografia': _bioController.text.trim(),
        'ubicacion_texto': _ubicacionController.text.trim(),
        'latitud': _latitud,
        'longitud': _longitud,
        'genero': _generoSeleccionado ?? 'Otro',
        'orientacion': _orientacionSeleccionada ?? 'Heterosexual',
        'busca': _buscaSeleccionado ?? 'Todos',
        'intencion': _intencionSeleccionada ?? 'amistad',
        'fecha_nacimiento': fechaFormateada,
        'estado_civil': _estadoCivilSeleccionado,
        'intereses': _interesesSeleccionados,
      });

      for (int i = 0; i < _fotosSeleccionadas.length; i++) {
        final foto = _fotosSeleccionadas[i];
        final bytes = await foto.readAsBytes();
        await ApiService.subirFoto(bytes, foto.name, esPerfil: i == 0);
      }

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        _mostrarError('Error al guardar tu perfil: $e');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.redAccent),
    );
  }

  void _pasoAnterior() {
    if (_pasoActual > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _pageController.dispose();
    _nombreController.dispose();
    _anioNacimientoController.dispose();
    _bioController.dispose();
    _ubicacionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: _pasoActual > 0
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: _textoOscuro,
                  size: 20,
                ),
                onPressed: _isLoading ? null : _pasoAnterior,
              )
            : null,
        title: Text(
          'Paso ${_pasoActual + 1} de $_totalPasos',
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          LinearProgressIndicator(
            value: (_pasoActual + 1) / _totalPasos,
            backgroundColor: Colors.grey.shade200,
            valueColor: const AlwaysStoppedAnimation<Color>(_coral),
            minHeight: 6,
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              onPageChanged: (index) => setState(() => _pasoActual = index),
              children: [
                _pantallaDatosBasicos(),
                _pantallaOrientacion(),
                _pantallaBiografia(),
                _pantallaIntereses(),
                _pantallaUbicacion(),
                _pantallaIntenciones(),
                _pantallaFotos(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _siguientePaso,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _coral,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        _pasoActual == _totalPasos - 1
                            ? 'Finalizar y Entrar'
                            : 'Siguiente',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pantallaDatosBasicos() {
    return _construirPagina(
      titulo: 'Cuéntanos de ti',
      subtitulo: '¿Cómo te llamas y cuándo naciste?',
      contenido: Column(
        children: [
          _inputTexto('Nombre y apellido', _nombreController),
          const SizedBox(height: 16),
          InkWell(
            onTap: () async {
              final DateTime? picked = await showDatePicker(
                context: context,
                initialDate: DateTime(2000),
                firstDate: DateTime(1950),
                lastDate: DateTime.now().subtract(
                  const Duration(days: 365 * 18),
                ),
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.light(primary: _coral),
                    ),
                    child: child!,
                  );
                },
              );
              if (picked != null) {
                setState(() {
                  _fechaNacimientoCompleta = picked;
                  _fechaNacimiento =
                      '${picked.day}/${picked.month}/${picked.year}';
                  _anioNacimientoController.text = _fechaNacimiento!;
                });
              }
            },
            child: IgnorePointer(
              child: _inputTexto(
                'Fecha de nacimiento',
                _anioNacimientoController,
                icono: Icons.calendar_today,
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Género',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            children: ['Hombre', 'Mujer', 'No binario', 'Otro'].map((g) {
              return ChoiceChip(
                label: Text(g),
                selected: _generoSeleccionado == g,
                onSelected: (val) => setState(() => _generoSeleccionado = g),
                selectedColor: _coral.withValues(alpha: 0.2),
                labelStyle: TextStyle(
                  color: _generoSeleccionado == g ? _coral : _textoOscuro,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _pantallaOrientacion() {
    return _construirPagina(
      titulo: 'Tus preferencias',
      subtitulo: 'Así encontraremos a las personas correctas para ti.',
      contenido: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '¿Cuál es tu orientación sexual?',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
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
                    selected: _orientacionSeleccionada == o,
                    onSelected: (val) =>
                        setState(() => _orientacionSeleccionada = o),
                    selectedColor: _coral.withValues(alpha: 0.2),
                    labelStyle: TextStyle(
                      color: _orientacionSeleccionada == o
                          ? _coral
                          : _textoOscuro,
                    ),
                  );
                }).toList(),
          ),
          const SizedBox(height: 32),
          const Text(
            '¿A quién buscas?',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            children: ['Hombres', 'Mujeres', 'Todos'].map((b) {
              return ChoiceChip(
                label: Text(b),
                selected: _buscaSeleccionado == b,
                onSelected: (val) => setState(() => _buscaSeleccionado = b),
                selectedColor: _coral.withValues(alpha: 0.2),
                labelStyle: TextStyle(
                  color: _buscaSeleccionado == b ? _coral : _textoOscuro,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _pantallaBiografia() {
    return _construirPagina(
      titulo: 'Sobre ti',
      subtitulo: 'Escribe algo que atrape a los demás (mínimo 20 caracteres).',
      contenido: _inputTexto(
        'Escribe tu biografía aquí...',
        _bioController,
        maxLines: 5,
      ),
    );
  }

  Widget _pantallaIntereses() {
    return _construirPagina(
      titulo: 'Tus intereses',
      subtitulo: 'Despliega las categorías y elige al menos 2 que te gusten.',
      contenido: Column(
        children: _categoriasIntereses.keys.map((categoria) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade200),
              borderRadius: BorderRadius.circular(16),
            ),
            child: ExpansionTile(
              title: Text(
                categoria,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _textoOscuro,
                ),
              ),
              iconColor: _coral,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _categoriasIntereses[categoria]!.map((interes) {
                      final seleccionado = _interesesSeleccionados.contains(
                        interes,
                      );
                      return FilterChip(
                        label: Text(interes),
                        selected: seleccionado,
                        onSelected: (val) {
                          setState(() {
                            if (val) {
                              _interesesSeleccionados.add(interes);
                            } else {
                              _interesesSeleccionados.remove(interes);
                            }
                          });
                        },
                        selectedColor: _coral.withValues(alpha: 0.2),
                        checkmarkColor: _coral,
                        labelStyle: TextStyle(
                          color: seleccionado ? _coral : _textoOscuro,
                          fontSize: 13,
                        ),
                        backgroundColor: Colors.grey.shade50,
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _pantallaUbicacion() {
    return _construirPagina(
      titulo: 'Ubicación',
      subtitulo: 'Escribe tu ciudad o barrio. Compartir la ubicación precisa es opcional.',
      contenido: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _ubicacionController,
            onChanged: _onUbicacionChanged,
            decoration: InputDecoration(
              hintText: 'Ej: Palermo, Buenos Aires',
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              suffixIcon: _buscandoUbicacion
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _coral,
                        ),
                      ),
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: Colors.grey.shade50,
              contentPadding: const EdgeInsets.all(20),
            ),
          ),

          if (_sugerenciasUbicacion.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8),
              constraints: const BoxConstraints(maxHeight: 250),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _sugerenciasUbicacion.length,
                itemBuilder: (context, index) {
                  final sug = _sugerenciasUbicacion[index];
                  return ListTile(
                    leading: const Icon(
                      Icons.location_on_outlined,
                      color: _coral,
                    ),
                    title: Text(
                      sug['nombre'] ?? '',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    subtitle: sug['provincia']!.isNotEmpty
                        ? Text(
                            sug['provincia']!,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          )
                        : null,
                    onTap: () {
                      setState(() {
                        _ubicacionController.text = sug['nombre'] ?? '';
                        _latitud = double.tryParse(sug['latitud'] ?? '');
                        _longitud = double.tryParse(sug['longitud'] ?? '');
                        _sugerenciasUbicacion = [];
                      });
                      FocusScope.of(context).unfocus();
                    },
                  );
                },
              ),
            ),

          const SizedBox(height: 24),

          InkWell(
            onTap: () async {
              LocationPermission permission =
                  await Geolocator.checkPermission();
              if (permission == LocationPermission.denied) {
                permission = await Geolocator.requestPermission();
              }
              if (permission == LocationPermission.denied ||
                  permission == LocationPermission.deniedForever) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Permiso de ubicación denegado. Puedes escribir tu barrio manualmente.',
                      ),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
                return;
              }

              try {
                final Position position = await Geolocator.getCurrentPosition(
                  desiredAccuracy: LocationAccuracy.high,
                  timeLimit: const Duration(seconds: 10),
                );

                final nombreUbicacion = await _obtenerNombreUbicacion(
                  position.latitude,
                  position.longitude,
                );

                if (mounted) {
                  setState(() {
                    _ubicacionController.text = nombreUbicacion;
                    _latitud = position.latitude;
                    _longitud = position.longitude;
                    _sugerenciasUbicacion = [];
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Ubicación detectada: $nombreUbicacion'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('No se pudo obtener la ubicación: $e'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              }
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: double.infinity,
              height: 120,
              decoration: BoxDecoration(
                color: _coral.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.my_location, size: 40, color: _coral),
                    SizedBox(height: 8),
                    Text(
                      'Usar mi ubicación actual',
                      style: TextStyle(
                        color: _coral,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Sin acceso al GPS, te mostraremos personas priorizando intereses.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _pantallaIntenciones() {
    return _construirPagina(
      titulo: '¿Qué buscas?',
      subtitulo: 'Sé honesto, ayuda a filtrar mejor.',
      contenido: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _botonOpcionSeleccionable(
            titulo: 'Relación seria',
            icono: Icons.favorite,
            subtitulo: 'Quiero algo estable',
            valor: 'seria',
          ),
          const SizedBox(height: 12),
          _botonOpcionSeleccionable(
            titulo: 'Citas casuales',
            icono: Icons.local_cafe,
            subtitulo: 'Salir a conocer gente',
            valor: 'casual',
          ),
          const SizedBox(height: 12),
          _botonOpcionSeleccionable(
            titulo: 'Nuevas amistades',
            icono: Icons.people,
            subtitulo: 'Ampliar mi círculo social',
            valor: 'amistad',
          ),
          const SizedBox(height: 32),
          const Text(
            'Estado civil',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 8,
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
                    selected: _estadoCivilSeleccionado == e,
                    onSelected: (val) =>
                        setState(() => _estadoCivilSeleccionado = e),
                    selectedColor: _coral.withValues(alpha: 0.2),
                    labelStyle: TextStyle(
                      color: _estadoCivilSeleccionado == e
                          ? _coral
                          : _textoOscuro,
                    ),
                  );
                }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _pantallaFotos() {
    return _construirPagina(
      titulo: 'Tus fotos',
      subtitulo: 'Sube al menos una foto para tu perfil.',
      contenido: Column(
        children: [
          GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 6,
            itemBuilder: (context, index) {
              if (index < _fotosSeleccionadas.length) {
                final foto = _fotosSeleccionadas[index];
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: kIsWeb
                          ? Image.network(foto.path, fit: BoxFit.cover)
                          : Image.file(File(foto.path), fit: BoxFit.cover),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _fotosSeleccionadas.removeAt(index));
                        },
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              } else {
                return InkWell(
                  onTap: _seleccionarFoto,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: const Center(
                      child: Icon(Icons.add, color: Colors.grey, size: 32),
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _construirPagina({
    required String titulo,
    required String subtitulo,
    required Widget contenido,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: _textoOscuro,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitulo,
            style: TextStyle(fontSize: 15, color: Colors.grey.shade500),
          ),
          const SizedBox(height: 32),
          contenido,
        ],
      ),
    );
  }

  Widget _inputTexto(
    String hint,
    TextEditingController controller, {
    int maxLines = 1,
    IconData? icono,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        hintText: hint,
        suffixIcon: icono != null ? Icon(icono, color: Colors.grey) : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding: const EdgeInsets.all(20),
      ),
    );
  }

  Widget _botonOpcionSeleccionable({
    required String titulo,
    required IconData icono,
    required String subtitulo,
    required String valor,
  }) {
    final seleccionado = _intencionSeleccionada == valor;

    return InkWell(
      onTap: () {
        setState(() {
          _intencionSeleccionada = valor;
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: seleccionado
              ? _coral.withValues(alpha: 0.1)
              : Colors.transparent,
          border: Border.all(
            color: seleccionado ? _coral : Colors.grey.shade200,
            width: seleccionado ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(
              icono,
              color: seleccionado ? _coral : Colors.grey.shade400,
              size: 32,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: seleccionado ? _coral : _textoOscuro,
                    ),
                  ),
                  Text(
                    subtitulo,
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                  ),
                ],
              ),
            ),
            if (seleccionado) const Icon(Icons.check_circle, color: _coral),
          ],
        ),
      ),
    );
  }
}
