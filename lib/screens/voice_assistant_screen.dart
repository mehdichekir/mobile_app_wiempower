import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_app/models/voice_response_service.dart';
import 'package:mobile_app/widgets/voice_command_widget.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:path/path.dart' as path;
import 'package:http/http.dart' as http;


class VoiceAssistantScreen extends StatefulWidget {
  @override
  _VoiceAssistantScreenState createState() => _VoiceAssistantScreenState();
}

class _VoiceAssistantScreenState extends State<VoiceAssistantScreen> {
  bool isListening = false;
  final record = AudioRecorder();
  String? filePath;

  Future<void> _toggleRecording() async {
    String recordingPath;
    
    final appDir = await getApplicationDocumentsDirectory();
    recordingPath = path.join(
      appDir.path,
      'recording_${DateTime.now().millisecondsSinceEpoch}.wav'
    );
  
    if (isListening) {
      final recordedPath = await record.stop();
      setState(() {
        isListening = false;
        filePath = recordedPath;
      });
      
      if (recordedPath != null) {
        debugPrint('Recording saved: $recordedPath');
        await _uploadRecording(recordedPath);
      }
    } else {
      if (await record.hasPermission()) {
        await record.start(
          const RecordConfig(
            encoder: AudioEncoder.wav,
            bitRate: 128000,
            sampleRate: 44100,
          ),
          path: recordingPath,
        );
        
        setState(() {
          isListening = true;
          filePath = null;
        });
        
        debugPrint('Recording started: $recordingPath');
      } else {
        debugPrint('Recording permission denied');
      }
    }
  }

  Future<void> _uploadRecording(String filePath) async {
    try {
      final file = File(filePath);
      
      if (!await file.exists()) {
        debugPrint('File does not exist: $filePath');
        return;
      }
      
      final uri = Uri.parse('http://10.0.2.2:8000/voice'); 
      final request = http.MultipartRequest('POST', uri);
      
      request.headers.addAll({
        'Content-Type': 'multipart/form-data',
      });
      
      request.files.add(
        await http.MultipartFile.fromPath(
          'file', 
          filePath,
          filename: path.basename(filePath),
        ),
      );
      
      debugPrint('Uploading recording...');
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        debugPrint('Upload successful: ${response.body}');
        final jsonResponse = jsonDecode(response.body);
        VoiceResponseService.instance.addResponseFromJson(jsonResponse);
    
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم رفع التسجيل بنجاح!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        debugPrint('Upload failed: ${response.statusCode} - ${response.body}');
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('فشل الرفع: ${response.statusCode}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error uploading recording: $e');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في رفع التسجيل'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'المساعد الصوتي',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B5E20),
                ),
              ),
              SizedBox(height: 8),
              Text(
                'تحكم في الري بصوتك',
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () {
                          try{
                            _toggleRecording();
                          } catch (e) {
                            debugPrint('Error toggling recording: $e');
                          }
                        },
                        child: Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: isListening
                                  ? [Color(0xFFD32F2F), Color(0xFFF44336)]
                                  : [Color(0xFF2E7D32), Color(0xFF43A047)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: (isListening ? Colors.red : Colors.green)
                                    .withOpacity(0.4),
                                blurRadius: 30,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                          child: Icon(
                            isListening ? Icons.mic : Icons.mic_none,
                            color: Colors.white,
                            size: 80,
                          ),
                        ),
                      ),
                      SizedBox(height: 32),
                      Text(
                        isListening ? 'جاري الاستماع...' : 'اضغط للتحدث',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1B5E20),
                        ),
                      ),
                      SizedBox(height: 16),
                      if (isListening)
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'قل أمراً...',
                            style: TextStyle(color: Colors.red[700]),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}