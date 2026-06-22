import 'package:flutter/material.dart';
import 'views/lock_view.dart';

void main() {
  runApp(const GothicLockpickApp());
}

class GothicLockpickApp extends StatelessWidget {
  const GothicLockpickApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gothic Lockpick Solver',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFFC5A059), // Antiqued gold
        scaffoldBackgroundColor: const Color(0xFF0C0B09), // Deep charcoal
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFC5A059),
          brightness: Brightness.dark,
          surface: const Color(0xFF1A1814), // Dark stone/wood
          primary: const Color(0xFFC5A059),
          secondary: const Color(0xFF8B4513), // Leather brown
        ),
        useMaterial3: true,
        textTheme: const TextTheme(
          titleLarge: TextStyle(
            color: Color(0xFFC5A059),
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
          titleMedium: TextStyle(
            color: Color(0xFFC5A059),
            fontWeight: FontWeight.bold,
          ),
          bodyLarge: TextStyle(color: Color(0xFFD1C7B7)), // Parchment white
          bodyMedium: TextStyle(color: Color(0xFFB0A48F)),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF1A1814),
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      home: const LockView(),
    );
  }
}
