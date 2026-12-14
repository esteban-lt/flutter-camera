import 'package:permission_handler/permission_handler.dart';

/// Simplified permission result used by the UI.
enum AppPermissionStatus {
  granted,

  /// Denied this time; the app can ask again.
  denied,

  /// Denied permanently (or restricted); only the system settings can change it.
  permanentlyDenied,
}

/// Wraps `permission_handler` so the rest of the app never talks to it directly.
///
/// This keeps the providers testable: tests can pass a fake implementation.
class PermissionService {
  const PermissionService();

  /// Shows the system dialog for the camera (if needed) and returns the result.
  Future<AppPermissionStatus> requestCamera() => _request(Permission.camera);

  /// Shows the system dialog for the microphone (if needed) and returns the result.
  Future<AppPermissionStatus> requestMicrophone() =>
      _request(Permission.microphone);

  /// Reads the camera permission without showing any dialog.
  Future<bool> isCameraGranted() => Permission.camera.isGranted;

  /// Opens the app page in the system settings.
  Future<bool> openSettings() => openAppSettings();

  Future<AppPermissionStatus> _request(Permission permission) async {
    final status = await permission.request();
    return mapStatus(status);
  }

  /// Converts a `permission_handler` status into an [AppPermissionStatus].
  static AppPermissionStatus mapStatus(PermissionStatus status) {
    if (status.isGranted || status.isLimited) {
      return AppPermissionStatus.granted;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return AppPermissionStatus.permanentlyDenied;
    }
    return AppPermissionStatus.denied;
  }
}
