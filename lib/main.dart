import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'login_screen.dart';

void main() => runApp(const MiApp());

class MiApp extends StatelessWidget {
  
  const MiApp({super.key});
  @override 
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cafune',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF7A7A), 
          primary: const Color(0xFFFF6B6B),
        ),
        textTheme: GoogleFonts.poppinsTextTheme(),
      ),
      home: const LoginScreen(),
    );
  }
}