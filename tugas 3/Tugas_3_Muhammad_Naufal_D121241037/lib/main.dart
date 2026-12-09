import 'package:flutter/material.dart';
import 'screens/weather_home_screen.dart';

void main() {
  runApp(const CuacaKitaApp());
}

class CuacaKitaApp extends StatelessWidget {
  const CuacaKitaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CuacaKita — Open-Meteo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2563EB)),
      ),
      home: const WeatherHomeScreen(),
    );
  }
}
