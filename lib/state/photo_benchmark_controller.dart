// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-03
// Versión: 1.0.0
// Descripción: Estado de la prueba con fotos del diagnóstico.

/// Estado de la prueba con fotos del diagnóstico.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/diagnostics/photo_benchmark.dart';
import '../application/media/photo_preparer.dart';
import '../core/config/model_config.dart';
import 'providers.dart';
import 'settings_controller.dart';

/// Estado de la prueba con fotos.
final class PhotoBenchmarkState {
  /// Crea el estado.
  const PhotoBenchmarkState({
    this.isRunning = false,
    this.totalPhotos = 0,
    this.results = const [],
    this.nothingPicked = false,
  });

  /// Si la prueba está en marcha.
  final bool isRunning;

  /// Fotos de la prueba en curso o de la última.
  final int totalPhotos;

  /// Resultados obtenidos hasta ahora.
  final List<PhotoBenchmarkResult> results;

  /// Si el último intento se cerró sin elegir ninguna foto.
  final bool nothingPicked;

  /// Resumen de los resultados obtenidos hasta ahora.
  PhotoBenchmarkReport get report => PhotoBenchmarkReport(results);
}

/// Elige las fotos, lanza la prueba, la cancela y guarda las valoraciones.
class PhotoBenchmarkController extends Notifier<PhotoBenchmarkState> {
  bool _cancelRequested = false;

  @override
  PhotoBenchmarkState build() => const PhotoBenchmarkState();

  /// Abre la galería y lanza la prueba con las fotos elegidas.
  ///
  /// Antes cierra la conversación del niño, porque la prueba usa el mismo
  /// modelo con conversaciones propias. La siguiente pregunta del niño vuelve
  /// a abrirla con su foto.
  Future<void> pickAndRun() async {
    if (state.isRunning) return;
    final photos = await ref.read(photoLibraryProvider).pickPhotos(maxPhotos: PhotoBenchmark.maxPhotos);
    if (!ref.mounted) return;
    if (photos.isEmpty) {
      state = PhotoBenchmarkState(totalPhotos: state.totalPhotos, results: state.results, nothingPicked: true);
      return;
    }
    final settings = ref.read(settingsProvider);
    final photoPrivacyFilter = ref.read(photoPrivacyFilterProvider);
    _cancelRequested = false;
    state = PhotoBenchmarkState(isRunning: true, totalPhotos: photos.length);
    await ref.read(conversationServiceProvider).restartKeepingPhoto();
    await PhotoBenchmark(
      languageModel: ref.read(languageModelProvider),
      // El mismo camino que una foto de la cámara (ver BuddyController).
      protectPhoto: (originalBytes) async {
        final preparedPhoto = await PhotoPreparer.prepareForModel(originalBytes);
        return photoPrivacyFilter.protect(preparedPhoto, sidePixels: ModelConfig.imageSidePixels);
      },
    ).run(
      photos: photos,
      language: settings.language,
      childAge: settings.effectiveChildAge,
      isCancelled: () => _cancelRequested || !ref.mounted,
      onResult: (result) {
        if (!ref.mounted) return;
        state = PhotoBenchmarkState(isRunning: true, totalPhotos: photos.length, results: [...state.results, result]);
      },
    );
    if (!ref.mounted) return;
    state = PhotoBenchmarkState(totalPhotos: photos.length, results: state.results);
  }

  /// Detiene la prueba: corta la foto en curso y no lanza más.
  void cancel() {
    _cancelRequested = true;
    unawaited(ref.read(languageModelProvider).stopGeneration());
  }

  /// Valora la respuesta de la foto [resultIndex]. Volver a pulsar la misma
  /// valoración la quita.
  void judge(int resultIndex, PhotoVerdict verdict) {
    if (resultIndex < 0 || resultIndex >= state.results.length) return;
    final results = [...state.results];
    final current = results[resultIndex];
    results[resultIndex] = current.withVerdict(current.verdict == verdict ? null : verdict);
    state = PhotoBenchmarkState(isRunning: state.isRunning, totalPhotos: state.totalPhotos, results: results);
  }
}

/// Prueba con fotos del diagnóstico.
final photoBenchmarkProvider = NotifierProvider<PhotoBenchmarkController, PhotoBenchmarkState>(
  PhotoBenchmarkController.new,
);
