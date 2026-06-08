import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_tts/flutter_tts.dart';
import '../config/app_config.dart';

class DocumentOverlayScreen extends StatefulWidget {
  final File imageFile;
  final String backendHost;

  const DocumentOverlayScreen({
    super.key,
    required this.imageFile,
    required this.backendHost,
  });

  @override
  _DocumentOverlayScreenState createState() => _DocumentOverlayScreenState();
}

class _DocumentOverlayScreenState extends State<DocumentOverlayScreen> {
  bool _isProcessing = false;
  String? _extractedText;
  String? _audioFilePath;
  FlutterTts flutterTts = FlutterTts();
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _initializeTts();
    _processImage();
  }

  void _initializeTts() {
    flutterTts.setLanguage("en-US");
    flutterTts.setSpeechRate(AppConfig.defaultSpeechRate);
    flutterTts.setVolume(AppConfig.defaultVolume);
    flutterTts.setPitch(AppConfig.defaultPitch);
    
    flutterTts.setStartHandler(() {
      setState(() => _isPlaying = true);
    });
    
    flutterTts.setCompletionHandler(() {
      setState(() => _isPlaying = false);
    });
    
    flutterTts.setErrorHandler((msg) {
      setState(() => _isPlaying = false);
      _showErrorDialog('TTS Error: $msg');
    });
  }

  Future<void> _processImage() async {
    setState(() => _isProcessing = true);

    try {
      print('Debug: Backend host received: "${widget.backendHost}"');
      
      // Create multipart request
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('http://${widget.backendHost}/extract/'),
      );

      // Add the image file
      request.files.add(
        await http.MultipartFile.fromPath(
          'image',
          widget.imageFile.path,
        ),
      );

      print('Making request to: ${request.url}');

      // Send the request
      var response = await request.send();
      var responseData = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        var jsonResponse = json.decode(responseData);
        
        setState(() {
          _extractedText = jsonResponse['text'] ?? 'No text extracted';
          _audioFilePath = jsonResponse['audio_file'];
        });

        print('Text extracted: ${_extractedText?.substring(0, 100)}...');
        print('Audio file: $_audioFilePath');
      } else {
        throw Exception('Server returned status code: ${response.statusCode}');
      }
    } catch (e) {
      print('Error processing image: $e');
      _showErrorDialog('Failed to process image: $e');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _playAudio() async {
    if (_audioFilePath != null) {
      try {
        await flutterTts.speak(_extractedText ?? '');
      } catch (e) {
        _showErrorDialog('Failed to play audio: $e');
      }
    } else {
      _showErrorDialog('No audio file available');
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFEFEF),
      appBar: AppBar(
        title: const Text('Document Processing'),
        backgroundColor: Colors.blue.shade600,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              // Image Preview
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.file(
                    widget.imageFile,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Processing Status
              if (_isProcessing)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade600),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Processing document...',
                        style: TextStyle(
                          color: Colors.blue.shade700,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              
              // Extracted Text
              if (_extractedText != null && !_isProcessing)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Extracted Text:',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: SingleChildScrollView(
                            child: Text(
                              _extractedText!,
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey.shade700,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              
              // Action Buttons
              if (_extractedText != null && !_isProcessing)
                Column(
                  children: [
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
                        label: Text(_isPlaying ? 'Playing...' : 'Play Audio'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _isPlaying ? null : _playAudio,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Back to Capture'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.grey.shade800,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    flutterTts.stop();
    super.dispose();
  }
} 