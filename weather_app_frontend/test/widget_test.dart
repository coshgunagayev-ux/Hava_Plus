import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HavaPlus',
      home: Scaffold(
        appBar: AppBar(title: const Text('HavaPlus')),
        body: const Center(child: Text('Bakı Hava Proqnozu')),
      ),
    );
  }
}