import 'package:flutter/material.dart';
import 'package:mobile_app/widgets/soil_parameter.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'dart:convert';

class SoilModelScreen extends StatefulWidget {
  @override
  State<SoilModelScreen> createState() => _SoilModelScreenState();
}

class _SoilModelScreenState extends State<SoilModelScreen> with SingleTickerProviderStateMixin {
  MqttServerClient? client;
  String statusText = 'جاري الاتصال...';
  
  // Data variables
  String prediction = 'لا تقم بالري';
  String predictionStatus = 'ظروف التربة مثالية';
  String confidence = '90٪';
  String temperature = '37°م';
  String humidity = '64٪';
  String waterLevel = '2.8';
  String moisture = '77٪';
  String nitrogen = '1.2 مللي سيمنز/سم';
  bool shouldIrrigate = false;
  String modelPre = '';

  // Last update timestamps for visual feedback
  DateTime? lastTemperatureUpdate;
  DateTime? lastNitrogenUpdate;
  DateTime? lastMoistureUpdate;
  DateTime? lastWaterLevelUpdate;
  DateTime? lastMLUpdate;
  // Animation controller for pulsing effect
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // MQTT Configuration
  final String broker = '172.26.138.214';
  final int port = 1883;
  final String clientId = 'flutter_client_${DateTime.now().millisecondsSinceEpoch}';
  
  // Define your topics here
  final List<String> topics = [
    'sensors/soil/npk/potassium',
    'sensors/soil/temperature',
    'sensors/water/level',
    'sensors/soil/npk/nitrogen', 
    'zones/1/ml_decision'
  ];

