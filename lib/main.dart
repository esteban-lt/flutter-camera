import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'providers/camera_provider.dart';
import 'providers/media_provider.dart';
import 'services/gallery_service.dart';
import 'services/media_storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The camera UI is designed for portrait only.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CameraProvider()),
        ChangeNotifierProvider(
          create: (_) => MediaProvider(
            storage: MediaStorageService(),
            gallery: GalleryService(),
          )..load(),
        ),
      ],
      child: const FlutterCameraApp(),
    ),
  );
}
