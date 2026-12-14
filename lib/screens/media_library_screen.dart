import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/media_item.dart';
import '../providers/media_provider.dart';
import 'media_viewer_screen.dart';

/// Grid with every captured or imported photo and video.
class MediaLibraryScreen extends StatelessWidget {
  const MediaLibraryScreen({super.key});

  Future<void> _import(BuildContext context, MediaType type) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final item = await context.read<MediaProvider>().importFromGallery(type);
      if (item != null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              type == MediaType.video ? 'Video importado' : 'Foto importada',
            ),
          ),
        );
      }
    } on Exception {
      messenger.showSnackBar(
        const SnackBar(content: Text('No se pudo importar el archivo')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = context.watch<MediaProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Galería'),
        actions: [
          IconButton(
            tooltip: 'Importar foto',
            onPressed: () => _import(context, MediaType.photo),
            icon: const Icon(Icons.add_photo_alternate_outlined),
          ),
          IconButton(
            tooltip: 'Importar video',
            onPressed: () => _import(context, MediaType.video),
            icon: const Icon(Icons.video_library_outlined),
          ),
        ],
      ),
      body: _buildBody(context, media),
    );
  }

  Widget _buildBody(BuildContext context, MediaProvider media) {
    if (media.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (media.items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'Aún no hay fotos ni videos.\n'
            'Toma una foto o importa algo desde la galería del teléfono.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(4),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemCount: media.items.length,
      itemBuilder: (context, index) {
        final item = media.items[index];
        return _MediaTile(
          item: item,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => MediaViewerScreen(path: item.path),
            ),
          ),
        );
      },
    );
  }
}

class _MediaTile extends StatelessWidget {
  const _MediaTile({required this.item, required this.onTap});

  final MediaItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (item.isVideo)
            const ColoredBox(
              color: Colors.black87,
              child: Icon(
                Icons.play_circle_outline,
                color: Colors.white,
                size: 40,
              ),
            )
          else
            Image.file(
              File(item.path),
              fit: BoxFit.cover,
              cacheWidth: 300,
              errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
            ),
          if (item.savedToGallery)
            const Positioned(
              right: 4,
              bottom: 4,
              child: Icon(Icons.check_circle, color: Colors.white, size: 18),
            ),
        ],
      ),
    );
  }
}
