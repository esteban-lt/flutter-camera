import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter_camera/models/media_item.dart';
import 'package:flutter_camera/providers/media_provider.dart';
import 'package:flutter_camera/services/gallery_service.dart';
import 'package:flutter_camera/services/media_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Gallery service that never opens the system UI.
class FakeGalleryService extends GalleryService {
  FakeGalleryService({this.pickedImage});

  final XFile? pickedImage;
  final List<MediaItem> saved = [];

  @override
  Future<XFile?> pickImage() async => pickedImage;

  @override
  Future<XFile?> pickVideo() async => null;

  @override
  Future<void> saveToGallery(MediaItem item) async => saved.add(item);
}

void main() {
  late Directory tempDir;
  late MediaStorageService storage;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('flutter_camera_test');
    storage = MediaStorageService(baseDirectory: () async => tempDir);
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  Future<XFile> createFile(String name) async {
    final file = File('${tempDir.path}${Platform.pathSeparator}$name');
    await file.writeAsBytes([1, 2, 3]);
    return XFile(file.path);
  }

  test('addCapture stores the file and puts it first', () async {
    final provider = MediaProvider(
      storage: storage,
      gallery: FakeGalleryService(),
    );

    await provider.addCapture(await createFile('a.jpg'), MediaType.photo);
    final video = await provider.addCapture(
      await createFile('b.mp4'),
      MediaType.video,
    );

    expect(provider.items, hasLength(2));
    expect(provider.latest?.path, video.path);
    expect(File(video.path).existsSync(), isTrue);
  });

  test('load returns media stored in previous sessions', () async {
    await storage.persist(await createFile('c.jpg'), MediaType.photo);
    final provider = MediaProvider(
      storage: storage,
      gallery: FakeGalleryService(),
    );

    await provider.load();

    expect(provider.items.single.type, MediaType.photo);
  });

  test('importFromGallery returns null when the user cancels', () async {
    final provider = MediaProvider(
      storage: storage,
      gallery: FakeGalleryService(),
    );

    final item = await provider.importFromGallery(MediaType.video);

    expect(item, isNull);
    expect(provider.items, isEmpty);
  });

  test('importFromGallery copies the picked photo', () async {
    final gallery = FakeGalleryService(pickedImage: await createFile('d.png'));
    final provider = MediaProvider(storage: storage, gallery: gallery);

    final item = await provider.importFromGallery(MediaType.photo);

    expect(item, isNotNull);
    expect(item!.path, endsWith('.png'));
  });

  test('saveToGallery marks the item as saved', () async {
    final gallery = FakeGalleryService();
    final provider = MediaProvider(storage: storage, gallery: gallery);
    final item = await provider.addCapture(
      await createFile('e.jpg'),
      MediaType.photo,
    );

    await provider.saveToGallery(item);

    expect(gallery.saved.single.path, item.path);
    expect(provider.findByPath(item.path)!.savedToGallery, isTrue);
  });

  test('delete removes the item and its file', () async {
    final provider = MediaProvider(
      storage: storage,
      gallery: FakeGalleryService(),
    );
    final item = await provider.addCapture(
      await createFile('f.jpg'),
      MediaType.photo,
    );

    await provider.delete(item);

    expect(provider.items, isEmpty);
    expect(File(item.path).existsSync(), isFalse);
  });
}
