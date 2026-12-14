# Flutter Camera

App de demostración en Flutter para el tema **4.2 Cámaras**: vista previa de la cámara en tiempo real, captura de fotos y videos, e integración con la galería del teléfono.

## Funciones

- Vista previa en vivo de la cámara (paquete `camera`).
- Tomar fotos y grabar videos (con contador de tiempo).
- Cambiar entre cámara trasera y frontal.
- Flash: apagado, automático, encendido y linterna.
- Zoom con un slider y enfoque tocando la pantalla.
- Galería interna con lo capturado: ver fotos con zoom y reproducir videos.
- Importar fotos y videos desde la galería del teléfono (paquete `image_picker`).
- Guardar fotos y videos en la galería del teléfono, en el álbum "Flutter Camera" (paquete `gal`).
- Manejo de permisos: si el usuario niega la cámara se le explica por qué se necesita y se puede volver a pedir; si la bloquea, la app lo manda a los ajustes. Si niega el micrófono, los videos se graban sin audio.

## Paquetes usados

| Paquete | Para qué se usa |
|---|---|
| `camera` | Vista previa, fotos, video, flash, zoom y enfoque |
| `image_picker` | Elegir fotos y videos de la galería |
| `gal` | Guardar fotos y videos en la galería |
| `permission_handler` | Pedir y revisar permisos de cámara y micrófono |
| `provider` | Manejo de estado con `ChangeNotifier` |
| `path_provider` | Carpeta privada de la app para guardar lo capturado |
| `video_player` | Reproducir los videos dentro de la app |

## Estructura

```
lib/
├── main.dart                 # Punto de entrada y registro de providers
├── app.dart                  # MaterialApp y tema
├── models/                   # MediaItem (foto o video)
├── services/                 # Acceso a permisos, almacenamiento y galería
├── providers/                # Estado: CameraProvider y MediaProvider
├── screens/                  # Cámara, galería interna y visor
├── widgets/                  # Controles, vista previa, slider de zoom, reproductor
└── utils/                    # Formato de fechas y duraciones
```

La lógica (providers y services) está separada de la interfaz (screens y widgets). Las pantallas solo leen el estado y llaman métodos de los providers; nunca crean ni destruyen el `CameraController`.

## Permisos

- **Android** (`android/app/src/main/AndroidManifest.xml`): `CAMERA`, `RECORD_AUDIO` y `WRITE_EXTERNAL_STORAGE` (solo hasta Android 10, lo pide `gal`).
- **iOS** (`ios/Runner/Info.plist`): `NSCameraUsageDescription`, `NSMicrophoneUsageDescription`, `NSPhotoLibraryUsageDescription` y `NSPhotoLibraryAddUsageDescription`. El `ios/Podfile` activa `PERMISSION_CAMERA` y `PERMISSION_MICROPHONE` para `permission_handler`.

## Cómo correrla

Requisitos: Flutter 3.47 (Dart 3.13) o superior y un emulador o teléfono Android (o un Mac con Xcode para iOS).

```bash
flutter pub get
flutter run
```

En el emulador de Android la cámara es simulada: la trasera muestra una sala virtual y la frontal un patrón de prueba. Se configuran en el AVD Manager (Advanced settings → Camera).

Para correr las pruebas:

```bash
flutter test
```

## Documentación

En la carpeta [`docs/`](docs/) está el documento de investigación (PDF y Word) y la presentación.
