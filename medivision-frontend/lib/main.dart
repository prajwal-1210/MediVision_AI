import 'package:flutter/material.dart';
import 'page/home_page.dart'; // Relative path from lib/
void main() {
  runApp(const MediVisionApp());
}

class MediVisionApp extends StatelessWidget {
  const MediVisionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MediVision AI',
      theme: ThemeData(
        primaryColor: const Color(0xFF0A4D68),
        useMaterial3: true,
      ),
      // --- Point this to your new home page ---
      home: const HomePage(),
    );
  }
}
