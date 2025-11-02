import 'package:flutter/material.dart';

class SoilParameter extends StatelessWidget {
  final String label;
  final String value;
  final bool optimal;

  SoilParameter({required this.label, required this.value, required this.optimal});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: optimal ? Colors.green.withOpacity(0.3) : Colors.orange.withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                optimal ? Icons.check_circle : Icons.warning,
                color: optimal ? Colors.green : Colors.orange,
                size: 30,
              ),
              SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF1B5E20),
                  fontSize: 22
                ),
              ),
            ],
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: optimal ? Colors.green[700] : Colors.orange[700],
              fontSize: 20
            ),
          ),
        ],
      ),
    );
  }
}