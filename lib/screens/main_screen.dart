import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_app/models/voice_response_service.dart';
import 'package:mobile_app/screens/dashboard_screen.dart';
import 'package:mobile_app/screens/soild_model_screen.dart';
import 'package:mobile_app/screens/voice_assistant_screen.dart';
import 'package:mobile_app/screens/weather_schedule_screen.dart';

class MainScreen extends StatefulWidget {
  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  StreamSubscription<VoiceResponse>? _voiceSubscription;

  final List<Widget> _screens = [
    DashboardScreen(),
    SoilModelScreen(),
    WeatherScheduleScreen(),
    VoiceAssistantScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _setupVoiceListener();
  }

  void _setupVoiceListener() {
    // Listen to voice response stream
    _voiceSubscription = VoiceResponseService.instance.responseStream.listen(
      (voiceResponse) {
        // Check if response contains a route
        if (voiceResponse.additionalData != null && 
            voiceResponse.additionalData!.containsKey('route')) {
          final route = voiceResponse.additionalData!['route'] as String?;
          
          if (route != null) {
            final pageIndex = _getCurrentIndex(route);
            
            // Only navigate if we got a valid index
            if (pageIndex != null && mounted) {
              setState(() {
                _selectedIndex = pageIndex;
              });
              
              debugPrint('Voice navigation: Switched to screen $pageIndex for route $route');
            }
          }
        }
      },
      onError: (error) {
        debugPrint('Error in voice stream: $error');
      },
    );
  }

  int? _getCurrentIndex(String currentRoute) {
    switch (currentRoute) {
      case '/dashboard':
        return 0;
      case '/soil':
        return 1;
      case '/weather':
        return 2;
      case '/voice':
        return 3;
      default:
        debugPrint('Unknown route: $currentRoute');
        return null;
    }
  }

  @override
  void dispose() {
    // Cancel the stream subscription to prevent memory leaks
    _voiceSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        backgroundColor: Colors.white,
        elevation: 3,
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.water_drop_outlined),
            selectedIcon: Icon(Icons.water_drop),
            label: 'Soil',
          ),
          NavigationDestination(
            icon: Icon(Icons.cloud_outlined),
            selectedIcon: Icon(Icons.cloud),
            label: 'Weather',
          ),
          NavigationDestination(
            icon: Icon(Icons.mic_outlined),
            selectedIcon: Icon(Icons.mic),
            label: 'Voice',
          ),
        ],
      ),
    );
  }
}