import 'dart:io';

import 'package:flutter/material.dart';

import '../models/media_item.dart';
import '../providers/camera_provider.dart';

/// Bottom overlay: photo/video selector, gallery thumbnail, shutter button
/// and camera switch.
class CameraControls extends StatelessWidget {
  const CameraControls({
    super.key,
    required this.captureMode,
    required this.isRecording,
    required this.isBusy,
    required this.latestItem,
    required this.canSwitchCamera,
    required this.onModeChanged,
    required this.onShutterPressed,
    required this.onGalleryPressed,
    required this.onSwitchCamera,
  });

  final CaptureMode captureMode;
  final bool isRecording;
  final bool isBusy;
  final MediaItem? latestItem;
  final bool canSwitchCamera;
  final ValueChanged<CaptureMode> onModeChanged;
  final VoidCallback onShutterPressed;
  final VoidCallback onGalleryPressed;
  final VoidCallback onSwitchCamera;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Hidden while recording, keeping its space so the layout does not jump.
          Visibility(
            visible: !isRecording,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: SegmentedButton<CaptureMode>(
              segments: const [
                ButtonSegment(
                  value: CaptureMode.photo,
                  label: Text('Foto'),
                  icon: Icon(Icons.photo_camera),
                ),
                ButtonSegment(
                  value: CaptureMode.video,
                  label: Text('Video'),
                  icon: Icon(Icons.videocam),
                ),
              ],
              selected: {captureMode},
              onSelectionChanged: (selection) => onModeChanged(selection.first),
              style: SegmentedButton.styleFrom(
                backgroundColor: Colors.black45,
                foregroundColor: Colors.white,
                selectedBackgroundColor: Colors.white,
                selectedForegroundColor: Colors.black,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _GalleryThumbnail(item: latestItem, onPressed: onGalleryPressed),
              _ShutterButton(
                captureMode: captureMode,
                isRecording: isRecording,
                isBusy: isBusy,
                onPressed: onShutterPressed,
              ),
              SizedBox(
                width: 56,
                child: canSwitchCamera
                    ? IconButton.filledTonal(
                        tooltip: 'Cambiar cámara',
                        iconSize: 28,
                        onPressed: onSwitchCamera,
                        icon: const Icon(Icons.cameraswitch),
                      )
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ShutterButton extends StatelessWidget {
  const _ShutterButton({
    required this.captureMode,
    required this.isRecording,
    required this.isBusy,
    required this.onPressed,
  });

  final CaptureMode captureMode;
  final bool isRecording;
  final bool isBusy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isVideo = captureMode == CaptureMode.video;
    final String label;
    if (!isVideo) {
      label = 'Tomar foto';
    } else {
      label = isRecording ? 'Detener grabación' : 'Grabar video';
    }

    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: isBusy ? null : onPressed,
        child: Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
          ),
          alignment: Alignment.center,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: isRecording ? 28 : 60,
            height: isRecording ? 28 : 60,
            decoration: BoxDecoration(
              color: isVideo ? Colors.red : Colors.white,
              borderRadius: BorderRadius.circular(isRecording ? 6 : 30),
            ),
            child: isBusy
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(strokeWidth: 3),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

class _GalleryThumbnail extends StatelessWidget {
  const _GalleryThumbnail({required this.item, required this.onPressed});

  final MediaItem? item;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final current = item;
    final Widget content;
    if (current == null) {
      content = const Icon(Icons.photo_library, color: Colors.white);
    } else if (current.isVideo) {
      content = const Icon(Icons.play_circle, color: Colors.white);
    } else {
      content = Image.file(
        File(current.path),
        fit: BoxFit.cover,
        cacheWidth: 150,
        errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
      );
    }

    return Tooltip(
      message: 'Abrir galería',
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 56,
          height: 56,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white24,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: content,
        ),
      ),
    );
  }
}
