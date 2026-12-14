import 'package:flutter/material.dart';

void main() {
  runApp(
    const MaterialApp(
      home: Scaffold(
        backgroundColor: Color(0xFF0B1220),
        body: Center(
          child: Text(
            'TRACECHAIN TEST OK',
            style: TextStyle(
              color: Colors.cyan,
              fontSize: 26,
            ),
          ),
        ),
      ),
    ),
  );
}
