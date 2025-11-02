import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';

class VoiceCommand extends StatelessWidget {
  final String text;

  VoiceCommand({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.mic, color: Colors.green[700], size: 18),
          SizedBox(width: 12),
          Text(
            text,
            style: TextStyle(
              color: Colors.green[700],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}