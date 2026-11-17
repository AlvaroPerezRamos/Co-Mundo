/// Primera ejecución: comprobación y descarga del modelo.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/ports/language_model.dart';
import 'providers.dart';

/// Etapas de la preparación del modelo.
enum SetupStage {
  /// Comprobando si el modelo ya está instalado.
  checking,

  /// Falta el modelo y se espera a que haya Wi-Fi o a que el adulto pulse el botón.
  needsDownload,

  /// Descargando.
  downloading,

  /// La descarga ha fallado.
  failed,

  /// El modelo está listo.
  ready,
}

/// Estado de la preparación del modelo.
final class SetupState {
  /// Crea el estado.
  const SetupState(this.stage, {this.percent = 0, this.errorMessage, this.onWifi = false});

  /// Etapa actual.
  final SetupStage stage;

  /// Porcentaje descargado (0–100).
  final int percent;

  /// Mensaje para el adulto si la descarga ha fallado.
  final String? errorMessage;

  /// Si hay Wi-Fi ahora mismo.
  final bool onWifi;

  /// Copia con los campos indicados cambiados. El mensaje de error se borra
  /// salvo que se indique otro.
  SetupState copyWith({SetupStage? stage, int? percent, String? errorMessage, bool? onWifi}) => SetupState(
    stage ?? this.stage,
    percent: percent ?? this.percent,
    errorMessage: errorMessage,
    onWifi: onWifi ?? this.onWifi,
  );
}

/// Comprueba y descarga el modelo.
///
/// Con Wi-Fi la descarga empieza sola. Con datos móviles espera a que el
/// adulto pulse el botón o a que aparezca el Wi-Fi.
class SetupController extends Notifier<SetupState> {
  StreamSubscription<bool>? _wifiSubscription;
  bool _adultCancelled = false;

  @override
  SetupState build() {
    ref.onDispose(() => _wifiSubscription?.cancel());
    Future.microtask(checkInstallation);
    return const SetupState(SetupStage.checking);
  }

  /// Comprueba si el modelo está instalado y, si no, prepara la descarga.
  Future<void> checkInstallation() async {
    final languageModel = ref.read(languageModelProvider);
    try {
      if (await languageModel.isInstalled()) {
        state = const SetupState(SetupStage.ready);
        return;
      }
    } catch (error) {
      debugPrint('Comprobación del modelo: $error');
    }

    final networkStatus = ref.read(networkStatusProvider);
    var onWifi = false;
    try {
      onWifi = await networkStatus.isOnWifi();
    } catch (error) {
      debugPrint('Estado de la red: $error');
    }
    state = SetupState(SetupStage.needsDownload, onWifi: onWifi);
    if (onWifi) {
      unawaited(download());
      return;
    }
    _wifiSubscription ??= networkStatus.wifiChanges.listen((wifiAvailable) {
      state = state.copyWith(onWifi: wifiAvailable, errorMessage: state.errorMessage);
      final waitingForDownload = state.stage == SetupStage.needsDownload || state.stage == SetupStage.failed;
      if (wifiAvailable && !_adultCancelled && waitingForDownload) unawaited(download());
    });
  }

  /// Descarga el modelo.
  Future<void> download() async {
    if (state.stage == SetupStage.downloading) return;
    _adultCancelled = false;
    state = state.copyWith(stage: SetupStage.downloading, percent: 0);
    try {
      await ref
          .read(languageModelProvider)
          .download(
            onProgress: (percent) => state = state.copyWith(stage: SetupStage.downloading, percent: percent),
          );
      state = state.copyWith(stage: SetupStage.ready, percent: 100);
    } on ModelDownloadCancelledException {
      state = state.copyWith(stage: SetupStage.needsDownload);
    } catch (error) {
      debugPrint('Descarga del modelo: $error');
      state = state.copyWith(
        stage: SetupStage.failed,
        errorMessage:
            'No se pudo completar la descarga. Se reintentará sola al volver el Wi-Fi y '
            'continuará donde se quedó. Comprueba que hay unos 3 GB libres.',
      );
    }
  }

  /// Cancela la descarga en curso.
  void cancelDownload() {
    _adultCancelled = true;
    ref.read(languageModelProvider).cancelDownload();
  }

  /// Borra el modelo y vuelve a la pantalla de descarga (desde la zona de padres).
  Future<void> uninstallModel() async {
    await ref.read(languageModelProvider).uninstall();
    // No se vuelve a descargar solo: el adulto lo ha borrado a propósito.
    _adultCancelled = true;
    state = const SetupState(SetupStage.needsDownload);
  }
}

/// Estado de la preparación del modelo.
final setupProvider = NotifierProvider<SetupController, SetupState>(SetupController.new);