  @override
  void initState() {
    super.initState();
    
    // Initialize pulse animation
    _pulseController = AnimationController(
      duration: Duration(milliseconds: 500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    
    connectMqtt();
  }

  Future<void> connectMqtt() async {
    client = MqttServerClient(broker, clientId);
    client!.port = port;
    client!.logging(on: false); // Disable verbose logging for cleaner output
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
      setState(() => statusText = 'فشل الاتصال');
      client!.disconnect();
      return;
    }

    if (client!.connectionStatus!.state == MqttConnectionState.connected) {
      setState(() => statusText = 'متصل');
      print('MQTT Connected successfully');
      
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
      print('Connection failed - status: ${client!.connectionStatus}');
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

      // Trigger pulse animation for visual feedback
      _pulseController.forward().then((_) => _pulseController.reverse());

      setState(() {
        // Handle each topic separately
        switch (topic) {
          case 'sensors/soil/temperature':
            lastTemperatureUpdate = DateTime.now();
            if (data is Map && data['value'] != null) {
              temperature = '${data['value']}°م';
            } else {
              temperature = '$data°م';
            }
            print('🌡️ Temperature: $temperature');
            break;

          case 'sensors/soil/npk/nitrogen':
            lastNitrogenUpdate = DateTime.now();
            if (data is Map && data['value'] != null) {
              nitrogen = '${data['value']}٪';
            } else {
              nitrogen = '$data٪';
            }
            print('🧪 Nitrogen: $nitrogen');
            break;

          case 'sensors/soil/npk/potassium':
            lastMoistureUpdate = DateTime.now();
            if (data is Map && data['value'] != null) {
              moisture = '${data['value']}٪';
            } else {
              moisture = '$data٪';
            }
            print('💧 Potassium: $moisture');
            break;

          case 'sensors/water/level':
            lastWaterLevelUpdate = DateTime.now();
            if (data is Map && data['level_percent'] != null) {
              waterLevel = '${data['level_percent']}٪';
            } else if (data is Map && data['value'] != null) {
              waterLevel = '${data['value']}٪';
            } else {
              waterLevel = '$data٪';
            }
            print('💦 Water Level: $waterLevel');
            break;
            
          case 'zones/1/ml_decision':
            lastMLUpdate = DateTime.now();
            if (data is Map && data['data'] != null) {
              final mlData = data['data'];
              
              // Extract should_irrigate
              shouldIrrigate = mlData['should_irrigate'] ?? false;
              
              // Extract probability and format as percentage
              final probability = mlData['probability'] ?? 0.0;
              confidence = '${(probability * 100).toStringAsFixed(0)}٪';
              
              // Set prediction text based on should_irrigate
              if (shouldIrrigate) {
                prediction = 'يجب عليك الري';
                predictionStatus = mlData['reason'] ?? 'يوصى بالري';
              } else {
                prediction = 'لا تقم بالري';
                predictionStatus = mlData['reason'] ?? 'ظروف التربة مثالية';
              }
              
              print('🤖 ML Decision: ${shouldIrrigate ? "IRRIGATE" : "DON\'T IRRIGATE"}');
              print('📊 Confidence: $confidence');
              print('💡 Reason: $predictionStatus');
            }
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

  // Helper to show if data is fresh (updated in last 2 seconds)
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
    // Dynamic colors based on irrigation decision
    final Color cardColor = shouldIrrigate ? Colors.red[50]! : Colors.green[50]!;
    final Color iconColor = shouldIrrigate ? Colors.red : Colors.green;
    final Color textColor = shouldIrrigate ? Colors.red[900]! : Color(0xFF1B5E20);
    final Color confidenceColor = shouldIrrigate ? Colors.red[700]! : Colors.green[700]!;
    final IconData statusIcon = shouldIrrigate ? Icons.water_drop : Icons.check_circle;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'نموذج تحليل التربة',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B5E20),
                ),
              ),
              SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    'مراقبة حالة التربة في الوقت الفعلي',
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                  SizedBox(width: 8),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusText == 'متصل' ? Colors.green[100] : Colors.red[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Blinking indicator
                        if (statusText == 'متصل')
                          Container(
                            width: 6,
                            height: 6,
                            margin: EdgeInsets.only(left: 4),
                            decoration: BoxDecoration(
                              color: Colors.green[800],
                              shape: BoxShape.circle,
                            ),
                          ),
                        Text(
                          statusText,
                          style: TextStyle(
                            fontSize: 10,
                            color: statusText == 'متصل' ? Colors.green[800] : Colors.red[800],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24),

              // Live Data Indicator
              if (statusText == 'متصل')
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  margin: EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue[200]!),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.stream, size: 16, color: Colors.blue[700]),
                      SizedBox(width: 6),
                      Text(
                        'البيانات المباشرة نشطة',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue[700],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

              // Prediction Result with Animation - Dynamic Colors
              ScaleTransition(
                scale: _pulseAnimation,
                child: Container(
                  padding: EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: shouldIrrigate ? Colors.red[200]! : Colors.green[200]!,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (shouldIrrigate ? Colors.red : Colors.green).withOpacity(0.1),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Icon(statusIcon, color: iconColor, size: 64),
                      SizedBox(height: 16),
                      Text(
                        prediction,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        predictionStatus,
                        style: TextStyle(color: Colors.grey[600]),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 24),
                      Container(
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'مستوى الثقة',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: textColor,
                                fontSize: 22
                              ),
                            ),
                            Text(
                              confidence,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: confidenceColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 24),

              // Soil Parameters with live indicators
              Text(
                'معايير التربة',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B5E20),
                ),
              ),
              SizedBox(height: 12),
              
              // Temperature with live indicator
              Row(
                children: [
                  Expanded(
                    child: SoilParameter(
                      label: 'درجة الحرارة', 
                      value: temperature, 
                      optimal: !shouldIrrigate
                    ),
                  ),
                  if (isDataFresh(lastTemperatureUpdate))
                    Container(
                      margin: EdgeInsets.only(right: 8),
                      padding: EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.green[100],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.circle, size: 8, color: Colors.green[700]),
                    ),
                ],
              ),
              
              // Potassium with live indicator
              Row(
                children: [
                  Expanded(
                    child: SoilParameter(
                      label: 'مستوى البوتاسيوم', 
                      value: moisture, 
                      optimal: !shouldIrrigate
                    ),
                  ),
                  if (isDataFresh(lastMoistureUpdate))
                    Container(
                      margin: EdgeInsets.only(right: 8),
                      padding: EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.green[100],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.circle, size: 8, color: Colors.green[700]),
                    ),
                ],
              ),
              
              // Water Level with live indicator
              Row(
                children: [
                  Expanded(
                    child: SoilParameter(
                      label: 'مستوى الماء', 
                      value: waterLevel, 
                      optimal: !shouldIrrigate
                    ),
                  ),
                  if (isDataFresh(lastWaterLevelUpdate))
                    Container(
                      margin: EdgeInsets.only(right: 8),
                      padding: EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.green[100],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.circle, size: 8, color: Colors.green[700]),
                    ),
                ],
              ),
              
              // Nitrogen with live indicator
              Row(
                children: [
                  Expanded(
                    child: SoilParameter(
                      label: 'درجة النيتروجين', 
                      value: nitrogen, 
                      optimal: !shouldIrrigate
                    ),
                  ),
                  if (isDataFresh(lastNitrogenUpdate))
                    Container(
                      margin: EdgeInsets.only(right: 8),
                      padding: EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.green[100],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.circle, size: 8, color: Colors.green[700]),
                    ),
                ],
              ),
              
              SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: reconnect,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF2E7D32),
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'إعادة الاتصال',
                    style: TextStyle(fontSize: 16, color: Colors.white),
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