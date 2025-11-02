import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:mobile_app/widgets/activity_item.dart';
import 'package:mobile_app/widgets/state_card.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

class DashboardScreen extends StatefulWidget {
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with SingleTickerProviderStateMixin {
  MqttServerClient? client;
  
  // Data variables
  String prediction = 'لا تقم بالري';
  String predictionStatus = 'ظروف التربة مثالية';
  String confidence = '٩٤٪';
  String temperature = '37';
  String humidity = '26';
  String soilMoisture = '20';
  String waterLevel = '2.3';
  String nitrogen = '١٫٢';
  String potassium = '٦٨';
  String waterSaved = '١٫٢ ألف لتر';
  bool isOptimal = true;
  
  // MQTT Configuration
  final String broker = '172.26.138.214';
  final int port = 1883;
  String statusText = 'جاري الاتصال...';
  
  final String clientId = 'flutter_dashboard_${DateTime.now().millisecondsSinceEpoch}';
  
  // Define your topics here
  final List<String> topics = [
    'sensors/air/temperature',
    'sensors/air/humidity',
    'sensors/weather/rainfall',
  ];

  // Last update timestamps
  DateTime? lastTemperatureUpdate;
  DateTime? lastHumidityUpdate;
  DateTime? lastMoistureUpdate;
  DateTime? lastWaterLevelUpdate;

  // Animation controller
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    
    // Initialize pulse animation
    _pulseController = AnimationController(
      duration: Duration(milliseconds: 500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    
    connectMqtt();
  }

  Future<void> connectMqtt() async {
    client = MqttServerClient(broker, clientId);
    client!.port = port;
    client!.logging(on: false);
    client!.keepAlivePeriod = 60;
    // client!.onDisconnected = onDisconnected;
    client!.onConnected = onConnected;
    client!.onSubscribed = onSubscribed;

    final connMessage = MqttConnectMessage()
        .withClientIdentifier(clientId)
        .startClean()
        .withWillQos(MqttQos.atLeastOnce);
    client!.connectionMessage = connMessage;

    try {
      setState(() => statusText = 'جاري الاتصال...');
      await client!.connect();
    } catch (e) {
      print('Connection error: $e');
      // setState(() => statusText = 'فشل الاتصال');
      // client!.disconnect();
      return;
    }

    if (client!.connectionStatus!.state == MqttConnectionState.connected) {
      setState(() => statusText = 'متصل');
      print('✅ MQTT Connected successfully');
      
      // Set up listener BEFORE subscribing
      client!.updates!.listen((List<MqttReceivedMessage<MqttMessage>> c) {
        final String receivedTopic = c[0].topic;
        final MqttPublishMessage msg = c[0].payload as MqttPublishMessage;
        final String payload = MqttPublishPayload.bytesToStringAsString(msg.payload.message);
        
        print('📨 Message on: $receivedTopic = $payload');
        
        // Handle the message based on topic
        handleTopicMessage(receivedTopic, payload);
      });
      
      // Subscribe to all topics
      subscribeToAllTopics();
    } else {
      print('❌ Connection failed - status: ${client!.connectionStatus}');
    }
  }

  void subscribeToAllTopics() {
    print('Subscribing to ${topics.length} topics...');
    for (String topic in topics) {
      client!.subscribe(topic, MqttQos.atLeastOnce);
      print('✅ Subscribed to: $topic');
    }
  }

  void handleTopicMessage(String topic, String payload) {
    try {
      // Try to parse as JSON first
      dynamic data;
      try {
        data = jsonDecode(payload);
      } catch (e) {
        // If not JSON, use the raw string value
        data = payload;
      }

      // Trigger pulse animation
      _pulseController.forward().then((_) => _pulseController.reverse());

      setState(() {
        switch (topic) {
          case 'sensors/air/temperature':
            lastTemperatureUpdate = DateTime.now();
            if (data is Map && data['value'] != null) {
              temperature = data['value'].toString();
            } else {
              temperature = data.toString();
            }
            print('🌡️ Temperature: $temperature°م');
            break;

          case 'sensors/air/humidity':
            lastHumidityUpdate = DateTime.now();
            if (data is Map && data['humidity'] != null) {
              humidity = data['humidity'].toString();
            } else {
              humidity = data.toString();
            }
            print('💨 Humidity: $humidity٪');
            break;

          case 'sensors/weather/rainfall':
            lastMoistureUpdate = DateTime.now();
            if (data is Map && data['value'] != null) {
              soilMoisture = data['value'].toString();
            } else {
              soilMoisture = data.toString();
            }
            print('💧 Soil Moisture: $soilMoisture٪');
            break;
          default:
            print('⚠️ Unhandled topic: $topic');
            break;
        }
      });
    } catch (e) {
      print('❌ Error handling message from $topic: $e');
      print('Raw payload: $payload');
    }
  }

  void onConnected() {
    setState(() => statusText = 'متصل');
    print('✅ MQTT Connected');
  }

  // void onDisconnected() {
  //   setState(() => statusText = 'غير متصل');
  //   print('❌ MQTT Disconnected');
  // }

  void onSubscribed(String topic) {
    print('✅ Successfully subscribed to: $topic');
  }

  void reconnect() {
    if (client?.connectionStatus?.state == MqttConnectionState.connected) {
      client?.disconnect();
    }
    connectMqtt();
  }

  // Helper to show if data is fresh
  bool isDataFresh(DateTime? lastUpdate) {
    if (lastUpdate == null) return false;
    return DateTime.now().difference(lastUpdate).inSeconds < 2;
  }

  @override
  void dispose() {
    client?.disconnect();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ري الغابات',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1B5E20),
                        ),
                      ),
                      Text(
                        'إدارة المياه الذكية',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.forest, color: Colors.green[700], size: 28),
                  ),
                ],
              ),
              SizedBox(height: 24),

              // Current Status Card
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF2E7D32), Color(0xFF43A047)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.green.withOpacity(0.3),
                      blurRadius: 15,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.white, size: 24),
                        SizedBox(width: 8),
                        Text(
                          'حالة الري',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    Text(
                      'لا حاجة للري',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'رطوبة التربة مثالية • الفحص التالي بعد 4 ساعات',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 24),

              // Stats Grid
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      icon: Icons.water_drop,
                      label: 'نسبة الأمطار',
                      value: '$soilMoisture٪',
                      color: Colors.blue,
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: StatCard(
                      icon: Icons.thermostat,
                      label: 'درجة الحرارة',
                      value: temperature,
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      icon: Icons.opacity,
                      label: 'الرطوبة',
                      value: '$humidity٪',
                      color: Colors.teal,
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: StatCard(
                      icon: Icons.trending_up,
                      label: 'المياه المحفوظة',
                      value: '1.2 ألف لتر',
                      color: Colors.purple,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24),

              // Recent Activity
              Text(
                'النشاط الأخير',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B5E20),
                ),
              ),
              SizedBox(height: 12),
              ActivityItem(
                icon: Icons.check_circle_outline,
                title: 'اكتمل تحليل التربة',
                time: 'منذ ساعتين',
                color: Colors.green,
              ),
              ActivityItem(
                icon: Icons.schedule,
                title: 'الري التالي مجدول',
                time: 'غداً الساعة 6:00 صباحاً',
                color: Colors.blue,
              ),
              ActivityItem(
                icon: Icons.cloud_done,
                title: 'تم تحديث توقعات الطقس',
                time: 'منذ 5 ساعات',
                color: Colors.orange,
              ),
            ],
          ),
        ),
      ),
    );
  }
}