import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FinTrixApp());
}

/// Root widget for FinTrix 2.0.
class FinTrixApp extends StatelessWidget {
  const FinTrixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Text('FinTrix 2.0'),
        ),
      ),
    );
  }
}
