import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'onboarding_screen.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _nameFocus = FocusNode();

  bool _isLoading = false;
  bool _esLogin = true;

  static const Color _coralSuave = Color(0xFFFF8A8A);
  static const Color _rosaMuyPalido = Color(0xFFFFF0F2);
  static const Color _textoOscuro = Color(0xFF333333);

  Future<void> _procesarFormulario() async {
    if (_emailController.text.isEmpty ||
        _passwordController.text.isEmpty ||
        (!_esLogin && _nameController.text.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, llena todos los campos')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_esLogin) {
        await ApiService.login(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const HomeScreen()),
          );
        }
      } else {
        await ApiService.registro(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          nombre: _nameController.text.trim(),
          fechaNacimiento: '2000-01-01',
          genero: 'Otro',
          orientacion: 'Heterosexual',
          busca: 'Todos',
        );
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const OnboardingScreen()),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        final msg = e.toString().replaceAll('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _mostrarRecuperarCuenta() {
    final emailCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Recuperar cuenta'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Ingresá tu correo y te enviaremos un enlace para restablecer tu contraseña.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Correo electrónico',
                prefixIcon: Icon(Icons.email_outlined),
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Se envió un enlace a ${emailCtrl.text.isEmpty ? 'tu correo' : emailCtrl.text}'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: _coralSuave),
            child: const Text('Enviar enlace', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_rosaMuyPalido, Colors.white],
                  stops: [0.0, 0.6],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(painter: _CorazonesFondoPainter()),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                child: Column(
                  children: [
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _coralSuave.withValues(alpha: 0.2),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(Icons.favorite_rounded, size: 50, color: _coralSuave),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Cafune',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: _textoOscuro,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Conecta con quien comparte tus intereses',
                      style: TextStyle(fontSize: 15, color: Colors.grey),
                    ),
                    const SizedBox(height: 40),
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 30,
                            offset: const Offset(0, 10),
                          ),
                        ],
                        border: Border.all(color: Colors.grey.shade100),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              _botonTab('Iniciar Sesión', true),
                              _botonTab('Crear Cuenta', false),
                            ],
                          ),
                          const SizedBox(height: 30),
                          if (!_esLogin) ...[
                            TextField(
                              controller: _nameController,
                              focusNode: _nameFocus,
                              textInputAction: TextInputAction.next,
                              onSubmitted: (_) => _emailFocus.requestFocus(),
                              decoration: _decoracionInput('Nombre completo', Icons.person_outline),
                            ),
                            const SizedBox(height: 16),
                          ],
                          TextField(
                            controller: _emailController,
                            focusNode: _emailFocus,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            onSubmitted: (_) => _passwordFocus.requestFocus(),
                            decoration: _decoracionInput('Correo electrónico', Icons.email_outlined),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _passwordController,
                            focusNode: _passwordFocus,
                            obscureText: true,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _procesarFormulario(),
                            decoration: _decoracionInput('Contraseña', Icons.lock_outline),
                          ),
                          const SizedBox(height: 10),
                          if (_esLogin)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _mostrarRecuperarCuenta,
                                child: const Text(
                                  '¿Olvidaste tu contraseña?',
                                  style: TextStyle(color: _coralSuave, fontSize: 13),
                                ),
                              ),
                            ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _procesarFormulario,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _coralSuave,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                elevation: 0,
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                    )
                                  : Text(
                                      _esLogin ? 'Entrar' : 'Crear Cuenta',
                                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Expanded(child: Divider(color: Colors.grey.shade200)),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16),
                                child: Text('O', style: TextStyle(color: Colors.grey, fontSize: 13)),
                              ),
                              Expanded(child: Divider(color: Colors.grey.shade200)),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _botonSocial(
                            'Continuar con Google',
                            Icons.g_mobiledata_rounded,
                            Colors.red.shade50,
                            Colors.red.shade700,
                          ),
                          const SizedBox(height: 12),
                          _botonSocial(
                            'Continuar con Apple',
                            Icons.apple_rounded,
                            Colors.black87,
                            Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoracionInput(String label, IconData icono) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
      prefixIcon: Icon(icono, color: Colors.grey.shade400, size: 22),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _coralSuave, width: 2),
      ),
      filled: true,
      fillColor: Colors.grey.shade50,
    );
  }

  Widget _botonTab(String texto, bool esLoginTab) {
    final seleccionado = _esLogin == esLoginTab;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _esLogin = esLoginTab),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: seleccionado ? _coralSuave : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Text(
            texto,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: seleccionado ? FontWeight.bold : FontWeight.w500,
              color: seleccionado ? _coralSuave : Colors.grey.shade400,
            ),
          ),
        ),
      ),
    );
  }

  Widget _botonSocial(String texto, IconData icono, Color colorFondo, Color colorTexto) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Próximamente: Login con $texto')),
          );
        },
        icon: Icon(icono, color: colorTexto, size: 28),
        label: Text(
          texto,
          style: TextStyle(color: colorTexto, fontWeight: FontWeight.w600, fontSize: 15),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: colorFondo,
          side: BorderSide.none,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}

class _CorazonesFondoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paintCorazon = Paint()
      ..color = const Color(0xFFFF8A8A).withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    final double espaciado = 80.0;

    for (double y = 0; y < size.height; y += espaciado) {
      for (double x = 0; x < size.width; x += espaciado) {
        final double offsetX = (y ~/ espaciado) % 2 == 0 ? 0 : espaciado / 2;
        final centro = Offset(x + offsetX, y);

        final camino = Path();
        final double tamano = 16;

        camino.moveTo(centro.dx, centro.dy + tamano);
        camino.cubicTo(
          centro.dx - tamano * 2, centro.dy - tamano,
          centro.dx - tamano, centro.dy - tamano * 2,
          centro.dx, centro.dy - tamano * 0.5,
        );
        camino.cubicTo(
          centro.dx + tamano, centro.dy - tamano * 2,
          centro.dx + tamano * 2, centro.dy - tamano,
          centro.dx, centro.dy + tamano,
        );
        canvas.drawPath(camino, paintCorazon);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}