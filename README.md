# Co-Mundo

Aplicación móvil para niños de 4 a 8 años que explica en voz alta, con palabras sencillas, lo que el niño fotografía y pregunta. Todo el procesamiento (visión, lenguaje y voz) se ejecuta en el propio teléfono con Gemma 4 E2B: ni las fotos, ni el audio, ni las conversaciones salen del dispositivo.

Proyecto de la asignatura Sistemas Inteligentes (4.º del Grado en Ingeniería Informática, Universidad de La Laguna), grupo 4:

- Alejandro Feo Martín
- Keran Miranda González
- Álvaro Pérez Ramos

## Índice

1. [Funcionamiento](#1-funcionamiento)
2. [Arquitectura](#2-arquitectura)
3. [Estructura del proyecto](#3-estructura-del-proyecto)
4. [Requisitos](#4-requisitos)
5. [Instalación y ejecución](#5-instalación-y-ejecución)
6. [Pruebas](#6-pruebas)
7. [Configuración de Android](#7-configuración-de-android)
8. [Privacidad](#8-privacidad)
9. [Convenciones](#9-convenciones)
10. [Licencia](#10-licencia)

## 1. Funcionamiento

La interfaz es un personaje con dos controles: un **ojo** (cámara) y una **oreja** (micrófono).

1. **Foto.** Al pulsar el ojo se abre la cámara, el personaje cuenta «tres, dos, uno» y hace la foto. Cada foto nueva empieza una conversación nueva.
2. **Pregunta.** Mientras el niño mantiene pulsada la oreja, la app le escucha. Al soltarla, el personaje reacciona al instante («¡Mmm!») y la pregunta se envía al modelo junto con la foto.
3. **Respuesta.** La respuesta llega en streaming. Cada fragmento pasa por un filtro de seguridad y se encola en la síntesis de voz, de modo que el personaje empieza a hablar antes de que termine la generación.
4. **Seguimiento.** Las preguntas siguientes sobre la misma foto mantienen el contexto.

### Cómo se escucha al niño

| Situación | Cómo llega la pregunta al modelo |
|---|---|
| El móvil tiene reconocedor de voz local para el idioma (por defecto) | Texto transcrito en el dispositivo; es la opción más rápida |
| No hay reconocedor local, o el adulto elige «Enviar siempre el audio al modelo» | Audio WAV de 16 kHz mono enviado directamente a Gemma 4 |

Tras cada respuesta, la app escucha durante 45 s la orden «saca la foto» para hacer una foto sin tocar la pantalla. Si el reconocedor falla tres veces seguidas, esta escucha se desactiva durante la sesión. Se puede apagar en la zona de padres.

### Interrupciones

| Acción | Resultado |
|---|---|
| Botón de parar o tocar al personaje mientras piensa o habla | Se detienen la generación y la voz |
| Pulsar la oreja mientras habla | Se interrumpe y empieza a escuchar |
| Arrastrar el dedo fuera de la oreja y soltar | Se descarta la pregunta |
| Pulsar el ojo en cualquier momento | Se interrumpe todo y se hace una foto nueva |

### Zona de padres

Se abre manteniendo pulsado 3 s el icono del sol. Permite ajustar la velocidad de la voz, el idioma (español de España, español de Latinoamérica e inglés), la escucha sin manos, el modo de escucha y el guardado de recuerdos, borrar el historial o el modelo, y abrir la pantalla de diagnóstico con los tiempos de cada turno.

## 2. Arquitectura

El código sigue una arquitectura en capas con inversión de dependencias. Las capas interiores no conocen a las exteriores:

```
┌──────────────────────────────────────────────────────────────┐
│ presentation/   Pantallas y widgets (Flutter)                │
├──────────────────────────────────────────────────────────────┤
│ state/          Controladores Riverpod y raíz de composición │
├──────────────────────────────────────────────────────────────┤
│ application/    Casos de uso: conversación, escucha, foto    │
├──────────────────────────────────────────────────────────────┤
│ domain/         Contratos (ports) y modelos, sin plugins     │
├──────────────────────────────────────────────────────────────┤
│ core/           Configuración, idiomas, filtro, utilidades   │
└──────────────────────────────────────────────────────────────┘
        ▲ implementan los contratos de domain/ports
┌──────────────────────────────────────────────────────────────┐
│ infrastructure/ Adaptadores de plugins: flutter_edge_ai,     │
│                 flutter_tts, speech_to_text, camera, record… │
└──────────────────────────────────────────────────────────────┘
```

- **`domain/ports`** define lo que la app necesita (`LanguageModel`, `SpeechSynthesizer`, `SpeechRecognizer`, `PhotoCamera`, `VoiceRecorder`, `SoundEffects`, `MemoryRepository`, `NetworkStatus`, `SystemSettings`) sin depender de ningún plugin.
- **`infrastructure`** contiene una implementación de cada contrato. Es la única capa que importa plugins.
- **`state/providers.dart`** es la raíz de composición: el único lugar donde se decide qué implementación tiene cada contrato. Los tests lo sustituyen por dobles.

### Patrones de diseño

| Patrón | Dónde | Para qué |
|---|---|---|
| Puertos y adaptadores | `domain/ports` + `infrastructure` | Cambiar de librería de IA, de voz o de cámara sin tocar la lógica |
| Inyección de dependencias | `state/providers.dart` (Riverpod) | Componer la app y sustituir piezas en los tests |
| Máquina de estados | `BuddyPhase` + `BuddyController` | La interfaz se dibuja solo a partir de la fase |
| Strategy | `HearingStrategy` (`OnDeviceTranscriptionHearing`, `DirectAudioHearing`) | Elegir cómo escuchar sin condicionales repartidos |
| Facade | `ConversationService` | Ocultar foto, contexto, filtro y troceado tras un único método `answer` |
| Observer | `ValueListenable`, `Notifier`, `ref.listen` | Animar la boca y la oreja y reaccionar a los ajustes |
| Token de cancelación | Identificador de acción en `BuddyController` | Descartar operaciones obsoletas tras una interrupción |

### Decisiones sobre el modelo

- Los mensajes del usuario se envían con `isUser: true`; sin él, la respuesta llega vacía.
- `topK` se fija en 50, porque el valor por defecto de la librería es 1 y las respuestas saldrían siempre iguales.
- Tras interrumpir una generación, el motor puede olvidar la foto, así que se reenvía en el siguiente turno.
- Al llenarse el contexto, la librería descarta el mensaje más antiguo, que es el de la foto. Por eso, al superar 2600 tokens, la app abre una conversación nueva con la foto y un resumen de los últimos turnos.
- La instrucción de sistema (`core/language/system_instruction.dart`) pide responder a lo que dice el niño, no describir la foto por sistema, no invitar a manipular objetos, hablar de peligros solo cuando los hay y no dar garantías que el modelo no puede tener.

## 3. Estructura del proyecto

```
lib/
├── main.dart, app.dart                 # Arranque y paso de la descarga a la pantalla del niño
├── core/
│   ├── config/                         # Parámetros del modelo y tiempos de la interacción
│   ├── language/                       # Idiomas, frases del personaje e instrucción de sistema
│   ├── safety/safety_guard.dart        # Filtro de seguridad sobre la salida del modelo
│   ├── text/                           # Troceado de la respuesta y limpieza de texto
│   └── theme/app_theme.dart            # Paleta y tema
├── domain/
│   ├── models/                         # Pregunta, turno, grabación, permiso
│   └── ports/                          # Contratos de modelo, voz, cámara, micrófono, etc.
├── application/
│   ├── conversation/                   # ConversationService
│   ├── listening/                      # Estrategias de escucha y orden «saca la foto»
│   ├── media/photo_preparer.dart       # Recorte de la foto para el modelo
│   └── diagnostics/turn_trace.dart     # Traza de cada turno
├── infrastructure/                     # Implementaciones con plugins
├── state/                              # Controladores Riverpod y raíz de composición
└── presentation/
    ├── screens/                        # Descarga, niño, zona de padres y diagnóstico
    └── widgets/                        # Personaje, ojo, oreja, burbujas y acceso de padres
test/
├── fakes/fake_services.dart            # Dobles que implementan los contratos
├── core/                               # Filtro de seguridad y troceado
├── application/                        # Servicio de conversación
└── state/                              # Controlador de la experiencia
```

## 4. Requisitos

| Herramienta | Versión |
|---|---|
| Dart SDK | 3.13.5 o superior |
| Flutter | Versión compatible con ese SDK de Dart |
| Android SDK | API 30 o superior |

**Dispositivo:** Android 11 (API 30) o superior, arquitectura arm64, 6 GB de RAM o más recomendados y unos 3 GB libres. El emulador x86 no sirve, porque el motor solo existe para arm64.

## 5. Instalación y ejecución

```bash
flutter pub get
flutter run --release
```

Para generar el APK:

```bash
flutter build apk --release --target-platform android-arm64
```

En modo debug la inferencia es mucho más lenta; úsalo solo para trabajar la interfaz con hot reload. El repositorio incluye `.vscode/launch.json` con las configuraciones debug y profile.

**Primera ejecución:** la app muestra una pantalla para el adulto. Con Wi-Fi, la descarga del modelo (2,4 GB) empieza sola; con datos móviles espera a que el adulto pulse el botón. La descarga continúa en segundo plano con una notificación de progreso.

**Firma para publicar:** crea `android/key.properties` (excluido del repositorio) con `storeFile`, `storePassword`, `keyAlias` y `keyPassword`. Si no existe, el APK se firma con la clave de depuración.

## 6. Pruebas

```bash
flutter test
```

Los tests usan dobles que implementan los contratos de `domain/ports`, así que se ejecutan sin móvil:

- **Filtro de seguridad:** invitaciones, frases prudentes, garantías y fluidos corporales.
- **Troceado:** primer fragmento temprano, frases completas y frases bloqueadas.
- **Servicio de conversación:** envío y reenvío de la foto, conversación nueva con resumen, alternativa prudente, recuperación tras un fallo y preguntas por audio.
- **Controlador:** respuesta por fragmentos, interrupciones, escucha por texto y por audio, pulsación corta, cancelación y borrado del historial.

Si el proyecto está en una ruta con caracteres no ASCII (por ejemplo, «ñ»), `flutter analyze` falla; usa `dart analyze`.

## 7. Configuración de Android

- `minSdk = 30` (LiteRT-LM no carga en API 29) y solo `arm64-v8a`.
- Permisos: `INTERNET` y `ACCESS_NETWORK_STATE` (descarga inicial), `CAMERA`, `RECORD_AUDIO`, `POST_NOTIFICATIONS`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC`, `RUN_USER_INITIATED_JOBS` y `WAKE_LOCK`.
- `allowBackup="false"` y reglas de extracción de datos que excluyen todo de las copias de seguridad.
- Canal nativo `co_mundo/asr` (`MainActivity.kt`): comprueba si el reconocimiento de voz puede hacerse en el dispositivo y pide la descarga del paquete de idioma (Android 13+).

## 8. Privacidad

- Inferencia, síntesis y reconocimiento de voz se hacen en el dispositivo. Internet solo se usa para descargar el modelo.
- El reconocimiento de voz se usa solo si es local; si no, el audio va directamente al modelo, también en el dispositivo.
- Fotos y audios se mantienen en memoria; los ficheros temporales se borran al momento y se purgan al arrancar.
- La conversación se olvida si la app pasa más de 2 minutos en segundo plano.
- «Guardar recuerdos» está desactivado por defecto y, si se activa, los datos quedan en el almacenamiento privado de la app, fuera de las copias de seguridad.

## 9. Convenciones

- Identificadores de código en inglés; comentarios, documentación y textos de la interfaz en español.
- Nombres descriptivos; las variables de una letra solo se admiten como índice de bucle.
- Toda la API pública lleva comentarios de documentación (`///`), y el analizador lo exige (`public_member_api_docs`).
- Ningún archivo fuera de `infrastructure/` importa plugins del dispositivo. Las únicas excepciones son la raíz de composición (`state/providers.dart`) y `main.dart`, que necesitan `shared_preferences` para crear las implementaciones.
- Los dobles de test implementan los contratos; no heredan de las clases reales.

## 10. Licencia

[Completar con la licencia elegida.] La fuente Nunito se distribuye bajo la SIL Open Font License 1.1; su texto debe incluirse en `assets/fonts/OFL.txt`.
