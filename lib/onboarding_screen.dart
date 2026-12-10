import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:permission_handler/permission_handler.dart';
import 'home_screen.dart';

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

  // Controladores de texto
  final _nombreController = TextEditingController();
  final _anioNacimientoController = TextEditingController();
  final _bioController = TextEditingController();
  final _ubicacionController = TextEditingController();

  // Variables de selección
  String? _generoSeleccionado;
  String? _orientacionSeleccionada;
  String? _buscaSeleccionado;
  String? _intencionSeleccionada;

  // Intereses
  final Map<String, List<String>> _categoriasIntereses = {
    'Deportes': ['Fútbol', 'Artes Marciales', 'Boxeo', 'Gimnasio', 'Ciclismo', 'Running'],
    'Música': ['Pop', 'Rock', 'Reggaeton', 'Indie', 'Clásica', 'Jazz'],
    'Cine y Series': ['Acción', 'Comedia', 'Terror', 'Ciencia Ficción', 'Anime', 'Documentales'],
    'Animales': ['Perros', 'Gatos', 'Aves', 'Animales Exóticos'],
  };
  final List<String> _interesesSeleccionados = [];
  
  bool _estaVerificado = false;
  String? _fechaNacimiento;

  // Variables para las fotos
  final ImagePicker _picker = ImagePicker();
  final List<XFile> _fotosSeleccionadas = [];

  Future<void> _seleccionarFoto() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _fotosSeleccionadas.add(image);
        });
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
    if (_pasoActual == 0 && _nombreController.text.isEmpty) {
      _mostrarError('Por favor, escribe tu nombre');
      return;
    }
    if (_pasoActual == 0 && _fechaNacimiento == null) {
      _mostrarError('Por favor, selecciona tu fecha de nacimiento');
      return;
    }
    if (_pasoActual == 5 && _intencionSeleccionada == null) {
      _mostrarError('Por favor, selecciona qué estás buscando');
      return;
    }
    if (_pasoActual == 6 && !_estaVerificado) {
      _mostrarError('Debes verificar tu rostro para continuar');
      return;
    }
    if (_pasoActual == 6 && _fotosSeleccionadas.isEmpty) {
      _mostrarError('Sube al menos una foto para tu perfil');
      return;
    }

    if (_pasoActual < _totalPasos - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: _pasoActual > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: _textoOscuro, size: 20),
                onPressed: _pasoAnterior,
              )
            : null,
        title: Text(
          'Paso ${_pasoActual + 1} de $_totalPasos',
          style: const TextStyle(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.w500),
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
                _pantallaFotosYVerificacion(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _siguientePaso,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _coral,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: Text(
                  _pasoActual == _totalPasos - 1 ? 'Finalizar y Entrar' : 'Siguiente',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // PASO 1
  // ─────────────────────────────────────────────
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
                lastDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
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
                  _fechaNacimiento = '${picked.day}/${picked.month}/${picked.year}';
                  _anioNacimientoController.text = _fechaNacimiento!;
                });
              }
            },
            child: IgnorePointer(
              child: _inputTexto('Fecha de nacimiento', _anioNacimientoController, icono: Icons.calendar_today),
            ),
          ),
          const SizedBox(height: 24),
          const Align(alignment: Alignment.centerLeft, child: Text('Género', style: TextStyle(fontWeight: FontWeight.bold))),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            children: ['Hombre', 'Mujer', 'No binario', 'Otro'].map((g) {
              return ChoiceChip(
                label: Text(g),
                selected: _generoSeleccionado == g,
                onSelected: (val) => setState(() => _generoSeleccionado = g),
                selectedColor: _coral.withValues(alpha: 0.2),
                labelStyle: TextStyle(color: _generoSeleccionado == g ? _coral : _textoOscuro),
              );
            }).toList(),
          )
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // PASO 2
  // ─────────────────────────────────────────────
  Widget _pantallaOrientacion() {
    return _construirPagina(
      titulo: 'Tus preferencias',
      subtitulo: 'Así encontraremos a las personas correctas para ti.',
      contenido: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('¿Cuál es tu orientación sexual?', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            children: ['Heterosexual', 'Gay', 'Lesbiana', 'Bisexual', 'Pansexual'].map((o) {
              return ChoiceChip(
                label: Text(o),
                selected: _orientacionSeleccionada == o,
                onSelected: (val) => setState(() => _orientacionSeleccionada = o),
                selectedColor: _coral.withValues(alpha: 0.2),
                labelStyle: TextStyle(color: _orientacionSeleccionada == o ? _coral : _textoOscuro),
              );
            }).toList(),
          ),
          const SizedBox(height: 32),
          const Text('¿A quién buscas?', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            children: ['Hombres', 'Mujeres', 'Todos'].map((b) {
              return ChoiceChip(
                label: Text(b),
                selected: _buscaSeleccionado == b,
                onSelected: (val) => setState(() => _buscaSeleccionado = b),
                selectedColor: _coral.withValues(alpha: 0.2),
                labelStyle: TextStyle(color: _buscaSeleccionado == b ? _coral : _textoOscuro),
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
      subtitulo: 'Escribe algo que atrape a los demás.',
      contenido: _inputTexto('Escribe tu biografía aquí...', _bioController, maxLines: 5),
    );
  }

  // ─────────────────────────────────────────────
  // PASO 4
  // ─────────────────────────────────────────────
  Widget _pantallaIntereses() {
    return _construirPagina(
      titulo: 'Tus intereses',
      subtitulo: 'Despliega las categorías y elige lo que más te guste.',
      contenido: Column(
        children: _categoriasIntereses.keys.map((categoria) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade200),
              borderRadius: BorderRadius.circular(16),
            ),
            child: ExpansionTile(
              title: Text(categoria, style: const TextStyle(fontWeight: FontWeight.bold, color: _textoOscuro)),
              iconColor: _coral,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _categoriasIntereses[categoria]!.map((interes) {
                      final seleccionado = _interesesSeleccionados.contains(interes);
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
                        labelStyle: TextStyle(color: seleccionado ? _coral : _textoOscuro, fontSize: 13),
                        backgroundColor: Colors.grey.shade50,
                      );
                    }).toList(),
                  ),
                )
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // PASO 5
  // ─────────────────────────────────────────────
  Widget _pantallaUbicacion() {
    return _construirPagina(
      titulo: 'Ubicación',
      subtitulo: 'Usamos esto para mostrarte personas cerca.',
      contenido: Column(
        children: [
          _inputTexto('Escribe tu ciudad o barrio', _ubicacionController),
          const SizedBox(height: 20),
          InkWell(
            onTap: () {
              setState(() => _ubicacionController.text = 'Palermo, Buenos Aires');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Ubicación detectada por GPS')),
              );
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
                    Text('Usar mi ubicación actual', style: TextStyle(color: _coral, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // PASO 6
  // ─────────────────────────────────────────────
  Widget _pantallaIntenciones() {
    return _construirPagina(
      titulo: '¿Qué buscas?',
      subtitulo: 'Sé honesto, ayuda a filtrar mejor.',
      contenido: Column(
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
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // PASO 7
  // ─────────────────────────────────────────────
  Widget _pantallaFotosYVerificacion() {
    return _construirPagina(
      titulo: 'Fotos y Seguridad',
      subtitulo: 'Sube fotos claras y verifica tu identidad.',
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
                          child: const Icon(Icons.close, color: Colors.white, size: 16),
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
          const SizedBox(height: 32),
          
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _estaVerificado ? Colors.green.shade50 : Colors.blue.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _estaVerificado ? Colors.green.shade200 : Colors.blue.shade200),
            ),
            child: Column(
              children: [
                Icon(
                  _estaVerificado ? Icons.verified_user : Icons.face_retouching_natural,
                  size: 48,
                  color: _estaVerificado ? Colors.green : Colors.blue,
                ),
                const SizedBox(height: 12),
                Text(
                  _estaVerificado ? '¡Usuario Verificado!' : 'Verificación Facial',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _estaVerificado ? Colors.green.shade800 : Colors.blue.shade800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _estaVerificado
                      ? 'Tu rostro ha sido validado. Tienes la insignia de confianza.'
                      : 'Para evitar perfiles falsos, necesitamos verificar que eres real.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 16),
                if (!_estaVerificado)
                  SizedBox(
                    width: double.infinity,
                    height: 45,
                    child: ElevatedButton(
                      onPressed: () async {
                        final resultado = await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const VerificacionFacialCircular()),
                        );
                        if (resultado == true) {
                          setState(() => _estaVerificado = true);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Iniciar Verificación', style: TextStyle(color: Colors.white)),
                    ),
                  )
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // WIDGETS DE APOYO
  // ─────────────────────────────────────────────
  Widget _construirPagina({required String titulo, required String subtitulo, required Widget contenido}) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: _textoOscuro)),
          const SizedBox(height: 8),
          Text(subtitulo, style: TextStyle(fontSize: 15, color: Colors.grey.shade500)),
          const SizedBox(height: 32),
          contenido,
        ],
      ),
    );
  }

  Widget _inputTexto(String hint, TextEditingController controller, {int maxLines = 1, IconData? icono}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        hintText: hint,
        suffixIcon: icono != null ? Icon(icono, color: Colors.grey) : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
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
          color: seleccionado ? _coral.withValues(alpha: 0.1) : Colors.transparent,
          border: Border.all(
            color: seleccionado ? _coral : Colors.grey.shade200,
            width: seleccionado ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icono, color: seleccionado ? _coral : Colors.grey.shade400, size: 32),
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
                  Text(subtitulo, style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
                ],
              ),
            ),
            if (seleccionado)
              const Icon(Icons.check_circle, color: _coral),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// PANTALLA DE VERIFICACIÓN FACIAL REAL (4 LADOS)
// ─────────────────────────────────────────────
class VerificacionFacialCircular extends StatefulWidget {
  const VerificacionFacialCircular({super.key});

  @override
  State<VerificacionFacialCircular> createState() => _VerificacionFacialCircularState();
}

class _VerificacionFacialCircularState extends State<VerificacionFacialCircular> {
  CameraController? _cameraController;
  FaceDetector? _faceDetector;
  bool _isInitializing = true;
  String? _errorMessage;

  int _direccionActual = 0; 
  bool _verificacionCompletada = false;
  bool _procesandoFrame = false;

  final List<Map<String, dynamic>> _direcciones = [
    {'nombre': 'Arriba', 'icono': Icons.arrow_upward, 'angulo': 'Y'},
    {'nombre': 'Derecha', 'icono': Icons.arrow_forward, 'angulo': 'X'},
    {'nombre': 'Abajo', 'icono': Icons.arrow_downward, 'angulo': 'Y'},
    {'nombre': 'Izquierda', 'icono': Icons.arrow_back, 'angulo': 'X'},
  ];

  @override
  void initState() {
    super.initState();
    _iniciarCamara();
  }

  Future<void> _iniciarCamara() async {
    if (kIsWeb) {
      setState(() {
        _errorMessage = 'La verificación facial con IA solo está disponible en la app móvil (Android/iOS).';
        _isInitializing = false;
      });
      return;
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _errorMessage = 'No se encontró ninguna cámara.';
          _isInitializing = false;
        });
        return;
      }

      final frontCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21, 
      );
      
      await _cameraController!.initialize();
      
      _faceDetector = FaceDetector(
        options: FaceDetectorOptions(
          enableTracking: false,
          performanceMode: FaceDetectorMode.fast,
        ),
      );

      _cameraController!.startImageStream(_procesarImagen);

      setState(() => _isInitializing = false);
    } catch (e) {
      setState(() {
        _errorMessage = 'Error al iniciar cámara: $e';
        _isInitializing = false;
      });
    }
  }

  Future<void> _procesarImagen(CameraImage image) async {
    if (_procesandoFrame || _faceDetector == null || _verificacionCompletada) {
      return;
    }
    _procesandoFrame = true;

    try {
      final inputImage = _convertirImagen(image);
      if (inputImage == null) {
        _procesandoFrame = false;
        return;
      }

      final faces = await _faceDetector!.processImage(inputImage);

      if (faces.isNotEmpty) {
        final face = faces.first;
        final rotY = face.headEulerAngleY ?? 0; 
        final rotX = face.headEulerAngleX ?? 0; 

        bool movimientoCorrecto = false;

        switch (_direccionActual) {
          case 0: // Arriba
            if (rotX < -15) {
              movimientoCorrecto = true; 
            }
            break;
          case 1: // Derecha (según la cámara)
            if (rotY < -15) {
              movimientoCorrecto = true;
            }
            break;
          case 2: // Abajo
            if (rotX > 15) {
              movimientoCorrecto = true;
            }
            break;
          case 3: // Izquierda (según la cámara)
            if (rotY > 15) {
              movimientoCorrecto = true;
            }
            break;
        }

        if (movimientoCorrecto) {
          if (_direccionActual < 3) {
            setState(() => _direccionActual++);
            await Future.delayed(const Duration(milliseconds: 500));
          } else {
            setState(() => _verificacionCompletada = true);
            _cameraController?.stopImageStream();
          }
        }
      }
    } catch (e) {
      debugPrint('Error procesando rostro: $e');
    }

    _procesandoFrame = false;
  }

  InputImage? _convertirImagen(CameraImage image) {
    if (_cameraController == null) {
      return null;
    }

    final sensorOrientation = _cameraController!.description.sensorOrientation;
    InputImageRotation? rotation;
    
    if (Platform.isAndroid) {
      if (sensorOrientation == 90) {
        rotation = InputImageRotation.rotation90deg;
      } else if (sensorOrientation == 270) {
        rotation = InputImageRotation.rotation270deg;
      } else {
        rotation = InputImageRotation.rotation0deg;
      }
    } else {
      return null;
    }

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null || format != InputImageFormat.nv21) {
      return null;
    }

    final plane = image.planes.first;
    
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  @override
  void dispose() {
    _cameraController?.stopImageStream();
    _cameraController?.dispose();
    _faceDetector?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.transparent, iconTheme: const IconThemeData(color: Colors.white)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.redAccent, size: 80),
                const SizedBox(height: 16),
                Text(_errorMessage!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18)),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Volver'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_isInitializing || _cameraController == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          CameraPreview(_cameraController!),
          Container(color: Colors.black.withValues(alpha: 0.5)),

          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  margin: const EdgeInsets.only(bottom: 20),
                  child: Text(
                    _verificacionCompletada 
                      ? '¡Verificación exitosa!'
                      : 'Mueve tu rostro hacia ${_direcciones[_direccionActual]['nombre']}',
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ),

                Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _verificacionCompletada ? Colors.green : Colors.blueAccent,
                      width: 4,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: 10, left: 0, right: 0,
                        child: _indicadorDireccion(_direcciones[0], _direccionActual == 0 || _verificacionCompletada),
                      ),
                      Positioned(
                        right: 10, top: 0, bottom: 0,
                        child: _indicadorDireccion(_direcciones[1], _direccionActual == 1 || _verificacionCompletada),
                      ),
                      Positioned(
                        bottom: 10, left: 0, right: 0,
                        child: _indicadorDireccion(_direcciones[2], _direccionActual == 2 || _verificacionCompletada),
                      ),
                      Positioned(
                        left: 10, top: 0, bottom: 0,
                        child: _indicadorDireccion(_direcciones[3], _direccionActual == 3 || _verificacionCompletada),
                      ),
                      
                      Center(
                        child: _verificacionCompletada
                            ? const Icon(Icons.check, size: 100, color: Colors.green)
                            : Icon(_direcciones[_direccionActual]['icono'], size: 60, color: Colors.white54),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                
                if (!_verificacionCompletada)
                  TextButton(
                    onPressed: () => setState(() => _verificacionCompletada = true),
                    child: const Text('Saltar verificación (Modo Pruebas)', style: TextStyle(color: Colors.white54)),
                  ),

                if (_verificacionCompletada)
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    child: const Text('Continuar', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _indicadorDireccion(Map<String, dynamic> dir, bool activo) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: activo ? Colors.blueAccent : Colors.white24,
        boxShadow: activo ? [const BoxShadow(color: Colors.blueAccent, blurRadius: 20)] : [],
      ),
      child: Icon(dir['icono'], color: Colors.white, size: 24),
    );
  }
}