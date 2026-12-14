import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/media_item.dart';
import '../providers/camera_provider.dart';
import '../providers/media_provider.dart';
import '../widgets/camera_controls.dart';
import '../widgets/camera_preview_view.dart';
import '../widgets/camera_top_bar.dart';
import '../widgets/permission_request_view.dart';
import '../widgets/zoom_slider.dart';
import 'media_library_screen.dart';

/// Main screen: live preview and capture controls.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Start the camera after the first frame, when the providers are available.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CameraProvider>().initialize();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Releases the camera in background and restores it on return.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final camera = context.read<CameraProvider>();
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
        // Permission dialogs also make the app inactive; only release a ready camera.
        if (camera.status == CameraStatus.ready) camera.pause();
      case AppLifecycleState.resumed:
        camera.resume();
      default:
        break;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 2),
          // Shown above the capture controls instead of covering them.
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 190),
        ),
      );
  }

  /// Takes a photo, or starts/stops a recording, and stores the result.
  Future<void> _onShutterPressed() async {
    final camera = context.read<CameraProvider>();
    final media = context.read<MediaProvider>();
    try {
      if (camera.captureMode == CaptureMode.photo) {
        final file = await camera.takePicture();
        await media.addCapture(file, MediaType.photo);
        _showMessage('Foto guardada');
      } else if (camera.isRecording) {
        final file = await camera.stopRecording();
        await media.addCapture(file, MediaType.video);
        _showMessage('Video guardado');
      } else {
        await camera.startRecording();
      }
    } on CameraException catch (e) {
      _showMessage('Error de cámara: ${e.description ?? e.code}');
    }
  }

  Future<void> _onFlashPressed() async {
    try {
      await context.read<CameraProvider>().cycleFlashMode();
    } on CameraException {
      _showMessage('Esta cámara no tiene flash');
    }
  }

  void _openLibrary() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const MediaLibraryScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final camera = context.watch<CameraProvider>();
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(child: _buildBody(camera)),
    );
  }

  Widget _buildBody(CameraProvider camera) {
    switch (camera.status) {
      case CameraStatus.initial:
      case CameraStatus.requestingPermission:
      case CameraStatus.initializing:
        return const Center(child: CircularProgressIndicator());
      case CameraStatus.permissionDenied:
        return PermissionRequestView(
          icon: Icons.no_photography,
          title: 'Permiso de cámara necesario',
          message:
              'Para ver la vista previa y tomar fotos o videos, '
              'la app necesita acceso a la cámara.',
          actionLabel: 'Conceder permiso',
          onAction: camera.initialize,
          secondaryLabel: 'Ver galería',
          onSecondary: _openLibrary,
        );
      case CameraStatus.permissionPermanentlyDenied:
        return PermissionRequestView(
          icon: Icons.settings,
          title: 'Permiso de cámara bloqueado',
          message:
              'Negaste el acceso a la cámara. Actívalo en los ajustes '
              'del sistema para usar esta función.',
          actionLabel: 'Abrir ajustes',
          onAction: camera.openSettings,
          secondaryLabel: 'Ver galería',
          onSecondary: _openLibrary,
        );
      case CameraStatus.noCameras:
        return PermissionRequestView(
          icon: Icons.videocam_off,
          title: 'Sin cámara',
          message: 'No se encontró ninguna cámara en este dispositivo.',
          secondaryLabel: 'Ver galería',
          onSecondary: _openLibrary,
        );
      case CameraStatus.error:
        return PermissionRequestView(
          icon: Icons.error_outline,
          title: 'No se pudo abrir la cámara',
          message: camera.errorMessage ?? 'Error desconocido.',
          actionLabel: 'Reintentar',
          onAction: camera.initialize,
        );
      case CameraStatus.ready:
        return _buildCamera(camera);
    }
  }

  Widget _buildCamera(CameraProvider camera) {
    final latest = context.select<MediaProvider, MediaItem?>((m) => m.latest);
    return Stack(
      fit: StackFit.expand,
      children: [
        CameraPreviewView(
          controller: camera.controller!,
          onFocus: camera.focusAt,
        ),
        Align(
          alignment: Alignment.topCenter,
          child: CameraTopBar(
            flashMode: camera.flashMode,
            onFlashPressed: _onFlashPressed,
            isRecording: camera.isRecording,
            recordingDuration: camera.recordingDuration,
            showNoAudio:
                camera.captureMode == CaptureMode.video && !camera.audioEnabled,
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (camera.supportsZoom)
                ZoomSlider(
                  value: camera.zoom,
                  min: camera.minZoom,
                  max: camera.maxZoom,
                  onChanged: camera.setZoom,
                ),
              CameraControls(
                captureMode: camera.captureMode,
                isRecording: camera.isRecording,
                isBusy: camera.isTakingPicture,
                latestItem: latest,
                canSwitchCamera: camera.canSwitchCamera,
                onModeChanged: camera.setCaptureMode,
                onShutterPressed: _onShutterPressed,
                onGalleryPressed: _openLibrary,
                onSwitchCamera: camera.switchCamera,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
