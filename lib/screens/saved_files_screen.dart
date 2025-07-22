import 'package:flutter/material.dart';

class SavedFilesScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF181B23),
      appBar: AppBar(
        title: Text('Saved Files'),
        backgroundColor: Color(0xFF181B23),
      ),
      body: Center(
        child: Text(
          'No saved files yet.',
          style: TextStyle(color: Colors.white),
        ),
      ),
    );
  }
} 