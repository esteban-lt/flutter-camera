import 'dart:io';

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:provider/provider.dart';

import '../models/media_item.dart';
import '../providers/media_provider.dart';
import '../services/gallery_service.dart';
import '../utils/formatters.dart';
import '../widgets/video_player_view.dart';

/// Full-screen view of one photo or video, with save and delete actions.
class MediaViewerScreen extends StatelessWidget {
  const MediaViewerScreen({super.key, required this.path});

  /// Path of the item to show; the current state is read from [MediaProvider].
  final String path;

  Future<void> _save(BuildContext context, MediaItem item) async {
    final messenger = ScaffoldMessenger.of(context);
    String message;
    try {
      await context.read<MediaProvider>().saveToGallery(item);
      message = 'Guardado en la galería del teléfono';
    } on GalleryAccessDeniedException {
      message = 'Sin permiso para guardar en la galería';
    } on GalException catch (e) {
      message = 'No se pudo guardar: ${e.type.message}';
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _delete(BuildContext context, MediaItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar'),
        content: Text(
          item.isVideo
              ? '¿Eliminar este video de la app?'
              : '¿Eliminar esta foto de la app?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final navigator = Navigator.of(context);
    await context.read<MediaProvider>().delete(item);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final item = context.select<MediaProvider, MediaItem?>(
      (media) => media.findByPath(path),
    );
    if (item == null) {
      // The item was deleted while this screen was open.
      return const Scaffold(body: SizedBox.shrink());
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          formatDateTime(item.createdAt),
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          IconButton(
            tooltip: item.savedToGallery ? 'Ya guardado' : 'Guardar en galería',
            onPressed: item.savedToGallery ? null : () => _save(context, item),
            icon: Icon(item.savedToGallery ? Icons.check : Icons.download),
            disabledColor: Colors.white54,
          ),
          IconButton(
            tooltip: 'Eliminar',
            onPressed: () => _delete(context, item),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: item.isVideo
          ? VideoPlayerView(path: item.path)
          : InteractiveViewer(
              maxScale: 5,
              child: Center(child: Image.file(File(item.path))),
            ),
    );
  }
}
