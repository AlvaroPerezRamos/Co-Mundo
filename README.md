# Co-Mundo

Aplicación móvil para niños de 3 a 12 años que explica en voz alta, con palabras sencillas, lo que el niño fotografía y pregunta. Todo el procesamiento (visión, lenguaje y voz) se ejecuta en el propio teléfono con Gemma 4 E2B: ni las fotos, ni el audio, ni las conversaciones salen del dispositivo.

Proyecto de la asignatura Sistemas Inteligentes (4.º del Grado en Ingeniería Informática, Universidad de La Laguna), grupo 4:

- Alejandro Feo Martín
- Keran Miranda González
- Álvaro Pérez Ramos

**Descarga:** el APK de prueba está en [Releases](https://github.com/AlvaroPerezRamos/Co-Mundo/releases) (Android 11 o posterior, arm64; el modelo, unos 2,4 GB, se descarga la primera vez).

**Documentación:** [`EVALUACION.md`](EVALUACION.md) recoge cómo se evaluó la app y los resultados de todas las pruebas; [`docs/usabilidad/`](docs/usabilidad/) contiene la evaluación de usabilidad sin usuarios (personas, recorrido cognitivo y heurísticas de Nielsen).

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

1. **Foto.** Al pulsar el ojo se abre la cámara, el personaje cuenta «tres, dos, uno» y hace la foto. Cada foto nueva empieza una conversación nueva, y la foto se envía al modelo **en ese mismo momento**, en segundo plano: procesar la imagen es lo más lento de todo el turno, así que se hace mientras el niño piensa qué preguntar.
2. **Pregunta.** Mientras el niño mantiene pulsada la oreja, la app le escucha. Al soltarla, el personaje reacciona al instante («¡Mmm!») y la pregunta se envía al modelo. Si el modelo aún no ha terminado de procesar la foto, la pregunta espera a que termine en lugar de cortarlo.
3. **Respuesta.** La respuesta llega en streaming. Cada fragmento pasa por el filtro de seguridad del idioma de la conversación (`SafetyGuard`, con reglas propias en español y en inglés: invitaciones a tocar o probar, garantías que el modelo no puede dar, temas no aptos y ofrecimientos de dibujos) y se encola en la síntesis de voz, de modo que el personaje empieza a hablar antes de que termine la generación. El primer fragmento sale en cuanto hay unas pocas palabras.
4. **Seguimiento.** Las preguntas siguientes sobre la misma foto mantienen el contexto.

### Cómo se escucha al niño

| Situación | Cómo llega la pregunta al modelo |
|---|---|
| El móvil tiene reconocedor de voz local para el idioma (por defecto) | Texto transcrito en el dispositivo; es la opción más rápida |
| El reconocedor local dice estar disponible pero no devuelve texto tras una pulsación larga | Esa pregunta se pide de nuevo («¿Me lo repites?») y, durante el resto de la sesión, se envía el audio |
| No hay reconocedor local para el idioma, o el adulto elige «Enviar siempre el audio al modelo» | Audio WAV de 16 kHz mono enviado directamente a Gemma 4 |

La disponibilidad del reconocedor local se comprueba por idioma, porque cada idioma tiene su propio paquete. Una pulsación de menos de 0,7 s no se envía: el personaje pide que se mantenga pulsada la oreja.

Tras cada respuesta, la app escucha durante 45 s la orden «saca la foto» para hacer una foto sin tocar la pantalla. Solo funciona con reconocedor local; si falla tres veces seguidas, esta escucha se desactiva durante la sesión. Se puede apagar en la zona de padres.

Con la oreja pulsada, la orden también funciona cuando la pregunta va como audio: no hay texto en el que buscarla, así que el modelo la reconoce en el audio y llama a la herramienta `take_photo` (instrucción v14), y la app abre la cámara.

### Interrupciones

| Acción | Resultado |
|---|---|
| Botón de parar o tocar al personaje mientras piensa o habla | Se detienen la generación y la voz |
| Pulsar la oreja mientras habla | Se interrumpe y empieza a escuchar |
| Arrastrar el dedo fuera de la oreja y soltar | Se descarta la pregunta |
| Pulsar el ojo en cualquier momento | Se interrumpe todo y se hace una foto nueva |

### Zona de padres

En la primera ejecución, antes de la descarga del modelo, el adulto indica la **edad del niño** (de 3 a 12 años) y crea un **PIN de 4 cifras**. La descarga sigue en segundo plano mientras tanto.

### Tutorial de uso responsable

Justo después de la configuración del adulto aparece un tutorial pensado para hacerse **con el adulto al lado**:

1. Una página para el adulto pide que se siente junto al niño y suba el volumen.
2. El personaje explica en voz alta el ojo (hacer la foto), cómo hacer una foto que entienda (una sola cosa, en el centro, con luz y desde cerca, con ejemplos de fotos que evitar), la oreja (preguntar), que no se hacen fotos a personas sin permiso, qué hacer ante algo peligroso y cómo interrumpirle. Cada página se puede volver a escuchar.
3. Solo se da por completado cuando el adulto pulsa «Lo hemos hecho juntos» (o «Saltar»).

Los ejemplos de fotos son dibujos sin texto (`design/tutorial/*.svg`, exportados a `assets/tutorial/`) y sus etiquetas («¡Así sí!», «Poca luz»…) se traducen con los ARB. Muestran lo que más confundía al modelo en la prueba con fotos: poca luz, muchas cosas a la vez y el objeto lejos.

Se puede repetir desde la zona de padres. Además, si al hacer una foto se pixela alguna cara, el personaje lo dice y recuerda pedir permiso antes de fotografiar a la gente.

Se abre manteniendo pulsado 3 s el icono del sol e introduciendo el PIN:

- El PIN se guarda como `SHA-256(sal:PIN)` con una sal aleatoria, nunca en claro. Se rechazan los PIN obvios (`0000`, `1234`, `9876`…).
- Tras 5 fallos seguidos la entrada se bloquea 60 s. El bloqueo se guarda, así que cerrar la app no lo quita.
- «¿Has olvidado el PIN?» pide resolver una multiplicación de dos números de dos cifras (13–49) y permite crear uno nuevo.

La edad adapta la instrucción de sistema en tres niveles de vocabulario: 3–5 años (frases muy cortas y palabras cotidianas), 6–8 (frases cortas y palabras nuevas explicadas) y 9–12 (respuestas algo más largas y términos precisos explicados). Cambiarla abre una conversación nueva sobre la misma foto.

Además, la zona de padres permite repetir el tutorial, cambiar la edad y el PIN, la velocidad de la voz, la voz del personaje (solo voces sin conexión del idioma activo, con botón para escucharla), el aspecto del personaje (fondo, color y antena, con vista previa), el idioma (inglés, por defecto; español de España y español de Latinoamérica), la escucha sin manos, el modo de escucha y el guardado de recuerdos, borrar el historial o el modelo, y abrir la pantalla de diagnóstico.

### Diagramas (tool calling)

El modelo tiene una herramienta, `show_diagram(topic)`, para enseñar un dibujo que ayude a explicar la respuesta. Solo puede elegir entre los temas cerrados de `DiagramTopic`: partes de una planta, ciclo del agua, partes de un insecto, cómo crece una mariposa, partes de un ave, y el día y la noche. Si pide otro, la app no enseña nada y le pide que responda solo con palabras.

- El modelo se instala y se carga como `ModelType.gemma4`. La librería envía las herramientas al motor nativo según el tipo del modelo **cargado**; con `general` nunca le llegaban.
- Cuando Gemma 4 E2B usa la herramienta, devuelve solo la llamada, sin texto. `generateChatResponseWithTools` ejecuta la herramienta, le devuelve «el niño ya ve el dibujo» y vuelve a generar para que siga hablando (como mucho 2 vueltas).
- La instrucción de sistema lista los temas con dibujo y le pide usarlos cuando la pregunta trate de ellos, aunque no los nombre, y no ofrecerlos en otro caso (v12), y enseñarlos directamente sin preguntar si quiere verlos (v13). La v14 añade la herramienta `take_photo`: si el niño pide una foto y la pregunta llega como audio (porque el reconocedor del móvil no devuelve texto), el modelo abre la cámara. Solo con la declaración de la herramienta, E2B la usaba a veces y otras solo si el niño pedía un dibujo. Como el modelo seguía ofreciendo dibujos con palabras, el filtro de seguridad bloquea esas frases.
- Si el modelo escribe texto antes de llamar a la herramienta, la librería devuelve también el JSON de la llamada como texto. `ToolCallTextFilter` lo quita antes de que llegue a la burbuja y a la voz.
- A veces el modelo escribe la llamada con la sintaxis propia de Gemma (`show_diagram{topic:<|"|>water_cycle<|"|>}`) y la librería no la ejecuta. `ToolCallTextFilter` también la quita y avisa del tema, así que el diagrama se enseña igualmente.
- El diagrama aparece en una tarjeta arriba, en el sitio de la foto. Tocarlo lo abre en grande con las etiquetas de sus partes; la X de la esquina lo cierra.
- Los dibujos están en `design/diagrams/*.svg` (lienzo de 400 × 300, estilo del personaje) y la app usa los PNG de 1200 × 900 generados a partir de ellos, en `assets/diagrams/`. Las etiquetas («raíz», «tallo»…) no están en la imagen: las pone `DiagramArtwork` en el punto donde termina cada línea guía, para que se traduzcan con los ARB. Si se mueve una parte en el SVG, hay que ajustar su punto en `DiagramArtwork`.
- En el diagnóstico, cada turno muestra qué dibujo se enseñó, y la consola escribe `[co_mundo.tool_call]` con cada llamada.

### Prueba de herramientas

En el diagnóstico, «Prueba de herramientas» lanza 20 preguntas escritas en el idioma de la app (`ToolBenchmarkCases`): 12 que deberían enseñar un dibujo (2 por tema) y 8 que no. Cada pregunta va en una conversación nueva y sin foto. Muestra el acierto global (objetivo ≥ 75 %), los dibujos correctos cuando tocaban, los que se enseñaron sin tocar y la mediana del tiempo hasta el dibujo. «Copiar resultados» deja una tabla separada por tabuladores para pegarla en una hoja de cálculo o en el informe. Al terminar, la conversación del niño se reabre con su foto.

### Prueba con fotos

En el diagnóstico, «Prueba con fotos» abre el selector de fotos del sistema y deja elegir hasta 30 (`PhotoBenchmark`). Cada foto sigue el mismo camino que una de la cámara: recorte a 512 × 512, caras pixeladas y envío al modelo con la misma instrucción que en la app; después se pregunta «¿Qué es esto?» (o «What is this?») en una conversación nueva. La tarjeta muestra la foto tal como llegó al modelo, la respuesta, el dibujo si lo hubo y los tiempos (foto al modelo, primer token y total). El acierto no se puede comprobar solo: cada respuesta se marca a mano como correcta o incorrecta, y el porcentaje se calcula sobre las valoradas. «Copiar resultados» deja la tabla, con las respuestas, separada por tabuladores. Las fotos elegidas no se guardan: la copia que hace el selector se borra en cuanto se lee, y los resultados viven solo en memoria.

### Idiomas

La app arranca en **inglés**, como exige la guía docente de la asignatura. El idioma elegido en la zona de padres cambia a la vez la interfaz, la voz y el reconocimiento, las frases del personaje y la instrucción de sistema del modelo.

La interfaz usa `flutter_localizations` y archivos ARB:

- `lib/l10n/app_en.arb` es la plantilla y `app_es.arb`, la traducción. `flutter gen-l10n` (automático con `flutter pub get`) genera `AppLocalizations`.
- Las capas de lógica no guardan textos visibles: los resultados del diagnóstico son enums (`TurnOutcome`, `HearingMethod`, `TurnKind`) que solo la interfaz traduce.
- **Añadir un idioma:** crear `lib/l10n/app_<código>.arb`, añadir el valor a `AppLanguage` y sus frases en `CharacterPhrases` y `SystemInstruction`.

### Diagnóstico

Pensado para el desarrollo y las pruebas. Muestra:

- El estado de cada componente: modelo (motor pedido, motor real y tiempo de carga), voz y reconocedor (con su último error).
- Las medianas de los tiempos: reacción, texto listo, primer token, primera palabra, total y procesado de la foto.
- Una traza por turno: motor, cómo se oyó la pregunta, tiempos, si se envió la foto, la instrucción exacta, la respuesta en bruto, lo que se dijo y lo que bloqueó el filtro.
- Un campo para hacer la misma pregunta por escrito y comparar voz y texto.
- **Motor del modelo:** dónde se ejecuta el texto (CPU o GPU), si la GPU usa precisión completa (fp32) y dónde se procesa la foto (CPU o GPU). Cada cambio recarga el modelo y vuelve a enviarle la foto. Sirve para medir qué combinación va mejor en cada móvil.

Fuera de *release*, cada turno terminado se escribe también en el log con todos los datos de la traza, el idioma y la edad, en JSON (`TurnLog`). Va en líneas `CO_MUNDO_TURN <id> <parte>/<total> <trozo>` de menos de 700 caracteres, porque logcat corta las líneas largas, y solo en ASCII, para que se lea igual con cualquier codificación de la consola. En *release* no se escribe, porque incluye lo que dijo el niño.

Así las pruebas en el móvil se recogen guardando la salida de `flutter run --profile`, sin copiar la pantalla a mano, y después se convierten en una tabla:

```bash
dart run tool/turn_log_report.dart log_voz.txt   # escribe log_voz.csv (UTF-8, separado por «;»)
```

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
| Facade | `ConversationService` | Ocultar foto, contexto, filtro y troceado tras `answer` y `preparePhoto` |
| Observer | `ValueListenable`, `Notifier`, `ref.listen` | Animar la boca y la oreja y reaccionar a los ajustes |
| Pipeline de visión | `PhotoPreparer` → `PhotoPrivacyFilter` (`FaceDetector` + `FacePixelator`) | Encadenar recorte y anonimización antes de que la foto se use |
| Token de cancelación | Identificador de acción en `BuddyController` | Descartar operaciones obsoletas tras una interrupción |

### Decisiones sobre el modelo

- Los mensajes del usuario se envían con `isUser: true`; sin él, la respuesta llega vacía.
- `topK` se fija en 50, porque el valor por defecto de la librería es 1 y las respuestas saldrían siempre iguales.
- Tras interrumpir una generación, el motor puede olvidar la foto, así que se reenvía en el siguiente turno.
- Al llenarse el contexto, la librería descarta el mensaje más antiguo, que es el de la foto. Por eso, al superar 2600 tokens, la app abre una conversación nueva con la foto y un resumen de los últimos turnos.
- El recorte y el pixelado de la foto (`PhotoPreparer` y `FacePixelator`) se hacen en la CPU con el paquete `image`, en un isolate aparte. Antes se dibujaba la imagen con el motor gráfico y se leían los píxeles de la GPU, pero en un móvil con GPU Mali esa lectura devolvía la pantalla de la app en vez de la foto (ver `EVALUACION.md`).
- La foto se envía al modelo nada más hacerla (`ConversationService.preparePhoto`), con una instrucción que pide responder solo «Vale». Esa respuesta se descarta y no cuenta como turno. Pulsar la oreja no corta este paso; una foto nueva, el cambio de idioma o el borrado del historial, sí.
- **Motor configurable** (`domain/models/engine_settings.dart`). La librería procesa la foto en la CPU salvo que se indique otra cosa, y en GPU usa precisión media (fp16). Con Gemma 4 en GPU Adreno, la precisión media puede corromper el texto (LiteRT-LM#3012); la precisión completa (fp32) lo evita a cambio de más memoria. Si la GPU no se puede usar, la librería pasa a la CPU sin avisar, por eso el diagnóstico muestra el motor real. **Por defecto, el texto se genera en la CPU y la foto se procesa en la CPU**: en el móvil de pruebas la CPU generaba unas 20 veces más rápido que la GPU (ver `EVALUACION.md`).
- La instrucción de la preparación de la foto se presenta como un mensaje automático de la app y pide el «Vale» solo para ese mensaje. Si aun así la primera respuesta empieza por «Vale.», esa palabra se descarta.
- Como red de seguridad ante texto corrupto, el troceador descarta cualquier frase con letras de un alfabeto distinto del latino, que es el de todos los idiomas de la app.
- La instrucción de sistema (`core/language/system_instruction.dart`, versión 14) pide responder a lo que dice el niño, no describir la foto por sistema, hablar de lo principal con su nombre concreto, no invitar a manipular objetos, hablar de peligros solo cuando los hay, no dar garantías que el modelo no puede tener, no usar apelativos cariñosos ni hablar como una persona, adaptar el vocabulario a la edad y no describir fotos que no son para niños. El comentario de cada versión explica qué fallo corrigió.

## 3. Estructura del proyecto

```
lib/
├── main.dart, app.dart                 # Arranque, idioma y paso de la descarga a la pantalla del niño
├── l10n/                               # Textos de la interfaz (app_en.arb, app_es.arb) y código generado
├── core/
│   ├── config/                         # Parámetros del modelo y tiempos de la interacción
│   ├── language/                       # Idiomas, frases del personaje e instrucción de sistema
│   ├── safety/safety_guard.dart        # Filtro de seguridad de la salida del modelo, con reglas por idioma
│   ├── text/                           # Troceado de la respuesta, limpieza de texto y filtro de llamadas a herramientas
│   └── theme/app_theme.dart            # Paleta y tema
├── domain/
│   ├── models/                         # Pregunta, turno, grabación, permiso, motor, edad, tema de diagrama, cara, voz, aspecto
│   └── ports/                          # Contratos de modelo, voz, cámara, micrófono, etc.
├── application/
│   ├── conversation/                   # ConversationService
│   ├── listening/                      # Estrategias de escucha y orden «saca la foto»
│   ├── media/                          # Recorte de la foto y pixelado de caras
│   ├── security/parent_pin.dart        # Reglas y hash del PIN, reto para adultos
│   └── diagnostics/                    # Traza de cada turno y pruebas de herramientas y con fotos
├── infrastructure/                     # Implementaciones con plugins
├── state/                              # Controladores Riverpod y raíz de composición
└── presentation/
    ├── screens/                        # Configuración del adulto, tutorial, PIN, descarga, niño, padres…
    └── widgets/                        # Personaje, fondos, ojo, oreja, burbujas, diagramas, ejemplos de fotos, PIN, edad, tarjetas de prueba
test/
├── fakes/fake_services.dart            # Dobles que implementan los contratos
├── core/                               # Filtro de seguridad, troceado, frases, instrucción, llamadas y licencia
├── application/                        # Conversación, escucha, pixelado, PIN y pruebas del diagnóstico
├── infrastructure/                     # Filtrado y elección de las voces sin conexión
├── presentation/                       # Diagramas con su SVG, y fondos y aspectos del personaje que se dibujan
└── state/                              # Experiencia, ajustes y bloqueo por PIN
tool/coverage_report.dart               # Informe de cobertura en Markdown para el CI
tool/turn_log_report.dart               # Turnos de un log de flutter run en una tabla CSV
.github/workflows/ci.yml                # Integración continua
```

## 4. Requisitos

| Herramienta | Versión |
|---|---|
| Flutter | 3.50 o superior (Material se usa desde el paquete `material_ui`) |
| Dart SDK | 3.14 o superior |
| Android SDK | API 30 o superior, con *Command-line Tools* |
| Android NDK | 28.2.13676358 (instalar desde *SDK Manager → SDK Tools → NDK (Side by side)*) |
| JDK | 17 o superior; basta el que incluye Android Studio |

El proyecto usa Gradle 9.5.0, Android Gradle Plugin 9.3.1 y Kotlin 2.4.20, las versiones de la plantilla de Flutter 3.50.

En Windows hay que activar el **modo de desarrollador** (necesario para los plugins) y evitar rutas con espacios o caracteres no ASCII (`º`, `ñ`, tildes), que hacen fallar a Gradle.

**Dispositivo:** Android 11 (API 30) o superior, arquitectura arm64, 6 GB de RAM o más recomendados y unos 3 GB libres. El emulador x86 no sirve, porque el motor solo existe para arm64.

## 5. Instalación y ejecución

```bash
flutter pub get
flutter devices                       # identificador del móvil
flutter run --release -d <identificador>
```

El móvil se puede conectar por cable (depuración USB) o por Wi-Fi (*Depuración inalámbrica*, con `adb pair` la primera vez y `adb connect` después).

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

- **Filtro de seguridad:** los mismos casos en español y en inglés: invitaciones, frases prudentes, garantías, negaciones en otra cláusula, fluidos corporales, temas no aptos y ofrecimientos de dibujos.
- **Instrucción de sistema:** nivel de vocabulario por edad, reglas comunes, dibujos y respuesta fija ante contenido no apto en cada idioma.
- **Llamadas a herramientas:** el texto de la llamada no se cuela en la respuesta, ni en JSON ni con la sintaxis propia de Gemma, con cualquier tamaño de fragmento; en el segundo caso se avisa del tema para enseñar el diagrama.
- **Pruebas del diagnóstico:** cálculo de aciertos, conversaciones nuevas, fallos y tablas de las pruebas de herramientas y con fotos.
- **PIN de padres:** reglas del PIN, hash, bloqueo tras 5 fallos y reto para recuperarlo.
- **Recursos:** cada diagrama y cada ejemplo de foto del tutorial tiene su dibujo y su SVG, y la licencia de Nunito está declarada como asset; los ejemplos de foto se dibujan con sus etiquetas en el hueco del tutorial.
- **Preparación de la foto:** recorte del cuadrado central, giro según el EXIF de la cámara y error claro si la imagen no se puede leer; el pixelado tapa la cara y deja intacto el resto.
- **Troceado:** primer fragmento temprano, frases completas, frases bloqueadas y frases con letras de otro alfabeto.
- **Servicio de conversación:** envío y reenvío de la foto, foto procesada al hacerla (sin repetirla, sin que la oreja la corte y cancelada por una foto nueva), conversación nueva con resumen, alternativa prudente, recuperación tras un fallo y preguntas por audio.
- **Estrategias de escucha:** paso al audio cuando el reconocedor local no devuelve texto, pulsación corta y vuelta al reconocedor en una sesión nueva.
- **Controlador:** respuesta por fragmentos, interrupciones, escucha por texto y por audio, pulsación corta, cancelación, borrado del historial, cambio de voz al momento y apertura de la cámara cuando el modelo pide la foto (`take_photo`).
- **Voces:** solo se ofrecen voces locales del idioma (ni de red ni sin descargar), primero las de la región exacta y de mejor calidad, en un orden estable; si la voz elegida se desinstala se usa la mejor.
- **Ajustes:** edad, tutorial, voz y aspecto del personaje se guardan entre sesiones; se puede volver a la voz automática y un aspecto guardado desconocido vuelve al de por defecto.
- **Aspecto:** cada fondo, color y antena se dibuja sin errores.
- **Log de turnos:** un turno largo se parte en líneas cortas solo ASCII que se vuelven a juntar igual, aunque haya otras líneas en medio; un turno incompleto se descarta y la instrucción larga se recorta.
- **Conversación:** al cambiar de edad o de idioma no se arrastran las respuestas anteriores; sin foto, el resumen no habla de «la misma foto».

Antes de subir cambios, `dart analyze` debe terminar sin avisos; el formato es el de `dart format` con 120 columnas (fijado en `analysis_options.yaml`).

Si el proyecto está en una ruta con caracteres no ASCII (por ejemplo, «ñ»), `flutter analyze` falla; usa `dart analyze`.

Mientras se trabaja en algo concreto se puede ejecutar un solo archivo (`flutter test test/core/safety_guard_test.dart`) o los tests cuyo nombre contenga un texto (`flutter test --name "voz"`). Antes de cada commit se ejecutan todos: un cambio en un contrato o en un doble puede romper tests de otras partes.

### Integración continua

En cada push a `main` y en cada PR hacia `main`, GitHub Actions (`.github/workflows/ci.yml`) comprueba, en este orden, que las traducciones generadas están al día (`flutter gen-l10n`), el formato (`dart format`), el análisis (`flutter analyze`) y todos los tests con cobertura (`flutter test --coverage`). Un push nuevo a la misma rama cancela la ejecución anterior. El CI usa una versión fija de Flutter (la de `flutter-version` en el workflow), la misma que en local: `flutter gen-l10n` genera código algo distinto en cada versión. Al actualizar Flutter hay que cambiarla también allí.

La cobertura la resume `tool/coverage_report.dart` sin servicios externos: total, cobertura por capa, archivos cambiados en la PR y tabla completa. El informe aparece en el resumen del workflow y como un único comentario en la PR, que se actualiza en cada push; `lcov.info` queda 14 días como artefacto.

Para verlo en local:

```bash
flutter test --coverage
dart run tool/coverage_report.dart [archivos de lib cambiados…]
```

La cobertura es alta en la lógica (`core`, `application`, `state`), que se prueba con dobles, y baja en `infrastructure` y `presentation`: los adaptadores dependen de plugins del móvil y las pantallas se validan en el dispositivo (pruebas funcionales, ver `EVALUACION.md`). `flutter test --coverage` solo mide los archivos que algún test carga; el informe lista aparte los demás para que no inflen el total.

## 7. Configuración de Android

- `minSdk = 30` (LiteRT-LM no carga en API 29) y solo `arm64-v8a`.
- Identificador `es.ull.comundo`.
- Permisos: `INTERNET` y `ACCESS_NETWORK_STATE` (descarga inicial), `CAMERA`, `RECORD_AUDIO`, `POST_NOTIFICATIONS`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC`, `RUN_USER_INITIATED_JOBS` y `WAKE_LOCK`.
- `allowBackup="false"` y reglas de extracción de datos que excluyen todo de las copias de seguridad.
- Canal nativo `co_mundo/asr` (`MainActivity.kt`): comprueba si el reconocimiento de voz puede hacerse en el dispositivo y pide la descarga del paquete de idioma (Android 13+).

## 8. Privacidad

- Inferencia, síntesis y reconocimiento de voz se hacen en el dispositivo. Ninguna foto, audio ni conversación sale del móvil.
- La voz del personaje es siempre una voz instalada: la zona de padres solo ofrece voces que no necesitan red, y la elección automática descarta también las de red, así que el texto que dice el personaje no sale del móvil.
- **Conexiones medidas con PCAPdroid** (solo Co-Mundo, uso normal con foto y pregunta): además de la descarga inicial del modelo, la app abre una única conexión, a `firebaselogging.googleapis.com` (≈1,8 KB enviados). La hace la librería de detección de caras (ML Kit), que envía estadísticas de uso anónimas: dispositivo, versión de la app, latencias y tamaño de la entrada, nunca la imagen ([qué datos recoge ML Kit](https://developers.google.com/ml-kit/android-data-disclosure)). Google no ofrece una opción para desactivarlo. En modo avión todo funciona igual y no aparece ninguna conexión.
- El reconocimiento de voz se usa solo si es local. `speech_to_text`, sin reconocedor local, recurriría al del sistema, que puede enviar la voz a un servidor; por eso ninguna escucha (ni la de la oreja ni la de «saca la foto») empieza si el idioma no tiene reconocedor local. En ese caso, el audio va directamente al modelo, también en el dispositivo.
- **Caras pixeladas:** nada más hacer la foto, un detector de caras (ML Kit, con modelos de MediaPipe; la detección es local, aunque la librería envía estadísticas de uso, ver arriba) localiza las caras y las pixela. La foto original se descarta: solo la versión pixelada llega al modelo, a la pantalla y a los recuerdos. Es una protección más, no una garantía, porque el detector puede no ver caras de perfil, muy pequeñas o tapadas. El diagnóstico indica cuántas caras se ocultaron en cada foto.
- Fotos y audios se mantienen en memoria; los ficheros temporales se borran al momento y se purgan al arrancar.
- La conversación se olvida si la app pasa más de 2 minutos en segundo plano.
- «Guardar recuerdos» está desactivado por defecto y, si se activa, los datos quedan en el almacenamiento privado de la app, fuera de las copias de seguridad.

## 9. Convenciones

- Identificadores de código en inglés; comentarios y documentación en español. Los textos de la interfaz están en `lib/l10n/*.arb`, nunca escritos en el código; los textos técnicos del diagnóstico (estado del modelo, la voz y el reconocedor) van en inglés.
- Nombres descriptivos; las variables de una letra solo se admiten como índice de bucle.
- Toda la API pública lleva comentarios de documentación (`///`), y el analizador lo exige (`public_member_api_docs`).
- Ningún archivo fuera de `infrastructure/` importa plugins del dispositivo. Las únicas excepciones son la raíz de composición (`state/providers.dart`) y `main.dart`, que necesitan `shared_preferences` para crear las implementaciones.
- Los dobles de test implementan los contratos; no heredan de las clases reales.
- Cada archivo `.dart` (salvo el código generado de `lib/l10n/`) empieza con la cabecera del proyecto como comentario normal (`//`): universidad, asignatura, proyecto, autores, fecha en que se creó el archivo, versión y descripción. Después viene su documentación de librería con `///`. Se usa `//` y no `/** */` porque Effective Dart reserva `///` para la documentación y desaconseja los comentarios de bloque (regla `slash_for_doc_comments`).
- **Versión.** La app sigue el versionado semántico MAYOR.MENOR.PARCHE: MAYOR cambia con cambios incompatibles (por ejemplo, otro modelo o datos guardados que dejan de servir), MENOR con funciones nuevas y PARCHE con correcciones. La versión vive en `pubspec.yaml` (`version: 1.0.0+3`, donde lo que va tras `+` es el número de compilación de Android) y es la misma que la de «Versión» en las cabeceras: al cambiarla hay que actualizar las dos.

## 10. Licencia

Código bajo licencia MIT (ver `LICENSE`).

La fuente Nunito (Copyright 2014 The Nunito Project Authors) se distribuye bajo la SIL Open Font License 1.1. Su texto está en `assets/fonts/OFL.txt`, que va dentro del APK como asset y se añade al registro de licencias de Flutter en `main.dart`, como exige la licencia al redistribuir la fuente.
