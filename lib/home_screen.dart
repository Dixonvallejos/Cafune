import 'package:flutter/material.dart';
import 'conoce_screen.dart'; // <--- Importamos la nueva pantalla de tarjetas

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
            colors: [
              Color(0xFFFFF5F2),
              Color(0xFFFFFBF7),
            ],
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

class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});
  @override
  Widget build(BuildContext context) => const Center(
        child: Text('👤 Perfil', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      );
}

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});
  @override
  Widget build(BuildContext context) => const Center(
        child: Text('💬 Chat', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      );
}

class AjustesScreen extends StatelessWidget {
  const AjustesScreen({super.key});
  @override
  Widget build(BuildContext context) => const Center(
        child: Text('⚙️ Ajustes', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      );
}