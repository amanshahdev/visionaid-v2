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
  PlayerState _playerState = PlayerState.stopped;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  @override
  void initState() {
    super.initState();
    _processImage();
    _audioPlayer = AudioPlayer();
    _audioPlayer!.onPlayerStateChanged.listen((state) {
      setState(() {
        _playerState = state;
      });
    });
    _audioPlayer!.onDurationChanged.listen((d) {
      setState(() {
        _duration = d;
      });
    });
    _audioPlayer!.onPositionChanged.listen((p) {
      setState(() {
        _position = p;
      });
    });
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

  Future<void> _playPauseAudio() async {
    if (audioUrl == null) return;
    if (_playerState == PlayerState.playing) {
      await _audioPlayer!.pause();
    } else {
      await _audioPlayer!.play(UrlSource('http://10.0.2.2:8000$audioUrl'));
    }
  }

  @override
  void dispose() {
    _audioPlayer?.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));
    return '$minutes:$seconds';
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
              child: (audioUrl == null || audioUrl!.isEmpty)
                  ? Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Center(
                        child: Text('No audio extracted.', style: TextStyle(color: Colors.white70, fontSize: 16)),
                      ),
                    )
                  : Column(
                      children: [
                        Slider(
                          value: _position.inSeconds.toDouble().clamp(0, _duration.inSeconds.toDouble()),
                          onChanged: (v) async {
                            await _audioPlayer!.seek(Duration(seconds: v.toInt()));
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              icon: Icon(Icons.replay_10, color: Colors.white),
                              onPressed: () async {
                                final newPos = _position - Duration(seconds: 10);
                                await _audioPlayer!.seek(newPos > Duration.zero ? newPos : Duration.zero);
                              },
                            ),
                            IconButton(
                              icon: Icon(_playerState == PlayerState.playing ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 36),
                              onPressed: _playPauseAudio,
                            ),
                            IconButton(
                              icon: Icon(Icons.forward_10, color: Colors.white),
                              onPressed: () async {
                                final newPos = _position + Duration(seconds: 10);
                                await _audioPlayer!.seek(newPos < _duration ? newPos : _duration);
                              },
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
} 