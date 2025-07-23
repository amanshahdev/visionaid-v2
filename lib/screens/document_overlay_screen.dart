import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:audioplayers/audioplayers.dart';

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
  AudioPlayer? _audioPlayer;
  PlayerState _playerState = PlayerState.stopped;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _isPlaying = false;
  bool _isSeeking = false;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _audioPlayer!.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() {
        _playerState = state;
        _isPlaying = state == PlayerState.playing;
      });
    });
    _audioPlayer!.onDurationChanged.listen((d) {
      if (!mounted) return;
      setState(() {
        _duration = d;
      });
    });
    _audioPlayer!.onPositionChanged.listen((p) {
      if (!mounted) return;
      if (!_isSeeking) {
        setState(() {
          _position = p;
        });
      }
    });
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
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/output_${DateTime.now().millisecondsSinceEpoch}.wav');
    await flutterTts.setLanguage("en-US");
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.synthesizeToFile(text, file.path);
    setState(() {
      localAudioPath = file.path;
    });
    // Preload audio for duration
    await _audioPlayer!.setSource(DeviceFileSource(file.path));
  }

  Future<void> _saveToSavedFiles(String text) async {
    final dir = await getApplicationDocumentsDirectory();
    final textFile = File('${dir.path}/output_${DateTime.now().millisecondsSinceEpoch}.txt');
    await textFile.writeAsString(text);
  }

  Future<void> _playPauseAudio() async {
    if (localAudioPath == null) return;
    try {
      if (_isPlaying) {
        await _audioPlayer!.pause();
      } else {
        await _audioPlayer!.play(DeviceFileSource(localAudioPath!));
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
                            IconButton(
                              icon: Icon(Icons.volume_up, color: Colors.white),
                              tooltip: 'Volume',
                              onPressed: () {},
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
                        SizedBox(height: 8),
                        Text('Accessible Audio Player', style: TextStyle(color: Colors.white70)),
                        Text('Swipe up/down for more options', style: TextStyle(color: Colors.white38, fontSize: 12)),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
} 