import 'dart:async';
import 'package:flutter/foundation.dart';

/// Model class to hold voice response data
class VoiceResponse {
  final String responseText;
  final DateTime timestamp;
  final Map<String, dynamic>? additionalData;
  final bool isSuccess;

  VoiceResponse({
    required this.responseText,
    required this.timestamp,
    this.additionalData,
    this.isSuccess = true,
  });

  factory VoiceResponse.fromJson(Map<String, dynamic> json) {
    return VoiceResponse(
      responseText: json['response'] ?? json['message'] ?? '',
      timestamp: DateTime.now(),
      additionalData: json,
      isSuccess: true,
    );
  }

  factory VoiceResponse.error(String errorMessage) {
    return VoiceResponse(
      responseText: errorMessage,
      timestamp: DateTime.now(),
      isSuccess: false,
    );
  }
}

/// Singleton service to manage voice responses across the app
class VoiceResponseService {
  // Private constructor for singleton
  VoiceResponseService._privateConstructor() : maxHistorySize = 50;
  
  static final VoiceResponseService _instance = VoiceResponseService._privateConstructor();
  
  /// Access the singleton instance
  static VoiceResponseService get instance => _instance;
  
  // StreamController to broadcast voice responses
  final _responseController = StreamController<VoiceResponse>.broadcast();
  
  /// Stream that other widgets can listen to
  Stream<VoiceResponse> get responseStream => _responseController.stream;
  
  // Store the latest response
  VoiceResponse? _latestResponse;
  
  /// Get the most recent voice response
  VoiceResponse? get latestResponse => _latestResponse;
  
  // Keep a history of responses (optional)
  final List<VoiceResponse> _responseHistory = [];
  
  /// Get all response history
  List<VoiceResponse> get responseHistory => List.unmodifiable(_responseHistory);
  
  /// Maximum number of responses to keep in history
  final int maxHistorySize;
  
  /// Add a new voice response
  void addResponse(VoiceResponse response) {
    _latestResponse = response;
    
    // Add to history
    _responseHistory.insert(0, response);
    
    // Trim history if needed
    if (_responseHistory.length > maxHistorySize) {
      _responseHistory.removeRange(maxHistorySize, _responseHistory.length);
    }
    
    // Broadcast to listeners
    _responseController.add(response);
    
    debugPrint('Voice response added: ${response.responseText}');
  }
  
  /// Add response from JSON (convenience method)
  void addResponseFromJson(Map<String, dynamic> json) {
    final response = VoiceResponse.fromJson(json);
    addResponse(response);
  }
  
  /// Add error response
  void addError(String errorMessage) {
    final errorResponse = VoiceResponse.error(errorMessage);
    addResponse(errorResponse);
  }
  
  /// Clear all response history
  void clearHistory() {
    _responseHistory.clear();
    debugPrint('Voice response history cleared');
  }
  
  /// Clear the latest response
  void clearLatest() {
    _latestResponse = null;
  }
  
  /// Get responses within a time range
  List<VoiceResponse> getResponsesInRange(DateTime start, DateTime end) {
    return _responseHistory.where((response) {
      return response.timestamp.isAfter(start) && 
             response.timestamp.isBefore(end);
    }).toList();
  }
  
  /// Get only successful responses
  List<VoiceResponse> getSuccessfulResponses() {
    return _responseHistory.where((response) => response.isSuccess).toList();
  }
  
  /// Dispose of resources (call when app closes)
  void dispose() {
    _responseController.close();
  }
}

/// Alternative: Factory pattern if you need multiple instances
class VoiceResponseRepository {
  final _responseController = StreamController<VoiceResponse>.broadcast();
  
  Stream<VoiceResponse> get responseStream => _responseController.stream;
  
  VoiceResponse? _latestResponse;
  VoiceResponse? get latestResponse => _latestResponse;
  
  final List<VoiceResponse> _responseHistory = [];
  List<VoiceResponse> get responseHistory => List.unmodifiable(_responseHistory);
  
  void addResponse(VoiceResponse response) {
    _latestResponse = response;
    _responseHistory.insert(0, response);
    _responseController.add(response);
  }
  
  void addResponseFromJson(Map<String, dynamic> json) {
    addResponse(VoiceResponse.fromJson(json));
  }
  
  void addError(String errorMessage) {
    addResponse(VoiceResponse.error(errorMessage));
  }
  
  void clearHistory() {
    _responseHistory.clear();
  }
  
  void dispose() {
    _responseController.close();
  }
}