import 'package:flutter_camera/models/media_item.dart';
import 'package:flutter_camera/services/permission_service.dart';
import 'package:flutter_camera/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  group('formatDuration', () {
    test('formats minutes and seconds', () {
      expect(formatDuration(const Duration(seconds: 5)), '00:05');
      expect(formatDuration(const Duration(minutes: 2, seconds: 30)), '02:30');
    });

    test('adds hours when needed', () {
      expect(formatDuration(const Duration(hours: 1, seconds: 1)), '1:00:01');
    });
  });

  test('formatDateTime pads every field', () {
    expect(formatDateTime(DateTime(2026, 3, 4, 5, 6)), '04/03/2026 05:06');
  });

  group('MediaItem.typeFromPath', () {
    test('detects photos and videos by extension', () {
      expect(MediaItem.typeFromPath('/a/b/photo.JPG'), MediaType.photo);
      expect(MediaItem.typeFromPath('/a/b/clip.mp4'), MediaType.video);
    });

    test('returns null for unsupported or missing extensions', () {
      expect(MediaItem.typeFromPath('/a/b/notes.txt'), isNull);
      expect(MediaItem.typeFromPath('/a/b.dir/file'), isNull);
    });
  });

  group('PermissionService.mapStatus', () {
    test('maps granted and limited to granted', () {
      expect(
        PermissionService.mapStatus(PermissionStatus.granted),
        AppPermissionStatus.granted,
      );
      expect(
        PermissionService.mapStatus(PermissionStatus.limited),
        AppPermissionStatus.granted,
      );
    });

    test('maps permanentlyDenied and restricted to permanentlyDenied', () {
      expect(
        PermissionService.mapStatus(PermissionStatus.permanentlyDenied),
        AppPermissionStatus.permanentlyDenied,
      );
      expect(
        PermissionService.mapStatus(PermissionStatus.restricted),
        AppPermissionStatus.permanentlyDenied,
      );
    });

    test('maps denied to denied', () {
      expect(
        PermissionService.mapStatus(PermissionStatus.denied),
        AppPermissionStatus.denied,
      );
    });
  });
}
