import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'document_overlay_screen.dart';

const String backendHost = '192.168.0.105:8000'; // Centralized backend host

class SavedFilesScreen extends StatefulWidget {
  @override
  _SavedFilesScreenState createState() => _SavedFilesScreenState();
}

class _SavedFilesScreenState extends State<SavedFilesScreen> {
  List<Map<String, dynamic>> files = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    fetchFiles();
  }

  Future<void> fetchFiles() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final response = await http.get(Uri.parse('http://$backendHost/saved_files/'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          files = List<Map<String, dynamic>>.from(data['files']);
          loading = false;
        });
      } else {
        setState(() {
          error = 'Failed to fetch files (${response.statusCode})';
          loading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'Error: $e';
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF181B23),
      appBar: AppBar(
        title: Text('Saved Files'),
        backgroundColor: Color(0xFF181B23),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator())
          : error != null
              ? Center(child: Text(error!, style: TextStyle(color: Colors.red)))
              : files.isEmpty
                  ? Center(child: Text('No saved files yet.', style: TextStyle(color: Colors.white)))
                  : ListView.separated(
                      itemCount: files.length,
                      separatorBuilder: (_, __) => Divider(color: Colors.white12),
                      itemBuilder: (context, index) {
                        final file = files[index];
                        return ListTile(
                          title: Text(file['base'], style: TextStyle(color: Colors.white)),
                          subtitle: Text(file['text_url'], style: TextStyle(color: Colors.white70, fontSize: 12)),
                          trailing: file['audio_url'] != null
                              ? IconButton(
                                  icon: Icon(Icons.play_arrow, color: Colors.white),
                                  onPressed: () {
                                    // Open DocumentOverlayScreen with audio only
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => DocumentOverlayScreen(
                                          imageFile: null, // Not needed for saved
                                          backendHost: backendHost,
                                          // You may want to add a mode for saved file playback
                                        ),
                                      ),
                                    );
                                  },
                                )
                              : null,
                          onTap: () {
                            // Open DocumentOverlayScreen with text/audio
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => DocumentOverlayScreen(
                                  imageFile: null, // Not needed for saved
                                  backendHost: backendHost,
                                  // You may want to add a mode for saved file playback
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
    );
  }
} 