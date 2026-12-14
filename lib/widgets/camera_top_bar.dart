import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../utils/formatters.dart';

/// Top overlay: flash button, recording timer and audio indicator.
class CameraTopBar extends StatelessWidget {
  const CameraTopBar({
    super.key,
    required this.flashMode,
    required this.onFlashPressed,
    required this.isRecording,
    required this.recordingDuration,
    required this.showNoAudio,
  });

  final FlashMode flashMode;
  final VoidCallback? onFlashPressed;
  final bool isRecording;
  final Duration recordingDuration;

  /// Shows a "no audio" chip when the microphone permission was denied.
  final bool showNoAudio;

  static IconData flashIcon(FlashMode mode) => switch (mode) {
    FlashMode.off => Icons.flash_off,
    FlashMode.auto => Icons.flash_auto,
    FlashMode.always => Icons.flash_on,
    FlashMode.torch => Icons.highlight,
  };

  static String flashLabel(FlashMode mode) => switch (mode) {
    FlashMode.off => 'Flash apagado',
    FlashMode.auto => 'Flash automático',
    FlashMode.always => 'Flash encendido',
    FlashMode.torch => 'Linterna',
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          IconButton(
            tooltip: flashLabel(flashMode),
            onPressed: onFlashPressed,
            color: Colors.white,
            icon: Icon(flashIcon(flashMode)),
          ),
          const Spacer(),
          if (isRecording)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                formatDuration(recordingDuration),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          const Spacer(),
          SizedBox(
            width: 48,
            child: showNoAudio
                ? const Tooltip(
                    message: 'Sin permiso de micrófono: video sin audio',
                    child: Icon(Icons.mic_off, color: Colors.white70),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
