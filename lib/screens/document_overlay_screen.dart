import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_tts/flutter_tts.dart';

class DocumentOverlayScreen extends StatefulWidget {
  final File? imageFile;
  final String backendHost;
  final String? textUrl;
  final String? audioUrl;
  const DocumentOverlayScreen({Key? key, this.imageFile, required this.backendHost, this.textUrl, this.audioUrl}) : super(key: key);

  @override
  State<DocumentOverlayScreen> createState() => _DocumentOverlayScreenState();
}

class _DocumentOverlayScreenState extends State<DocumentOverlayScreen> {
  String? extractedText;
  String? localAudioPath;
  bool loading = true;
  String? audioError;
  FlutterTts flutterTts = FlutterTts();

  @override
  void initState() {
    super.initState();
    if (widget.textUrl != null) {
      _fetchSavedText();
    } else if (widget.imageFile != null) {
      _processImage();
    }
  }

  Future<void> _fetchSavedText() async {
    setState(() => loading = true);
    try {
      final textResp = await http.get(Uri.parse('http://${widget.backendHost}${widget.textUrl}'));
      if (textResp.statusCode == 200) {
        setState(() {
          extractedText = textResp.body;
          loading = false;
        });
        await _generateAndSaveAudio(textResp.body);
      } else {
        setState(() {
          extractedText = 'Error loading text file (${textResp.statusCode})';
          loading = false;
        });
      }
    } catch (e) {
      setState(() {
        extractedText = 'Error loading text file: $e';
        loading = false;
      });
    }
  }

  Future<void> _processImage() async {
    setState(() => loading = true);
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('http://${widget.backendHost}/extract/'),
    );
    request.files.add(await http.MultipartFile.fromPath('file', widget.imageFile!.path));
    var response = await request.send();
    if (response.statusCode == 200) {
      var respStr = await response.stream.bytesToString();
      var data = json.decode(respStr);
      if (!mounted) return;
      setState(() {
        extractedText = data['extracted_text'];
        loading = false;
      });
      await _generateAndSaveAudio(data['extracted_text']);
      await _saveToSavedFiles(data['extracted_text']);
    } else {
      if (!mounted) return;
      setState(() {
        extractedText = 'Error: ${response.statusCode}';
        loading = false;
      });
    }
  }

  Future<void> _generateAndSaveAudio(String text) async {
    // Use flutter_tts to synthesize and save audio
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/output_${DateTime.now().millisecondsSinceEpoch}.wav');
    await flutterTts.setLanguage("en-US");
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.synthesizeToFile(text, file.path);
    setState(() {
      localAudioPath = file.path;
    });
  }

  Future<void> _saveToSavedFiles(String text) async {
    final dir = await getApplicationDocumentsDirectory();
    final textFile = File('${dir.path}/output_${DateTime.now().millisecondsSinceEpoch}.txt');
    await textFile.writeAsString(text);
    // Optionally, save a reference to the audio file as well
  }

  Future<void> _playPauseAudio() async {
    if (localAudioPath == null) return;
    try {
      await flutterTts.stop();
      await flutterTts.speak(extractedText ?? '');
    } catch (e) {
      setState(() {
        audioError = 'Failed to play audio.';
      });
      print('Audio playback error: $e');
    }
  }

  @override
  void dispose() {
    flutterTts.stop();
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
                  ? Center(child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: Colors.white),
                        SizedBox(height: 16),
                        Text('Processing, please wait...', style: TextStyle(color: Colors.white70)),
                      ],
                    ))
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        padding: const EdgeInsets.all(24),
                        child: (extractedText == null || extractedText!.trim().isEmpty)
                            ? Text('No text could be extracted from this image.', style: TextStyle(color: Colors.white70, fontSize: 18))
                            : Text(extractedText!, style: TextStyle(color: Colors.white, fontSize: 18)),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
              child: localAudioPath == null
                  ? Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 8),
                          Text('Generating audio...', style: TextStyle(color: Colors.grey, fontSize: 16)),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        if (audioError != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Text(audioError!, style: TextStyle(color: Colors.redAccent)),
                          ),
                        IconButton(
                          icon: Icon(Icons.play_arrow, color: Colors.white, size: 36),
                          onPressed: _playPauseAudio,
                        ),
                        SizedBox(height: 8),
                        Text('Play Audio', style: TextStyle(color: Colors.white)),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
} 