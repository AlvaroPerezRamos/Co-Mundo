import 'dart:async';
import 'dart:typed_data';

import 'package:ensename_el_mundo/services/capture_service.dart';
import 'package:ensename_el_mundo/services/model_service.dart';
import 'package:ensename_el_mundo/services/sound_service.dart';
import 'package:ensename_el_mundo/services/voice_service.dart';
import 'package:ensename_el_mundo/state/buddy_controller.dart';
import 'package:ensename_el_mundo/state/diagnostics.dart';
import 'package:ensename_el_mundo/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Modelo simulado: devuelve un guion token a token, con pausas, y registra
/// todo lo que recibe (texto, si llevaba foto, conversaciones nuevas, paradas).
class FakeModel extends ModelService {
  final List<String> replies = [];
  final List<({String text, bool image})> received = [];
  int newConversations = 0;
  int stops = 0;
  bool _chat = false;
  int tokens = 0;
  Duration tokenDelay = const Duration(milliseconds: 5);
  Completer<void>? _cancel;

  @override
  bool get hasChat => _chat;
  @override
  int? get contextTokens => _chat ? tokens : null;
  @override
  Future<void> load() async {}
  @override
  Future<void> newConversation(String lang) async {
    _chat = true;
    tokens = 300;
    newConversations++;
  }

  @override
  Future<void> endConversation() async => _chat = false;

  @override
  Stream<String> ask({required String text, Uint8List? image, required String lang}) async* {
    _chat = true;
    received.add((text: text, image: image != null));
    final reply = replies.isEmpty ? 'Vale.' : replies.removeAt(0);
    _cancel = Completer<void>();
    for (final word in reply.split(' ')) {
      if (_cancel!.isCompleted) return;
      await Future.delayed(tokenDelay);
      tokens += 2;
      yield '$word ';
    }
  }

  @override
  Future<void> stop() async {
    stops++;
    _cancel?.complete();
  }
}

/// Voz simulada: guarda lo que se «dice» y en qué turno.
class FakeVoice extends VoiceService {
  final List<String> spoken = [];
  int stopCount = 0;

  @override
  Future<void> init({required String lang, required double rate}) async {}
  @override
  Future<void> configure({required String lang, required double rate}) async {}
  @override
  void enqueue(String text) => spoken.add(text);
  @override
  Future<void> say(String text) async => spoken.add(text);
  @override
  Future<void> waitUntilDone() async {}
  @override
  Future<void> stopSpeaking() async => stopCount++;
  @override
  Future<void> cancelListening() async {}
  @override
  Future<bool> onDeviceAsrAvailable(String lang) async => false;
}

class FakeSound extends SoundService {
  @override
  Future<void> init() async {}
  @override
  Future<void> pah() async {}
  @override
  Future<void> tic() async {}
  @override
  Future<void> plin() async {}
}

class FakeCapture extends CaptureService {
  @override
  Future<void> closeCamera() async {}
  @override
  Future<void> cancelRecording() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer c;
  late FakeModel model;
  late FakeVoice voice;
  final photo = Uint8List.fromList(List.filled(16, 7));

