import 'dart:io';

import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';

import '../models/media_item.dart';

/// Stores captured and imported media in the app's documents folder.
///
/// Files returned by the camera and the picker live in a temporary cache that
/// the system may clear, so they are copied here to keep them between sessions.
class MediaStorageService {
  MediaStorageService({Future<Directory> Function()? baseDirectory})
    : _baseDirectory = baseDirectory ?? getApplicationDocumentsDirectory;

  static const _folderName = 'media';

  final Future<Directory> Function() _baseDirectory;

  Future<Directory> _mediaDirectory() async {
    final base = await _baseDirectory();
    final directory = Directory(
      '${base.path}${Platform.pathSeparator}$_folderName',
    );
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  /// Copies [file] into the media folder and returns the stored item.
  Future<MediaItem> persist(XFile file, MediaType type) async {
    final directory = await _mediaDirectory();
    final now = DateTime.now();
    var extension = MediaItem.extensionOf(file.path);
    if (extension.isEmpty) {
      extension = type == MediaType.video ? '.mp4' : '.jpg';
    }
    final name = '${type.name}_${now.millisecondsSinceEpoch}$extension';
    final target = '${directory.path}${Platform.pathSeparator}$name';
    await file.saveTo(target);
    return MediaItem(path: target, type: type, createdAt: now);
  }

  /// Lists the stored media, newest first.
  Future<List<MediaItem>> loadAll() async {
    final directory = await _mediaDirectory();
    final items = <MediaItem>[];
    await for (final entity in directory.list()) {
      if (entity is! File) continue;
      final type = MediaItem.typeFromPath(entity.path);
      if (type == null) continue;
      final modified = await entity.lastModified();
      items.add(MediaItem(path: entity.path, type: type, createdAt: modified));
    }
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  /// Deletes the file behind [item] if it still exists.
  Future<void> delete(MediaItem item) async {
    final file = File(item.path);
    if (await file.exists()) {
      await file.delete();
    }
  }
}
