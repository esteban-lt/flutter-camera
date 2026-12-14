import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

/// Live camera preview that focuses where the user taps.
class CameraPreviewView extends StatefulWidget {
  const CameraPreviewView({
    super.key,
    required this.controller,
    required this.onFocus,
  });

  final CameraController controller;

  /// Called with the tapped point in 0..1 preview coordinates.
  final ValueChanged<Offset> onFocus;

  @override
  State<CameraPreviewView> createState() => _CameraPreviewViewState();
}

class _CameraPreviewViewState extends State<CameraPreviewView> {
  /// Position of the focus ring in pixels, or `null` when hidden.
  Offset? _focusRing;

  void _handleTap(TapUpDetails details, BoxConstraints constraints) {
    final local = details.localPosition;
    setState(() => _focusRing = local);
    widget.onFocus(
      Offset(local.dx / constraints.maxWidth, local.dy / constraints.maxHeight),
    );
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) setState(() => _focusRing = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CameraPreview(
        widget.controller,
        child: LayoutBuilder(
          builder: (context, constraints) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) => _handleTap(details, constraints),
            child: Stack(
              children: [
                if (_focusRing != null)
                  Positioned(
                    left: _focusRing!.dx - 32,
                    top: _focusRing!.dy - 32,
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
