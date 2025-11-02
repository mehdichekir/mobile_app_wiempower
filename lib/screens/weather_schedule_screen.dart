import 'package:flutter/material.dart';
import 'package:mobile_app/widgets/schedule_card.dart';

class WeatherScheduleScreen extends StatelessWidget {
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
              Text(
                'توقعات الطقس',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B5E20),
                ),
              ),
              SizedBox(height: 8),
              Text(
                'جدولة الري بالذكاء الاصطناعي',
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
              SizedBox(height: 24),

              // Weather Summary
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF0288D1), Color(0xFF03A9F4)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withOpacity(0.3),
                      blurRadius: 15,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(Icons.wb_sunny, color: Colors.white, size: 64),
                    SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'مشمس',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'لا يتوقع هطول أمطار هذا الأسبوع',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 24),

              // Irrigation Schedule
              Text(
                'الجدول الموصى به',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B5E20),
                ),
              ),
              SizedBox(height: 12),
              ScheduleCard(
                day: 'غداً',
                date: '٢ نوفمبر',
                time: '٦:٠٠ صباحاً',
                duration: '٤٥ دقيقة',
                weather: 'مشمس',
                icon: Icons.wb_sunny,
                isRecommended: true,
              ),
              ScheduleCard(
                day: 'الخميس',
                date: '٣ نوفمبر',
                time: '٦:٠٠ صباحاً',
                duration: '٣٠ دقيقة',
                weather: 'غائم جزئياً',
                icon: Icons.wb_cloudy,
                isRecommended: false,
              ),
              ScheduleCard(
                day: 'السبت',
                date: '٥ نوفمبر',
                time: '٦:٣٠ صباحاً',
                duration: '٤٠ دقيقة',
                weather: 'صافٍ',
                icon: Icons.wb_sunny,
                isRecommended: false,
              ),
            ],
          ),
        ),
      ),
    );
  }
}