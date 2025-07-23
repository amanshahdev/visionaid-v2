import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';

const String savedRecordingsFile = 'saved_recordings.json';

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
  String? localTextPath;
  bool loading = true;
  String? audioError;
  FlutterTts flutterTts = FlutterTts();
  AudioPlayer? _audioPlayer;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _isPlaying = false;
  bool _isSeeking = false;
  List<String> _lines = [];
  int _currentLine = 0;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _audioPlayer!.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() {
        _isPlaying = state.playing;
      });
    });
    _audioPlayer!.durationStream.listen((d) {
      if (!mounted) return;
      setState(() {
        _duration = d ?? Duration.zero;
      });
    });
    _audioPlayer!.positionStream.listen((p) {
      if (!mounted) return;
      if (!_isSeeking) {
        setState(() {
          _position = p;
          if (_lines.isNotEmpty && _duration.inMilliseconds > 0) {
            final perLine = _duration.inMilliseconds ~/ _lines.length;
            _currentLine = (_position.inMilliseconds ~/ (perLine > 0 ? perLine : 1)).clamp(0, _lines.length - 1);
          }
        });
      }
    });
    if (widget.textUrl != null && widget.audioUrl != null) {
      _loadLocalSavedFile(widget.textUrl!, widget.audioUrl!);
    } else if (widget.imageFile != null) {
      _processImage();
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
        _lines = data['extracted_text'].split(RegExp(r'\n+|(?<=\.)\s+'));
        loading = false;
      });
      await _generateAndSaveAudioAndText(data['extracted_text']);
    } else {
      if (!mounted) return;
      setState(() {
        extractedText = 'Error: ${response.statusCode}';
        loading = false;
      });
    }
  }

  Future<void> _generateAndSaveAudioAndText(String text) async {
    final dir = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final textFile = File('${dir.path}/output_$timestamp.txt');
    await textFile.writeAsString(text);
    print('Saved text file: ${textFile.path}');
    print('Text file exists: ${await textFile.exists()}');
    print('Text file length: ${await textFile.length()}');

    // Try to generate MP3 if supported
    String audioPath = '${dir.path}/output_$timestamp.mp3';
    bool mp3Success = false;
    try {
      await flutterTts.setLanguage("en-US");
      await flutterTts.setSpeechRate(0.5);
      await flutterTts.synthesizeToFile(text, audioPath);
      final audioFile = File(audioPath);
      print('Saved audio file (mp3): ${audioFile.path}');
      print('Audio file exists: ${await audioFile.exists()}');
      print('Audio file length: ${await audioFile.length()}');
      if (await audioFile.exists() && await audioFile.length() > 0) {
        mp3Success = true;
        setState(() {
          localAudioPath = audioFile.path;
          localTextPath = textFile.path;
        });
        await _audioPlayer!.setFilePath(audioFile.path);
        await _saveToSavedFiles(textFile.path, audioFile.path, timestamp);
      }
    } catch (e) {
      print('MP3 synthesizeToFile failed: $e');
    }
    if (!mp3Success) {
      // Fallback to WAV
      audioPath = '${dir.path}/output_$timestamp.wav';
      try {
        await flutterTts.synthesizeToFile(text, audioPath);
        final audioFile = File(audioPath);
        print('Saved audio file (wav): ${audioFile.path}');
        print('Audio file exists: ${await audioFile.exists()}');
        print('Audio file length: ${await audioFile.length()}');
        setState(() {
          localAudioPath = audioFile.path;
          localTextPath = textFile.path;
        });
        await _audioPlayer!.setFilePath(audioFile.path);
        await _saveToSavedFiles(textFile.path, audioFile.path, timestamp);
      } catch (e) {
        setState(() {
          audioError = 'Failed to save audio/text: $e';
        });
        print('Save error: $e');
      }
    }
  }

  Future<void> _saveToSavedFiles(String textPath, String audioPath, int timestamp) async {
    final dir = await getApplicationDocumentsDirectory();
    final savedListFile = File('${dir.path}/$savedRecordingsFile');
    List<Map<String, String>> savedList = [];
    if (await savedListFile.exists()) {
      final content = await savedListFile.readAsString();
      savedList = List<Map<String, String>>.from(json.decode(content));
    }
    savedList.add({
      'base': 'output_$timestamp',
      'text_path': textPath,
      'audio_path': audioPath,
    });
    await savedListFile.writeAsString(json.encode(savedList));
  }

  Future<void> _loadLocalSavedFile(String textPath, String audioPath) async {
    setState(() => loading = true);
    final textFile = File(textPath);
    final audioFile = File(audioPath);
    if (await textFile.exists() && await audioFile.exists()) {
      final text = await textFile.readAsString();
      setState(() {
        extractedText = text;
        _lines = text.split(RegExp(r'\n+|(?<=\.)\s+'));
        localAudioPath = audioFile.path;
        localTextPath = textFile.path;
        loading = false;
      });
      await _audioPlayer!.setFilePath(audioFile.path);
    } else {
      setState(() {
        extractedText = 'Saved file not found.';
        loading = false;
      });
    }
  }

  Future<void> _playPauseAudio() async {
    if (localAudioPath == null) return;
    try {
      if (_isPlaying) {
        await _audioPlayer!.pause();
      } else {
        await _audioPlayer!.play();
      }
    } catch (e) {
      setState(() {
        audioError = 'Failed to play audio.';
      });
      print('Audio playback error: $e');
    }
  }

  Future<void> _seekTo(Duration position) async {
    setState(() => _isSeeking = true);
    await _audioPlayer!.seek(position);
    setState(() => _isSeeking = false);
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _audioPlayer?.dispose();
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
                            : Scrollbar(
                                thumbVisibility: true,
                                child: ListView.builder(
                                  itemCount: _lines.length,
                                  itemBuilder: (context, idx) => Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                                    child: Text(
                                      _lines[idx],
                                      style: TextStyle(
                                        color: idx == _currentLine ? Colors.amber : Colors.white,
                                        fontWeight: idx == _currentLine ? FontWeight.bold : FontWeight.normal,
                                        fontSize: 18,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              icon: Icon(Icons.replay_10, color: Colors.white),
                              tooltip: 'Rewind 10 seconds',
                              onPressed: () {
                                final newPos = _position - Duration(seconds: 10);
                                _seekTo(newPos > Duration.zero ? newPos : Duration.zero);
                              },
                            ),
                            IconButton(
                              icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 36),
                              tooltip: _isPlaying ? 'Pause' : 'Play',
                              onPressed: _playPauseAudio,
                            ),
                            IconButton(
                              icon: Icon(Icons.forward_10, color: Colors.white),
                              tooltip: 'Forward 10 seconds',
                              onPressed: () {
                                final newPos = _position + Duration(seconds: 10);
                                _seekTo(newPos < _duration ? newPos : _duration);
                              },
                            ),
                          ],
                        ),
                        Slider(
                          value: _position.inSeconds.toDouble().clamp(0, _duration.inSeconds.toDouble()),
                          onChanged: (v) async {
                            await _seekTo(Duration(seconds: v.toInt()));
                          },
                          min: 0,
                          max: _duration.inSeconds.toDouble() > 0 ? _duration.inSeconds.toDouble() : 1,
                          activeColor: Colors.white,
                          inactiveColor: Colors.white24,
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(_formatDuration(_position), style: TextStyle(color: Colors.white)),
                            Text(_formatDuration(_duration), style: TextStyle(color: Colors.white)),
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
} 