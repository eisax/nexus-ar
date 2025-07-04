import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/tts_service.dart';
import '../services/speech_service.dart';
import '../services/http_service.dart';

class VoiceNavigationController extends GetxController {
  final TTSService _ttsService = Get.find<TTSService>();
  final SpeechService _speechService = Get.find<SpeechService>();
  final HttpService _httpService = Get.find<HttpService>();
  
  final RxBool _isProcessing = false.obs;
  final RxString _lastRecognizedText = ''.obs;
  final RxString _lastResponseText = ''.obs;
  final RxBool _isListening = false.obs;
  final RxBool _isSpeaking = false.obs;

  bool get isProcessing => _isProcessing.value;
  String get lastRecognizedText => _lastRecognizedText.value;
  String get lastResponseText => _lastResponseText.value;
  bool get isListening => _isListening.value;
  bool get isSpeaking => _isSpeaking.value;

  @override
  void onInit() {
    super.onInit();
    _initializeVoiceNavigation();
  }

  void _initializeVoiceNavigation() {
    // Listen to speech service state changes
    ever(_speechService.myRecognizedText, (String text) {
      if (text.isNotEmpty && text != _lastRecognizedText.value) {
        _lastRecognizedText.value = text;
        _processRecognizedText(text);
      }
    });
  }

  Future<void> startVoiceNavigation() async {
    if (_isProcessing.value) return;
    
    try {
      _isProcessing.value = true;
      
      // Stop any current TTS
      await _ttsService.stop();
      
      // Clear previous text
      _speechService.clearText();
      _lastRecognizedText.value = '';
      _lastResponseText.value = '';
      
      // Start listening
      await _speechService.startListening();
      _isListening.value = true;
      
      // Speak initial prompt
      await _ttsService.speak('I\'m listening. Please tell me what you need help with.');
      
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to start voice navigation: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    } finally {
      _isProcessing.value = false;
    }
  }

  Future<void> stopVoiceNavigation() async {
    try {
      await _speechService.stopListening();
      await _ttsService.stop();
      _isListening.value = false;
      _isProcessing.value = false;
    } catch (e) {
      print('Error stopping voice navigation: $e');
    }
  }

  Future<void> _processRecognizedText(String text) async {
    if (text.isEmpty) return;
    
    try {
      _isProcessing.value = true;
      
      // Stop listening while processing
      await _speechService.stopListening();
      _isListening.value = false;
      
      // Send text to API for processing
      final result = await _httpService.processTextWithMockResponse(text);
      
      if (result['success']) {
        final responseText = result['responseText'] as String;
        _lastResponseText.value = responseText;
        
        // Speak the response
        await _ttsService.speak(responseText);
        
        // Resume listening after a delay (approximate speaking time)
        final estimatedSpeakingTime = responseText.length * 100; // Rough estimate: 100ms per character
        Future.delayed(Duration(milliseconds: estimatedSpeakingTime), () {
          _resumeListening();
        });
        
      } else {
        final errorMessage = result['error'] as String;
        await _ttsService.speak('Sorry, I encountered an error: $errorMessage');
        _resumeListening();
      }
      
    } catch (e) {
      await _ttsService.speak('Sorry, I encountered an error while processing your request.');
      _resumeListening();
    } finally {
      _isProcessing.value = false;
    }
  }

  Future<void> _resumeListening() async {
    try {
      await Future.delayed(const Duration(milliseconds: 500));
      if (!_isProcessing.value) {
        await _speechService.startListening();
        _isListening.value = true;
      }
    } catch (e) {
      print('Error resuming listening: $e');
    }
  }

  Future<void> speakText(String text) async {
    if (text.isNotEmpty) {
      await _ttsService.speak(text);
    }
  }

  Future<void> stopSpeaking() async {
    await _ttsService.stop();
  }

  void clearText() {
    _speechService.clearText();
    _lastRecognizedText.value = '';
    _lastResponseText.value = '';
  }

  // Method to handle filter button press
  Future<void> handleFilterButtonPress() async {
    if (_isListening.value) {
      await stopVoiceNavigation();
    } else {
      await startVoiceNavigation();
    }
  }

  // Method to handle specific voice commands
  String _processVoiceCommand(String text) {
    final lowerText = text.toLowerCase();
    
    if (lowerText.contains('stop') || lowerText.contains('exit') || lowerText.contains('quit')) {
      stopVoiceNavigation();
      return 'Voice navigation stopped.';
    }
    
    if (lowerText.contains('help') || lowerText.contains('what can you do')) {
      return 'I can help you with navigation, finding locations, getting directions, and filtering search results. Just tell me what you need!';
    }
    
    if (lowerText.contains('location') || lowerText.contains('where am i')) {
      return 'I can help you find your current location and nearby points of interest.';
    }
    
    if (lowerText.contains('route') || lowerText.contains('directions') || lowerText.contains('navigate')) {
      return 'I can provide turn-by-turn directions to your destination.';
    }
    
    if (lowerText.contains('filter') || lowerText.contains('search')) {
      return 'I can help you filter and search for specific locations or services.';
    }
    
    // Default response
    return 'I heard you say: "$text". How can I assist you with navigation?';
  }
} 