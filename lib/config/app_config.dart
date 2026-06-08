class AppConfig {
  // Backend configuration
  static const String defaultBackendHost = '192.168.1.69:8000';
  static const String backendProtocol = 'http';
  static const String extractEndpoint = '/extract/';
  
  // Timeout settings
  static const int networkTimeoutSeconds = 30;
  static const int audioGenerationTimeoutSeconds = 60;
  
  // File settings
  static const int minAudioFileSizeBytes = 1000; // 1KB minimum
  static const String savedRecordingsFileName = 'saved_recordings.json';
  
  // TTS settings
  static const double defaultSpeechRate = 0.5;
  static const double defaultVolume = 1.0;
  static const double defaultPitch = 1.0;
  
  // Language detection patterns
  static const Map<String, List<String>> languagePatterns = {
    'ne-NP': ['नेपाली', 'म', 'तपाईं', 'हो', 'छैन', 'गर्नुहुन्छ', 'भएको', 'रहेको', 'क', 'को', 'मा', 'ले', 'बाट'],
    'en-US': ['the', 'and', 'or', 'is', 'are', 'was', 'were', 'will', 'have', 'has', 'this', 'that', 'with', 'from'],
  };
  
  // Get backend URL
  static String getBackendUrl() {
    const String? envHost = String.fromEnvironment('BACKEND_HOST');
    final host = envHost ?? defaultBackendHost;
    return '$backendProtocol://$host$extractEndpoint';
  }
  
  // Get backend host
  static String getBackendHost() {
    const String? envHost = String.fromEnvironment('BACKEND_HOST');
    return envHost ?? defaultBackendHost;
  }
} 