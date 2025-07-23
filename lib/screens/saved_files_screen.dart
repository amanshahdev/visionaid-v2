import 'package:flutter/material.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';
import 'document_overlay_screen.dart';

const String savedRecordingsFile = 'saved_recordings.json';

class SavedFilesScreen extends StatefulWidget {
  @override
  _SavedFilesScreenState createState() => _SavedFilesScreenState();
}

class _SavedFilesScreenState extends State<SavedFilesScreen> {
  List<Map<String, String>> files = [];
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
      final dir = await getApplicationDocumentsDirectory();
      final savedListFile = File('${dir.path}/$savedRecordingsFile');
      List<Map<String, String>> result = [];
      if (await savedListFile.exists()) {
        final content = await savedListFile.readAsString();
        result = List<Map<String, String>>.from(json.decode(content));
      }
      setState(() {
        files = result;
        loading = false;
      });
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
                          title: Text(file['base'] ?? '', style: TextStyle(color: Colors.white)),
                          subtitle: Text(file['text_path'] ?? '', style: TextStyle(color: Colors.white70, fontSize: 12)),
                          trailing: file['audio_path'] != null && file['audio_path'] != ''
                              ? IconButton(
                                  icon: Icon(Icons.play_arrow, color: Colors.white),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => DocumentOverlayScreen(
                                          imageFile: null,
                                          backendHost: '',
                                          textUrl: file['text_path'],
                                          audioUrl: file['audio_path'],
                                          key: ValueKey(file['audio_path']),
                                        ),
                                      ),
                                    );
                                  },
                                )
                              : null,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => DocumentOverlayScreen(
                                  imageFile: null,
                                  backendHost: '',
                                  textUrl: file['text_path'],
                                  audioUrl: file['audio_path'],
                                  key: ValueKey(file['text_path']),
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