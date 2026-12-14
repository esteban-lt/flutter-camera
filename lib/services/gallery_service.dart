import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';

import '../models/media_item.dart';

/// Thrown when the user does not allow the app to write to the gallery.
class GalleryAccessDeniedException implements Exception {
  const GalleryAccessDeniedException();
}

/// Talks to the device gallery: picks media with `image_picker` and saves
/// media with `gal`.
class GalleryService {
  GalleryService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  /// Album created in the device gallery for saved media.
  static const albumName = 'Flutter Camera';

  final ImagePicker _picker;

  /// Opens the system picker to choose a photo. Returns `null` if cancelled.
  Future<XFile?> pickImage() => _picker.pickImage(source: ImageSource.gallery);

  /// Opens the system picker to choose a video. Returns `null` if cancelled.
  Future<XFile?> pickVideo() => _picker.pickVideo(source: ImageSource.gallery);

  /// Saves [item] to the device gallery, asking for access when needed.
  Future<void> saveToGallery(MediaItem item) async {
    final hasAccess = await Gal.hasPermission(toAlbum: true);
    if (!hasAccess && !await Gal.requestPermission(toAlbum: true)) {
      throw const GalleryAccessDeniedException();
    }
    if (item.isVideo) {
      await Gal.putVideo(item.path, album: albumName);
    } else {
      await Gal.putImage(item.path, album: albumName);
    }
  }
}
