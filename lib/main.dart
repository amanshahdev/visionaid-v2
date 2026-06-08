import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const VisionAIDApp());
}

class VisionAIDApp extends StatelessWidget {
  const VisionAIDApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VisionAID',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFEFEFEF),
      ),
      home: const HomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
