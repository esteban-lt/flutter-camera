import 'dart:async';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

import '../services/permission_service.dart';

/// Lifecycle of the camera as seen by the UI.
enum CameraStatus {
  initial,
  requestingPermission,
  permissionDenied,
  permissionPermanentlyDenied,
  noCameras,
  initializing,
  ready,
  error,
}

/// What the shutter button does.
enum CaptureMode { photo, video }

/// Owns the [CameraController] and exposes the camera state to the UI.
///
/// Widgets never create or dispose controllers themselves: they call the
/// methods of this class and rebuild when it notifies listeners.
class CameraProvider extends ChangeNotifier {
  CameraProvider({
    this._permissionService = const PermissionService(),
    Future<List<CameraDescription>> Function()? camerasLoader,
  }) : _camerasLoader = camerasLoader ?? availableCameras;

  final PermissionService _permissionService;
  final Future<List<CameraDescription>> Function() _camerasLoader;

  /// Flash modes in the order the flash button cycles through them.
  static const flashModes = [
    FlashMode.off,
    FlashMode.auto,
    FlashMode.always,
    FlashMode.torch,
  ];

  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  int _cameraIndex = 0;

  CameraStatus _status = CameraStatus.initial;
  String? _errorMessage;
  CaptureMode _captureMode = CaptureMode.photo;
  FlashMode _flashMode = FlashMode.off;
  bool _audioEnabled = false;

  double _minZoom = 1;
  double _maxZoom = 1;
  double _zoom = 1;

  bool _isTakingPicture = false;
  bool _isRecording = false;
  Duration _recordingDuration = Duration.zero;
  Timer? _recordingTimer;

  /// True while the controller was released because the app went to background.
  bool _pausedByLifecycle = false;
  bool _isDisposed = false;

  CameraController? get controller => _controller;
  CameraStatus get status => _status;
  String? get errorMessage => _errorMessage;
  CaptureMode get captureMode => _captureMode;
  FlashMode get flashMode => _flashMode;
  bool get audioEnabled => _audioEnabled;
  double get minZoom => _minZoom;
  double get maxZoom => _maxZoom;
  double get zoom => _zoom;
  bool get isTakingPicture => _isTakingPicture;
  bool get isRecording => _isRecording;
  Duration get recordingDuration => _recordingDuration;

  bool get isReady =>
      _status == CameraStatus.ready &&
      (_controller?.value.isInitialized ?? false);
  bool get canSwitchCamera => _cameras.length > 1 && !_isRecording;
  bool get supportsZoom => _maxZoom > _minZoom;
  CameraLensDirection? get lensDirection =>
      _controller?.description.lensDirection;

  /// Asks for permissions, finds the cameras and starts the first one.
  Future<void> initialize() async {
    if (_status == CameraStatus.requestingPermission ||
        _status == CameraStatus.initializing) {
      return;
    }
    _setStatus(CameraStatus.requestingPermission);

    final cameraPermission = await _permissionService.requestCamera();
    if (cameraPermission != AppPermissionStatus.granted) {
      _setStatus(
        cameraPermission == AppPermissionStatus.permanentlyDenied
            ? CameraStatus.permissionPermanentlyDenied
            : CameraStatus.permissionDenied,
      );
      return;
    }

    // The microphone is optional: without it, videos are recorded without sound.
    final micPermission = await _permissionService.requestMicrophone();
    _audioEnabled = micPermission == AppPermissionStatus.granted;

    try {
      _cameras = await _camerasLoader();
    } on CameraException catch (e) {
      _handleCameraException(e);
      return;
    }

    if (_cameras.isEmpty) {
      _setStatus(CameraStatus.noCameras);
      return;
    }

    // Prefer the back camera when there is one.
    final backIndex = _cameras.indexWhere(
      (camera) => camera.lensDirection == CameraLensDirection.back,
    );
    _cameraIndex = backIndex == -1 ? 0 : backIndex;
    await _startController(_cameras[_cameraIndex]);
  }

  /// Creates and initializes a controller for [description], replacing the
  /// current one.
  Future<void> _startController(CameraDescription description) async {
    _setStatus(CameraStatus.initializing);

    final previous = _controller;
    _controller = null;
    await previous?.dispose();

    final controller = CameraController(
      description,
      ResolutionPreset.high,
      enableAudio: _audioEnabled,
    );

    try {
      await controller.initialize();
      _minZoom = await controller.getMinZoomLevel();
      _maxZoom = await controller.getMaxZoomLevel();
      _zoom = _minZoom;
      await _applyFlashMode(controller, _flashMode);
    } on CameraException catch (e) {
      await controller.dispose();
      _handleCameraException(e);
      return;
    }

    // The provider may have been disposed while the camera was starting.
    if (_isDisposed) {
      await controller.dispose();
      return;
    }
    _controller = controller;
    _setStatus(CameraStatus.ready);
  }

