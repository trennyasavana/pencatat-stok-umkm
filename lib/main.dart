import 'package:flutter/material.dart';

void main() {
  runApp(const StokUmkmApp());
}

class StokUmkmApp extends StatelessWidget {
  const StokUmkmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pencatat Stok UMKM',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E)),
        useMaterial3: true,
      ),
      home: const Scaffold(
        body: Center(
          child: Text('Pencatat Stok UMKM'),
        ),
      ),
    );
  }
}