import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Traza de un turno, para comprobar en el móvil qué recibe y produce cada
/// pieza. Solo en memoria (se pierde al cerrar la app); nunca se guarda.
class TurnTrace {
  TurnTrace({required this.kind, required this.asr});

  final String kind; // 'foto', 'voz', 'texto'
  final String asr; // quién transcribió: 'local', 'whisper', '-'
  final DateTime start = DateTime.now(); // el niño suelta la oreja / se hace la foto
  final Stopwatch _sw = Stopwatch()..start();

  int? fillerMs; // primer sonido de reacción («¡Mmm!»)
  int? transcriptMs;
  String transcript = '';
  String prompt = '';
  bool imageSent = false;
  bool newConversation = false;
  int? contextTokens;
  int? firstTokenMs;
  int? firstAnswerSoundMs;
  int? totalMs;
  String raw = '';
  String spoken = '';
  List<String> blocked = [];
  String outcome = 'en curso'; // ok, interrumpido, error: …, no oído

  int get now => _sw.elapsedMilliseconds;

  String ms(int? v) => v == null ? '–' : '${(v / 1000).toStringAsFixed(2)} s';
}

class Diagnostics extends Notifier<List<TurnTrace>> {
  static const _max = 30;

  @override
  List<TurnTrace> build() => const [];

  TurnTrace begin({required String kind, required String asr}) {
    final t = TurnTrace(kind: kind, asr: asr);
    final list = [t, ...state];
    state = list.length > _max ? list.sublist(0, _max) : list;
    return t;
  }

  /// Notifica cambios en una traza ya registrada.
  void touch() => state = [...state];

  void clear() => state = const [];

  /// Resumen de latencias de los turnos completados.
  Map<String, String> summary() {
    final done = state.where((t) => t.totalMs != null && t.kind != 'foto').toList();
    String med(Iterable<int?> xs) {
      final v = xs.whereType<int>().toList()..sort();
      if (v.isEmpty) return '–';
      return '${(v[v.length ~/ 2] / 1000).toStringAsFixed(2)} s';
    }

    return {
      'turnos': '${done.length}',
      'reacción (mediana)': med(done.map((t) => t.fillerMs)),
      'texto listo (mediana)': med(done.map((t) => t.transcriptMs)),
      'primer token (mediana)': med(done.map((t) => t.firstTokenMs)),
      'primera palabra de la respuesta (mediana)': med(done.map((t) => t.firstAnswerSoundMs)),
      'total (mediana)': med(done.map((t) => t.totalMs)),
    };
  }
}

final diagnosticsProvider = NotifierProvider<Diagnostics, List<TurnTrace>>(Diagnostics.new);

void diagLog(String m) => debugPrint('[diag] $m');
