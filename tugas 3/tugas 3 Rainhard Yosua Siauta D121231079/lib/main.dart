import 'package:flutter/material.dart';

import 'screens/pencarian_buku_screen.dart';

void main() {
  runApp(const CariBukuApp());
}

class CariBukuApp extends StatelessWidget {
  const CariBukuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cari Buku',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF135547)),
        useMaterial3: true,
      ),
      home: const PencarianBukuScreen(),
    );
  }
}
