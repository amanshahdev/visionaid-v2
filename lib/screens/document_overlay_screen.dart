import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'dart:convert';
import 'dart:io';

class DocumentOverlayScreen extends StatefulWidget {
  final File imageFile;
  final String backendHost;
  const DocumentOverlayScreen({Key? key, required this.imageFile, required this.backendHost}) : super(key: key);

  @override
  State<DocumentOverlayScreen> createState() => _DocumentOverlayScreenState();
}

class _DocumentOverlayScreenState extends State<DocumentOverlayScreen> {
  String? extractedText;
  String? audioUrl;
  bool loading = true;
  String? audioError;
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
      if (!mounted) return;
      setState(() {
        _playerState = state;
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
      setState(() {
        _position = p;
      });
    });
  }

  Future<void> _processImage() async {
    setState(() => loading = true);
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('http://${widget.backendHost}/extract/'),
    );
    request.files.add(await http.MultipartFile.fromPath('file', widget.imageFile.path));
    var response = await request.send();
    if (response.statusCode == 200) {
      var respStr = await response.stream.bytesToString();
      var data = json.decode(respStr);
      if (!mounted) return;
      setState(() {
        extractedText = data['extracted_text'];
        audioUrl = data['audio_url'];
        loading = false;
      });
    } else {
      if (!mounted) return;
      setState(() {
        extractedText = 'Error: ${response.statusCode}';
        loading = false;
      });
    }
  }

  Future<void> _playPauseAudio() async {
    if (audioUrl == null) return;
    String url = audioUrl!;
    if (url.startsWith('/')) {
      url = 'http://${widget.backendHost}$url';
    } else if (!url.startsWith('http')) {
      url = 'http://${widget.backendHost}/$url';
    }
    print('Audio URL: $url');
    try {
      if (_playerState == PlayerState.playing) {
        await _audioPlayer!.pause();
      } else {
        await _audioPlayer!.play(UrlSource(url));
        setState(() {
          audioError = null;
        });
      }
    } catch (e) {
      setState(() {
        audioError = 'Failed to load audio.';
      });
      print('Audio playback error: $e');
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
              child: (audioUrl == null || audioUrl!.isEmpty)
                  ? Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Slider(
                            value: 0,
                            onChanged: null,
                            min: 0,
                            max: 1,
                            activeColor: Colors.grey,
                            inactiveColor: Colors.grey[400],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('00:00', style: TextStyle(color: Colors.grey)),
                              Text('00:00', style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                icon: Icon(Icons.replay_10, color: Colors.grey),
                                onPressed: null,
                              ),
                              IconButton(
                                icon: Icon(Icons.play_arrow, color: Colors.grey, size: 36),
                                onPressed: null,
                              ),
                              IconButton(
                                icon: Icon(Icons.forward_10, color: Colors.grey),
                                onPressed: null,
                              ),
                              IconButton(
                                icon: Icon(Icons.volume_up, color: Colors.grey),
                                onPressed: null,
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          Text('No audio extracted.', style: TextStyle(color: Colors.grey, fontSize: 16)),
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