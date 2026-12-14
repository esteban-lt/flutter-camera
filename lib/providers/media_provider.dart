import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

import '../models/media_item.dart';
import '../services/gallery_service.dart';
import '../services/media_storage_service.dart';

/// Keeps the list of captured and imported media and the actions on it.
class MediaProvider extends ChangeNotifier {
  MediaProvider({required this._storage, required this._gallery});

  final MediaStorageService _storage;
  final GalleryService _gallery;

  List<MediaItem> _items = const [];
  bool _isLoading = false;

  /// Media sorted from newest to oldest.
  List<MediaItem> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  MediaItem? get latest => _items.isEmpty ? null : _items.first;

  /// Returns the current version of the item stored at [path], if any.
  MediaItem? findByPath(String path) {
    for (final item in _items) {
      if (item.path == path) return item;
    }
    return null;
  }

  /// Loads the media stored in previous sessions.
  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _items = await _storage.loadAll();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Stores a file produced by the camera.
  Future<MediaItem> addCapture(XFile file, MediaType type) async {
    final item = await _storage.persist(file, type);
    _items = [item, ..._items];
    notifyListeners();
    return item;
  }

  /// Lets the user pick a photo or video from the gallery and stores a copy.
  /// Returns `null` if the user cancels the picker.
  Future<MediaItem?> importFromGallery(MediaType type) async {
    final file = type == MediaType.video
        ? await _gallery.pickVideo()
        : await _gallery.pickImage();
    if (file == null) return null;
    return addCapture(file, type);
  }

  /// Exports [item] to the device gallery.
  Future<void> saveToGallery(MediaItem item) async {
    await _gallery.saveToGallery(item);
    _items = [
      for (final current in _items)
        current.path == item.path
            ? current.copyWith(savedToGallery: true)
            : current,
    ];
    notifyListeners();
  }

  Future<void> delete(MediaItem item) async {
    await _storage.delete(item);
    _items = _items.where((current) => current.path != item.path).toList();
    notifyListeners();
  }
}