  /// Switches between the available cameras (for example, back and front).
  Future<void> switchCamera() async {
    if (!canSwitchCamera || _status != CameraStatus.ready) return;
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    await _startController(_cameras[_cameraIndex]);
  }

  void setCaptureMode(CaptureMode mode) {
    if (_isRecording || mode == _captureMode) return;
    _captureMode = mode;
    notifyListeners();
  }

  /// Moves to the next flash mode. Throws [CameraException] if the current
  /// camera does not support it (common on front cameras).
  Future<void> cycleFlashMode() async {
    final controller = _controller;
    if (controller == null || !isReady) return;
    final next =
        flashModes[(flashModes.indexOf(_flashMode) + 1) % flashModes.length];
    await controller.setFlashMode(next);
    _flashMode = next;
    notifyListeners();
  }

  Future<void> _applyFlashMode(
    CameraController controller,
    FlashMode mode,
  ) async {
    try {
      await controller.setFlashMode(mode);
    } on CameraException {
      // Cameras without flash reject any mode: fall back to "off".
      _flashMode = FlashMode.off;
    }
  }

  Future<void> setZoom(double value) async {
    final controller = _controller;
    if (controller == null || !isReady) return;
    _zoom = value.clamp(_minZoom, _maxZoom);
    notifyListeners();
    await controller.setZoomLevel(_zoom);
  }

  /// Focuses and adjusts exposure at [point], given in 0..1 preview coordinates.
  Future<void> focusAt(Offset point) async {
    final controller = _controller;
    if (controller == null || !isReady) return;
    try {
      await controller.setFocusPoint(point);
      await controller.setExposurePoint(point);
    } on CameraException {
      // Not every camera supports focus or exposure points; ignore it.
    }
  }

  /// Takes a photo and returns the temporary file.
  Future<XFile> takePicture() async {
    final controller = _requireController();
    if (_isTakingPicture) {
      throw CameraException('Busy', 'Ya se está tomando una foto.');
    }
    _isTakingPicture = true;
    notifyListeners();
    try {
      return await controller.takePicture();
    } finally {
      _isTakingPicture = false;
      notifyListeners();
    }
  }

  Future<void> startRecording() async {
    final controller = _requireController();
    if (_isRecording) return;
    await controller.startVideoRecording();
    _isRecording = true;
    _recordingDuration = Duration.zero;
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _recordingDuration += const Duration(seconds: 1);
      notifyListeners();
    });
    notifyListeners();
  }

  /// Stops the recording and returns the temporary video file.
  Future<XFile> stopRecording() async {
    final controller = _requireController();
    try {
      return await controller.stopVideoRecording();
    } finally {
      _stopRecordingTimer();
      notifyListeners();
    }
  }

  void _stopRecordingTimer() {
    _recordingTimer?.cancel();
    _recordingTimer = null;
    _isRecording = false;
  }

  CameraController _requireController() {
    final controller = _controller;
    if (controller == null || !isReady) {
      throw CameraException('NotReady', 'La cámara no está lista.');
    }
    return controller;
  }

  /// Releases the camera when the app goes to background, so other apps can use it.
  Future<void> pause() async {
    final controller = _controller;
    if (controller == null) return;
    _pausedByLifecycle = true;
    if (_isRecording) {
      // An unfinished recording cannot continue in background; discard it.
      try {
        await controller.stopVideoRecording();
      } on CameraException {
        // Nothing to save.
      }
      _stopRecordingTimer();
    }
    _controller = null;
    _setStatus(CameraStatus.initial);
    await controller.dispose();
  }

  /// Restores the camera when the app comes back to foreground.
  Future<void> resume() async {
    if (_pausedByLifecycle && _cameras.isNotEmpty) {
      _pausedByLifecycle = false;
      await _startController(_cameras[_cameraIndex]);
      return;
    }
    // The user may have enabled the permission from the system settings.
    if (_status == CameraStatus.permissionPermanentlyDenied &&
        await _permissionService.isCameraGranted()) {
      _setStatus(CameraStatus.initial);
      await initialize();
    }
  }

  Future<bool> openSettings() => _permissionService.openSettings();

  void _handleCameraException(CameraException e) {
    switch (e.code) {
      case 'CameraAccessDenied':
        _setStatus(CameraStatus.permissionDenied);
      case 'CameraAccessDeniedWithoutPrompt':
      case 'CameraAccessRestricted':
        _setStatus(CameraStatus.permissionPermanentlyDenied);
      default:
        _errorMessage = e.description ?? e.code;
        _setStatus(CameraStatus.error);
    }
  }

  void _setStatus(CameraStatus status) {
    if (_isDisposed) return;
    _status = status;
    if (status != CameraStatus.error) _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _recordingTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }
}
