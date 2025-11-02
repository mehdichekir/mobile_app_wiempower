import 'package:flutter/material.dart';
import 'package:mobile_app/screens/main_screen.dart';

void main() {
  runApp(ForestIrrigationApp());
}

class ForestIrrigationApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Forest Irrigation',
      theme: ThemeData(
        primarySwatch: Colors.green,
        scaffoldBackgroundColor: Color(0xFFF0F9F4),
        useMaterial3: true,
      ),
      home: MainScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}













