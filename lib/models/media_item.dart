/// Kind of media handled by the app.
enum MediaType { photo, video }

/// A photo or video stored in the app's private folder.
class MediaItem {
  const MediaItem({
    required this.path,
    required this.type,
    required this.createdAt,
    this.savedToGallery = false,
  });

  /// File extensions treated as videos.
  static const videoExtensions = {'.mp4', '.mov', '.m4v', '.3gp', '.webm'};

  /// File extensions treated as photos.
  static const photoExtensions = {'.jpg', '.jpeg', '.png', '.heic', '.webp'};

  /// Absolute path of the file on the device.
  final String path;

  final MediaType type;

  final DateTime createdAt;

  /// Whether the user already exported this item to the device gallery.
  final bool savedToGallery;

  bool get isVideo => type == MediaType.video;

  /// Lowercase extension of [path], including the dot (e.g. `.jpg`).
  static String extensionOf(String path) {
    final dot = path.lastIndexOf('.');
    final separator = path.lastIndexOf(RegExp(r'[/\\]'));
    if (dot == -1 || dot < separator) return '';
    return path.substring(dot).toLowerCase();
  }

  /// Infers the media type from the file extension, or `null` if unsupported.
  static MediaType? typeFromPath(String path) {
    final extension = extensionOf(path);
    if (videoExtensions.contains(extension)) return MediaType.video;
    if (photoExtensions.contains(extension)) return MediaType.photo;
    return null;
  }

  MediaItem copyWith({bool? savedToGallery}) {
    return MediaItem(
      path: path,
      type: type,
      createdAt: createdAt,
      savedToGallery: savedToGallery ?? this.savedToGallery,
    );
  }
}
