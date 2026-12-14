import 'package:camera/camera.dart';
import 'package:flutter_camera/providers/camera_provider.dart';
import 'package:flutter_camera/services/permission_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Permission service that returns fixed answers without touching the platform.
class FakePermissionService extends PermissionService {
  FakePermissionService({
    required this.camera,
    this.cameraGrantedLater = false,
  });

  final AppPermissionStatus camera;
  final bool cameraGrantedLater;
  int cameraRequests = 0;

  @override
  Future<AppPermissionStatus> requestCamera() async {
    cameraRequests++;
    return camera;
  }

  @override
  Future<AppPermissionStatus> requestMicrophone() async =>
      AppPermissionStatus.granted;

  @override
  Future<bool> isCameraGranted() async => cameraGrantedLater;
}

void main() {
  group('CameraProvider.initialize', () {
    test('reports permissionDenied when the user denies the camera', () async {
      final provider = CameraProvider(
        permissionService: FakePermissionService(
          camera: AppPermissionStatus.denied,
        ),
        camerasLoader: () async => fail('cameras must not be loaded'),
      );

      await provider.initialize();

      expect(provider.status, CameraStatus.permissionDenied);
      expect(provider.controller, isNull);
    });

    test('reports permissionPermanentlyDenied when blocked', () async {
      final provider = CameraProvider(
        permissionService: FakePermissionService(
          camera: AppPermissionStatus.permanentlyDenied,
        ),
      );

      await provider.initialize();

      expect(provider.status, CameraStatus.permissionPermanentlyDenied);
    });

    test('reports noCameras when the device has no camera', () async {
      final provider = CameraProvider(
        permissionService: FakePermissionService(
          camera: AppPermissionStatus.granted,
        ),
        camerasLoader: () async => const <CameraDescription>[],
      );

      await provider.initialize();

      expect(provider.status, CameraStatus.noCameras);
      expect(provider.audioEnabled, isTrue);
    });

    test('reports error when listing cameras fails', () async {
      final provider = CameraProvider(
        permissionService: FakePermissionService(
          camera: AppPermissionStatus.granted,
        ),
        camerasLoader: () async => throw CameraException('Boom', 'failure'),
      );

      await provider.initialize();

      expect(provider.status, CameraStatus.error);
      expect(provider.errorMessage, 'failure');
    });
  });

  test('resume retries when the permission was enabled in settings', () async {
    final permissions = FakePermissionService(
      camera: AppPermissionStatus.permanentlyDenied,
      cameraGrantedLater: true,
    );
    final provider = CameraProvider(permissionService: permissions);

    await provider.initialize();
    await provider.resume();

    expect(permissions.cameraRequests, 2);
  });

  test('capture mode changes and notifies listeners', () {
    final provider = CameraProvider(
      permissionService: FakePermissionService(
        camera: AppPermissionStatus.granted,
      ),
    );
    var notifications = 0;
    provider.addListener(() => notifications++);

    provider.setCaptureMode(CaptureMode.video);
    provider.setCaptureMode(CaptureMode.video);

    expect(provider.captureMode, CaptureMode.video);
    expect(notifications, 1);
  });
}
