import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme.dart';
import '../state/buddy_controller.dart';
import '../state/diagnostics.dart';
import '../state/providers.dart';

/// Diagnóstico para el adulto: qué oyó el sistema, qué recibió el modelo, qué
/// respondió, qué se dijo de verdad y cuánto tardó cada paso. Solo en memoria.
class DiagnosticsScreen extends ConsumerStatefulWidget {
  const DiagnosticsScreen({super.key});

  @override
  ConsumerState<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends ConsumerState<DiagnosticsScreen> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final traces = ref.watch(diagnosticsProvider);
    final diag = ref.read(diagnosticsProvider.notifier);
    final voice = ref.read(voiceServiceProvider);
    final model = ref.read(modelServiceProvider);
    final buddy = ref.watch(buddyProvider);

    return Scaffold(
      backgroundColor: Palette.cream,
      appBar: AppBar(
        title: const Text('Diagnóstico', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [IconButton(onPressed: diag.clear, icon: const Icon(Icons.delete_outline_rounded))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Card(children: [
            _kv('Modelo', model.backendInfo),
            _kv('Voz', voice.voiceInfo),
            _kv('Oído', voice.asrInfo),
            _kv('Foto en el contexto', buddy.photo == null ? 'no hay foto' : 'sí'),
            _kv('Contexto ocupado', '${model.contextTokens ?? 0} tokens'),
            const Divider(),
            for (final e in diag.summary().entries) _kv(e.key, e.value),
          ]),
          const SizedBox(height: 12),
          _Card(children: [
            const Text('Probar con texto (mismo camino que la voz)', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  decoration: const InputDecoration(hintText: '¿Qué es esto?', border: OutlineInputBorder()),
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: _send, child: const Icon(Icons.send_rounded)),
            ]),
            if (buddy.answer.isNotEmpty || buddy.line.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(buddy.answer.isNotEmpty ? buddy.answer : buddy.line, style: const TextStyle(fontSize: 16)),
            ],
          ]),
          const SizedBox(height: 12),
          if (traces.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Aún no hay turnos. Haz una foto o pregunta algo.', textAlign: TextAlign.center),
            ),
          for (final t in traces) _TraceTile(t),
          const SizedBox(height: 16),
          const Text(
            'Estos datos viven solo en la memoria del móvil y se borran al cerrar la app.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }

  void _send() {
    final t = _text.text;
    _text.clear();
    FocusScope.of(context).unfocus();
    ref.read(buddyProvider.notifier).askTyped(t);
  }

  static Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 150, child: Text(k, style: const TextStyle(fontWeight: FontWeight.w700))),
          Expanded(child: Text(v)),
        ]),
      );
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );
}

class _TraceTile extends StatelessWidget {
  const _TraceTile(this.t);
  final TurnTrace t;

  @override
  Widget build(BuildContext context) {
    final time = '${t.start.hour.toString().padLeft(2, '0')}:${t.start.minute.toString().padLeft(2, '0')}:'
        '${t.start.second.toString().padLeft(2, '0')}';
    return Card(
      color: Colors.white,
      child: ExpansionTile(
        title: Text('$time · ${t.kind} · ${t.outcome}', style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(
          'reacción ${t.ms(t.fillerMs)} · 1.ª palabra ${t.ms(t.firstAnswerSoundMs)} · total ${t.ms(t.totalMs)}',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DiagnosticsScreenState._kv('Oído por', t.asr),
          _DiagnosticsScreenState._kv('Texto listo', t.ms(t.transcriptMs)),
          _DiagnosticsScreenState._kv('Primer token', t.ms(t.firstTokenMs)),
          _DiagnosticsScreenState._kv('Lo que oyó', t.transcript.isEmpty ? '–' : '«${t.transcript}»'),
          _DiagnosticsScreenState._kv('Foto enviada', t.imageSent ? 'sí' : 'no'),
          _DiagnosticsScreenState._kv('Conversación nueva', t.newConversation ? 'sí' : 'no'),
          _DiagnosticsScreenState._kv('Contexto antes', '${t.contextTokens ?? '–'} tokens'),
          _DiagnosticsScreenState._kv('Prompt al modelo', t.prompt),
          _DiagnosticsScreenState._kv('Respuesta del modelo', t.raw),
          _DiagnosticsScreenState._kv('Dicho al niño', t.spoken),
          if (t.blocked.isNotEmpty) _DiagnosticsScreenState._kv('Bloqueado', t.blocked.join('\n')),
        ],
      ),
    );
  }
}
