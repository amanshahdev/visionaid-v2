import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'dart:convert';

class DocumentOverlayScreen extends StatefulWidget {
  final File imageFile;
  const DocumentOverlayScreen({Key? key, required this.imageFile}) : super(key: key);

  @override
  State<DocumentOverlayScreen> createState() => _DocumentOverlayScreenState();
}

class _DocumentOverlayScreenState extends State<DocumentOverlayScreen> {
  String? extractedText;
  String? audioUrl;
  bool loading = true;
  AudioPlayer? _audioPlayer;

  @override
  void initState() {
    super.initState();
    _processImage();
  }

  Future<void> _processImage() async {
    setState(() => loading = true);
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('http://10.0.2.2:8000/extract/'),
    );
    request.files.add(await http.MultipartFile.fromPath('file', widget.imageFile.path));
    var response = await request.send();
    if (response.statusCode == 200) {
      var respStr = await response.stream.bytesToString();
      var data = json.decode(respStr);
      setState(() {
        extractedText = data['extracted_text'];
        audioUrl = data['audio_url'];
        loading = false;
      });
    } else {
      setState(() {
        extractedText = 'Error: ${response.statusCode}';
        loading = false;
      });
    }
  }

  Future<void> _playAudio() async {
    if (audioUrl == null) return;
    _audioPlayer ??= AudioPlayer();
    await _audioPlayer!.play(UrlSource('http://10.0.2.2:8000$audioUrl'));
  }

  @override
  void dispose() {
    _audioPlayer?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF23263A),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Image 00X', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      Text('Audio File 00X', style: TextStyle(color: Colors.white70)),
                    ],
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: Colors.white, size: 28),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: loading
                  ? Center(child: CircularProgressIndicator(color: Colors.white))
                  : extractedText == null
                      ? Center(child: Text('No text found', style: TextStyle(color: Colors.white)))
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
                          child: ListView(
                            children: _buildTextBlocks(extractedText!),
                          ),
                        ),
            ),
            if (!loading && audioUrl != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
                child: Column(
                  children: [
                    Slider(
                      value: 0,
                      onChanged: (v) {},
                      min: 0,
                      max: 1,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('00:00', style: TextStyle(color: Colors.white)),
                        Text('00:00', style: TextStyle(color: Colors.white)),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: Icon(Icons.replay_10, color: Colors.white),
                          onPressed: () {},
                        ),
                        IconButton(
                          icon: Icon(Icons.play_arrow, color: Colors.white, size: 36),
                          onPressed: _playAudio,
                        ),
                        IconButton(
                          icon: Icon(Icons.forward_10, color: Colors.white),
                          onPressed: () {},
                        ),
                        IconButton(
                          icon: Icon(Icons.volume_up, color: Colors.white),
                          onPressed: () {},
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildTextBlocks(String text) {
    // Split text into lines and show each as a black rounded rectangle
    final lines = text.split(RegExp(r'(?<=\.)\s+|\n+'));
    return lines
        .where((line) => line.trim().isNotEmpty)
        .map((line) => Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                line,
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ))
        .toList();
  }
} 