import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(VisionAIDApp());
}

class VisionAIDApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VisionAID',
      theme: ThemeData.dark(),
      home: HomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
