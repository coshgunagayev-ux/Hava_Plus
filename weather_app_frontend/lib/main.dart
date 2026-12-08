import 'package:flutter/material.dart';

void main() {
  runApp(const HavaPlusApp());
}

class HavaPlusApp extends StatelessWidget {
  const HavaPlusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HavaPlus',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(title: const Text('HavaPlus')),
        body: const Center(
          child: Text(
            'Bakı Hava Proqnozu',
            style: TextStyle(fontSize: 22),
          ),
        ),
      ),
    );
  }
}
