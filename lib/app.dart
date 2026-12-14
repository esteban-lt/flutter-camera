import 'package:flutter/material.dart';

import 'screens/camera_screen.dart';

class FlutterCameraApp extends StatelessWidget {
  const FlutterCameraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Camera',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
        useMaterial3: true,
        // Floating snack bars do not cover the camera controls.
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
        ),
      ),
      home: const CameraScreen(),
    );
  }
}
