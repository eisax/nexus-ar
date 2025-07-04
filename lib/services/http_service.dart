import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:get/get.dart';

class HttpService extends GetxService {
  static const String baseUrl = 'https://api.example.com'; // Replace with your actual API endpoint
  
  Future<Map<String, dynamic>> sendTextForProcessing(String text) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/process-text'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'text': text,
          'timestamp': DateTime.now().toIso8601String(),
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
          'processedText': data['processedText'] ?? '',
          'response': data['response'] ?? '',
        };
      } else {
        return {
          'success': false,
          'error': 'HTTP ${response.statusCode}: ${response.reasonPhrase}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error: $e',
      };
    }
  }

  Future<Map<String, dynamic>> getTextResponse(String requestId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/response/$requestId'),
        headers: {
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
          'responseText': data['responseText'] ?? '',
        };
      } else {
        return {
          'success': false,
          'error': 'HTTP ${response.statusCode}: ${response.reasonPhrase}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error: $e',
      };
    }
  }

  // Mock method for testing - replace with actual API call
  Future<Map<String, dynamic>> processTextWithMockResponse(String text) async {
    // Simulate network delay
    await Future.delayed(const Duration(seconds: 1));
    
    // Process voice commands
    String responseText = _processVoiceCommand(text);
    
    return {
      'success': true,
      'data': {
        'processedText': text,
        'responseText': responseText,
        'timestamp': DateTime.now().toIso8601String(),
      },
      'processedText': text,
      'responseText': responseText,
    };
  }

  // Helper method to process voice commands
  String _processVoiceCommand(String text) {
    final lowerText = text.toLowerCase();
    
    if (lowerText.contains('hello') || lowerText.contains('hi')) {
      return 'Hello! How can I help you with navigation today?';
    } else if (lowerText.contains('where') || lowerText.contains('location')) {
      return 'I can help you find your current location and nearby points of interest.';
    } else if (lowerText.contains('route') || lowerText.contains('directions')) {
      return 'I can provide turn-by-turn directions to your destination.';
    } else if (lowerText.contains('filter') || lowerText.contains('search')) {
      return 'I can help you filter and search for specific locations or services.';
    } else if (lowerText.contains('stop') || lowerText.contains('exit') || lowerText.contains('quit')) {
      return 'Voice navigation stopped.';
    } else if (lowerText.contains('help') || lowerText.contains('what can you do')) {
      return 'I can help you with navigation, finding locations, getting directions, and filtering search results. Just tell me what you need!';
    } else {
      return 'I heard you say: "$text". How can I assist you with navigation?';
    }
  }
} 