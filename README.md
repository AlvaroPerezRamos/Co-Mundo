# Co-Mundo

Aplicación móvil para niños de 4 a 8 años que explica en voz alta, con palabras sencillas, lo que el niño fotografía y pregunta. Todo el procesamiento (visión, lenguaje y voz) se ejecuta en el propio teléfono con Gemma 4: ni las fotos, ni el audio, ni las conversaciones salen del dispositivo.

Proyecto de la asignatura Sistemas Inteligentes (4.º del Grado en Ingeniería Informática, Universidad de La Laguna), grupo 4:

- Alejandro Feo Martín
- Keran Miranda González
- Álvaro Pérez Ramos

> El identificador interno del paquete es `ensename_el_mundo` (`com.ensenameelmundo.app`), heredado del nombre de trabajo inicial.

## Índice

- [Co-Mundo](#co-mundo)
  - [Índice](#índice)
  - [1. Funcionamiento](#1-funcionamiento)
    - [Modos de escucha](#modos-de-escucha)
    - [Interrupciones](#interrupciones)
    - [Zona de padres](#zona-de-padres)
  - [2. Arquitectura](#2-arquitectura)
  - [3. Estructura del proyecto](#3-estructura-del-proyecto)
  - [4. Requisitos](#4-requisitos)
  - [5. Instalación y ejecución](#5-instalación-y-ejecución)
    - [Instalar el APK](#instalar-el-apk)
    - [Compilar desde el código](#compilar-desde-el-código)
    - [Primera ejecución](#primera-ejecución)
    - [Firma para publicar](#firma-para-publicar)
  - [6. Pruebas](#6-pruebas)
  - [7. Configuración de Android](#7-configuración-de-android)
  - [8. Privacidad](#8-privacidad)
  - [9. Estado y limitaciones conocidas](#9-estado-y-limitaciones-conocidas)
  - [10. Convenciones](#10-convenciones)
  - [11. Licencia](#11-licencia)

## 1. Funcionamiento

La interfaz es un personaje con dos controles principales: un **ojo** (cámara) y una **oreja** (micrófono).

1. **Foto.** Al pulsar el ojo se abre la cámara, el personaje cuenta «tres, dos, uno» y hace la foto. Cada foto nueva inicia una conversación nueva.
2. **Pregunta.** Mientras el niño mantiene pulsada la oreja, la app graba su voz. Al soltarla, la pregunta se envía al modelo junto con la foto.
3. **Respuesta.** La respuesta llega en streaming. Cada frase completa pasa por un filtro de seguridad y se encola en el sintetizador de voz, de modo que el personaje empieza a hablar antes de que termine la generación.
4. **Seguimiento.** Las preguntas siguientes sobre la misma foto mantienen el contexto de la conversación.

### Modos de escucha

| Modo                  | Cómo llega la pregunta al modelo                                         | Cuándo se usa                                                                                                                    |
| --------------------- | ------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------- |
| Directo (por defecto) | Audio WAV de 16 kHz mono enviado directamente a Gemma 4                  | Siempre, salvo fallo                                                                                                             |
| Transcripción         | Texto obtenido con `speech_to_text` en el dispositivo (`onDevice: true`) | Si Gemma falla con el audio o devuelve una respuesta vacía (el resto de la sesión), o si el adulto lo elige en la zona de padres |

Además, tras cada respuesta la app escucha durante 45 s la orden «saca la foto» para hacer una foto sin tocar la pantalla. Se puede desactivar en la zona de padres.

### Interrupciones

| Acción                                                      | Resultado                                   |
| ----------------------------------------------------------- | ------------------------------------------- |
| Botón de parar o tocar al personaje mientras piensa o habla | Se detienen la generación y la voz          |
| Pulsar la oreja mientras habla                              | Se interrumpe y empieza a escuchar          |
| Arrastrar el dedo fuera de la oreja y soltar                | Se descarta la pregunta                     |
| Pulsar el ojo en cualquier momento                          | Se interrumpe todo y se hace una foto nueva |

Tras una interrupción, el motor puede perder la imagen de la conversación; la app la vuelve a enviar automáticamente en la siguiente pregunta. Si el contexto está a punto de llenarse, la app abre una conversación nueva que conserva la foto y un resumen de los últimos turnos.

### Zona de padres

Se accede manteniendo pulsado 3 s el icono del sol. Permite ajustar la velocidad de la voz, el idioma (español de España, español de Latinoamérica e inglés), el modo de escucha, la escucha sin manos y el guardado de recuerdos, y borrar el historial. También da acceso a una pantalla de diagnóstico con los tiempos de cada turno.

## 2. Arquitectura

```
┌──────────────────────────── Interfaz ────────────────────────────┐
│ SetupScreen (adulto) · HomeScreen (niño) · ParentsScreen (adulto)│
│ DiagnosticsScreen · BuddyCharacter · MagicEye · MagicEar · ...    │
└───────────────┬──────────────────────────────────┬───────────────┘
                │                                  │
┌───────────────▼─────────────────┐  ┌─────────────▼──────────────┐
│ BuddyController (Riverpod)      │  │ SetupController            │
│ Máquina de estados:             │  │ Descarga de modelos        │
│ waking → idle → looking →       │  │ (progreso y cancelación)   │
│ listening → thinking →          │  ├────────────────────────────┤
│ answering → idle                │  │ SettingsController         │
└──┬───────────┬───────────┬──────┘  └────────────────────────────┘
   │           │           │
┌──▼─────────┐┌▼──────────┐┌▼───────────────┐┌──────────────┐┌─────────────┐
│ModelService││VoiceService││CaptureService  ││SoundService  ││MemoryStore  │
│flutter_    ││flutter_tts ││camera · record ││audioplayers  ││recuerdos    │
│edge_ai +   ││speech_to_  ││permission_     ││              ││(opcional)   │
│LiteRT-LM   ││text        ││handler         ││              ││             │
└────────────┘└────────────┘└────────────────┘└──────────────┘└─────────────┘
```

Las dependencias entre carpetas de `lib/` van en un solo sentido: `core` ← `services` ← `state` ← `screens`, y `widgets` solo depende de `core`.

## 3. Estructura del proyecto

```
lib/
├── main.dart                     # Punto de entrada: ProviderScope y paso de Setup a Home
├── core/
│   ├── answer_streamer.dart      # Troceado de la respuesta en frases y filtro de seguridad (SafetyGuard)
│   ├── constants.dart            # Modelos, instrucción de sistema y frases del personaje
│   └── theme.dart                # Paleta y fuente Nunito
├── services/
│   ├── capture_service.dart      # Cámara, grabación WAV, permisos y borrado de temporales
│   ├── image_prep.dart           # Preparación de la foto antes de enviarla al modelo
│   ├── memory_store.dart         # Recuerdos en disco, solo si el adulto lo activa
│   ├── model_service.dart        # Descarga, carga y chat con el modelo
│   ├── sound_service.dart        # Efectos de sonido
│   └── voice_service.dart        # Síntesis de voz con cola y reconocimiento en el dispositivo
├── state/
│   ├── buddy_controller.dart     # Máquina de estados de la experiencia
│   ├── diagnostics.dart          # Métricas por turno (solo en memoria)
│   ├── providers.dart            # Proveedores de servicios
│   ├── settings_controller.dart  # Preferencias del adulto
│   └── setup_controller.dart     # Primera ejecución: descarga con progreso
├── screens/
│   ├── diagnostics_screen.dart   # Tiempos y detalle de cada turno
│   ├── home_screen.dart          # Pantalla del niño
│   ├── parents_screen.dart       # Zona de padres
│   └── setup_screen.dart         # Descarga inicial (para el adulto)
└── widgets/
    ├── bubbles.dart              # Burbuja de diálogo, recuerdo y botón de parar
    ├── buddy_character.dart      # Personaje animado
    ├── magic_ear.dart            # Control de la oreja
    ├── magic_eye.dart            # Control del ojo y visor de la cámara
    └── parent_gate.dart          # Acceso oculto a la zona de padres
assets/
├── fonts/Nunito.ttf              # Licencia SIL Open Font License (OFL.txt)
└── sounds/                       # pah.wav, plin.wav, tic.wav
test/
└── conversation_flow_test.dart   # Flujo de conversación con modelo y voz simulados
```

## 4. Requisitos

**Para compilar**

| Herramienta | Versión                                |
| ----------- | -------------------------------------- |
| Dart SDK    | 3.13.5 o superior                      |
| Flutter     | Versión compatible con ese SDK de Dart |
| Android SDK | API 30 o superior                      |

**Dispositivo**

- Android 11 (API 30) o superior, arquitectura arm64. El emulador x86 no sirve, porque el motor solo existe para arm64.
- 6 GB de RAM o más recomendados.
- Espacio libre para los modelos: unos 2,5 GB en móviles con menos de 6 GB de RAM y unos 3,5 GB en el resto (ver apartado 9).

**Dependencias principales** (`pubspec.yaml`)

| Paquete                                                               | Versión                           | Uso                                    |
| --------------------------------------------------------------------- | --------------------------------- | -------------------------------------- |
| flutter_edge_ai                                                       | 2.1.3                             | Núcleo de inferencia en el dispositivo |
| flutter_edge_ai_litertlm                                              | 1.11.3                            | Motor para modelos `.litertlm`         |
| flutter_edge_ai_speech                                                | 0.5.4                             | Whisper en el dispositivo              |
| flutter_tts                                                           | ^4.2.5                            | Síntesis de voz                        |
| speech_to_text                                                        | ^7.5.0                            | Reconocimiento de voz de respaldo      |
| camera · record                                                       | ^0.12.1 · ^7.1.2                  | Cámara y grabación                     |
| permission_handler                                                    | ^12.0.3                           | Permisos                               |
| flutter_riverpod                                                      | ^3.4.3                            | Gestión de estado                      |
| connectivity_plus · path_provider · shared_preferences · audioplayers | ^7.3.2 · ^2.1.6 · ^2.5.6 · ^6.8.1 | Red, almacenamiento y sonidos          |

## 5. Instalación y ejecución

### Instalar el APK

Descarga el APK de la última versión en la sección **Releases** del repositorio e instálalo:

```bash
adb install -r ensename-el-mundo-3.0.0-arm64.apk
```

El APK publicado está firmado con la clave de depuración: sirve para instalar y probar, no para Google Play.

### Compilar desde el código

```bash
flutter pub get
flutter build apk --release --target-platform android-arm64
```

Para ejecutar en un móvil conectado:

```bash
flutter run --release
```

Usa `--release` o `--profile`: en modo debug la inferencia es mucho más lenta.

### Primera ejecución

1. La app muestra una pantalla para el adulto con el tamaño de la descarga. Conviene hacerla con Wi-Fi y aceptar las notificaciones para que continúe en segundo plano.
2. Al terminar, el personaje carga el modelo (entre 10 y 30 s la primera vez) y saluda.

### Firma para publicar

Para firmar con una clave propia, crea `android/key.properties` (está excluido del repositorio):

```
storeFile=/ruta/a/tu-keystore.jks
storePassword=...
keyAlias=...
keyPassword=...
```

`android/app/build.gradle.kts` lo usa automáticamente si existe.

## 6. Pruebas

```bash
flutter test
```

`test/conversation_flow_test.dart` comprueba, con el modelo y la voz simulados:

1. Que el personaje habla por fragmentos antes de que termine la respuesta y vuelve al reposo.
2. Que la foto se envía en el primer turno, no se repite y se reenvía tras una interrupción.
3. Que varias interrupciones seguidas no bloquean al personaje.
4. Que una salida insegura del modelo no se dice y se sustituye por una alternativa prudente.
5. Que, con el contexto casi lleno, se abre una conversación nueva que conserva la foto y un resumen.

**Analizador.** Si el proyecto está en una ruta con caracteres no ASCII (por ejemplo, «ñ»), `flutter analyze` falla. En ese caso usa `dart analyze`.

## 7. Configuración de Android

- `minSdk = 30`: LiteRT-LM no carga en API 29.
- Solo `arm64-v8a`.
- Permisos: `INTERNET` y `ACCESS_NETWORK_STATE` (descarga inicial), `CAMERA`, `RECORD_AUDIO`, `POST_NOTIFICATIONS`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC`, `RUN_USER_INITIATED_JOBS` y `WAKE_LOCK` (descarga en primer plano con notificación).
- `largeHeap="true"`, `allowBackup="false"` y reglas de extracción de datos para excluir los datos de las copias de seguridad.
- Bloque `<queries>` para el motor de síntesis y el reconocedor de voz.
- Canal nativo `ensename/asr` (`MainActivity.kt`), que comprueba si el reconocimiento de voz puede hacerse en el dispositivo para un idioma y pide la descarga del paquete de idioma (Android 13+).

## 8. Privacidad

- La inferencia, la síntesis de voz y el reconocimiento de voz se hacen en el dispositivo. Internet solo se usa para descargar los modelos la primera vez.
- Las fotos y los audios se mantienen en memoria. Los archivos temporales de cámara y grabación se borran al momento y se purgan al arrancar la app.
- La conversación se descarta si la app pasa más de 2 minutos en segundo plano, y siempre al cerrarla.
- «Guardar recuerdos» está desactivado por defecto. Si el adulto lo activa, los recuerdos se guardan en el almacenamiento privado de la app y quedan fuera de las copias de seguridad.
- La instrucción de sistema prohíbe pedir datos personales y especular sobre quiénes son las personas que aparezcan en una foto.

## 9. Estado y limitaciones conocidas

- **Solo Android.** El repositorio no incluye el proyecto de iOS.
- **Elección automática del modelo.** La app descarga Gemma 4 E4B en móviles con 5,4 GB de RAM o más, y Gemma 4 E2B en el resto (`model_service.dart`).
- **Whisper descargado sin usar.** La app descarga Whisper base (unos 79 MB) como reconocedor de respaldo, pero en esta versión ningún flujo lo invoca.
- **Sin probar en dispositivo real.** Los tiempos y el comportamiento en el móvil están pendientes de medir. La evaluación hecha en PC está en [`EVALUACION.md`](EVALUACION.md).

## 10. Convenciones

- Identificadores de código en inglés; comentarios, documentación y textos de la interfaz en español.
- Comentarios de documentación de Dart (`///`) en clases y métodos públicos.
- Análisis estático con `flutter_lints` (`analysis_options.yaml`).

## 11. Licencia

[Completar con la licencia elegida.] La fuente Nunito se distribuye bajo la SIL Open Font License 1.1 (`assets/fonts/OFL.txt`).