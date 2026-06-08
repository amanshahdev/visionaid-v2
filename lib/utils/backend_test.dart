import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class BackendTest {
  static Future<bool> testConnection() async {
    try {
      final response = await http.get(
        Uri.parse('http://${AppConfig.getBackendHost()}/health'),
      ).timeout(const Duration(seconds: 5));
      
      return response.statusCode == 200;
    } catch (e) {
      print('Backend connection test failed: $e');
      return false;
    }
  }

  static Future<String> getBackendStatus() async {
    try {
      final response = await http.get(
        Uri.parse('http://${AppConfig.getBackendHost()}/health'),
      ).timeout(const Duration(seconds: 5));
      
      if (response.statusCode == 200) {
        return 'Connected';
      } else {
        return 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      return 'Connection failed: $e';
    }
  }
} 