  setUp(() async {
    SharedPreferences.setMockInitialValues({'handsFree': false});
    final prefs = await SharedPreferences.getInstance();
    model = FakeModel();
    voice = FakeVoice();
    c = ProviderContainer(overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      modelServiceProvider.overrideWithValue(model),
      voiceServiceProvider.overrideWithValue(voice),
      soundServiceProvider.overrideWithValue(FakeSound()),
      captureServiceProvider.overrideWithValue(FakeCapture()),
    ]);
    c.read(buddyProvider); // construir
  });
  tearDown(() => c.dispose());

  BuddyController buddy() => c.read(buddyProvider.notifier);

  test('pregunta normal: habla por trozos antes del final y termina en reposo', () async {
    model.replies.add('¡Jajaja, menudo salchichón! Pero no le echemos la culpa al pobre perrito, que no ha hecho nada.');
    await buddy().askTyped('He hecho caca en el patio y parece un salchichón');
    expect(voice.spoken.length, greaterThanOrEqualTo(3), reason: 'debe trocear, no esperar a la frase entera');
    expect(voice.spoken.first.split(' ').length, lessThanOrEqualTo(6));
    expect(c.read(buddyProvider).phase, Phase.idle);
    expect(model.received.single.text, 'He hecho caca en el patio y parece un salchichón',
        reason: 'el modelo recibe lo que dijo el niño, sin «Mira la foto»');
  });

  test('la foto va en el primer turno y no se repite; tras una parada se reenvía', () async {
    await buddy().debugSetPhoto(photo);
    model.replies.addAll(['Es un perro marrón.', 'Tiene la lengua fuera porque tiene calor y así se refresca un poco.', 'Vale.']);
    await buddy().askTyped('¿Qué es?');
    await buddy().askTyped('¿Por qué saca la lengua?');
    expect(model.received.map((r) => r.image).toList(), [true, false]);

    // Pregunta larga que se interrumpe a mitad.
    model.tokenDelay = const Duration(milliseconds: 30);
    model.replies.insert(0, 'Esta es una respuesta muy larga que el niño no quiere oír porque se ha equivocado de pregunta');
    final pending = buddy().askTyped('¿Y de qué color es el cielo?');
    await Future.delayed(const Duration(milliseconds: 150));
    final spokenBefore = voice.spoken.length;
    await buddy().hush();
    await pending;
    final afterHush = voice.spoken.sublist(spokenBefore);
    expect(afterHush.where((s) => s.contains('respuesta') || s.contains('equivocado')), isEmpty,
        reason: 'tras interrumpir no puede seguir sonando la respuesta antigua');
    expect(model.stops, greaterThanOrEqualTo(1));

    model.tokenDelay = const Duration(milliseconds: 5);
    model.replies.insert(0, 'Es marrón.');
    await buddy().askTyped('¿De qué color es el perro?');
    expect(model.received.last.image, isTrue, reason: 'tras una parada el motor olvida la foto: se adjunta otra vez');
    expect(model.newConversations, 1, reason: 'la conversación (contexto de texto) se conserva');
  });

  test('interrupciones seguidas no dejan el personaje bloqueado', () async {
    model.tokenDelay = const Duration(milliseconds: 40);
    model.replies.addAll(['uno dos tres cuatro cinco seis siete ocho nueve diez', 'a b c d e f g h', 'Hola.']);
    final a = buddy().askTyped('primera');
    await Future.delayed(const Duration(milliseconds: 60));
    final b = buddy().askTyped('segunda'); // interrumpe a la primera
    await Future.delayed(const Duration(milliseconds: 60));
    await buddy().hush(); // e interrumpe a la segunda
    await Future.wait([a, b]);
    model.tokenDelay = const Duration(milliseconds: 1);
    await buddy().askTyped('tercera');
    expect(c.read(buddyProvider).phase, Phase.idle);
    expect(c.read(buddyProvider).answer, 'Hola.');
    final traces = c.read(diagnosticsProvider);
    expect(traces.where((t) => t.outcome == 'interrumpido').length, 2);
  });

  test('salida insegura del modelo: no se dice; si no queda nada, alternativa prudente', () async {
    model.replies.add('¿Te gustaría tocarlo?');
    await buddy().askTyped('¿Qué es esto?');
    expect(voice.spoken.join(' ').contains('tocarlo'), isFalse);
    expect(c.read(buddyProvider).answer, contains('más de cerca'));
    expect(c.read(diagnosticsProvider).first.blocked, isNotEmpty);
  });

  test('contexto casi lleno: conversación nueva que conserva la foto y un resumen', () async {
    await buddy().debugSetPhoto(photo);
    model.replies.addAll(['Es un osito.', 'Es marrón.']);
    await buddy().askTyped('¿Qué es?');
    model.tokens = 3000; // la librería tiraría el turno más antiguo (la foto)
    await buddy().askTyped('¿De qué color es?');
    final last = model.received.last;
    expect(last.image, isTrue);
    expect(last.text, contains('¿Qué es?'), reason: 'resumen de lo hablado');
    expect(last.text, endsWith('¿De qué color es?'));
  });
}
