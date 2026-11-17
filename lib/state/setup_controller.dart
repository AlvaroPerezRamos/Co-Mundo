import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/constants.dart';
import 'providers.dart';

enum SetupStage { checking, needsDownload, downloading, failed, ready }

class SetupState {
  const SetupState(this.stage, {this.percent = 0, this.message, this.tier, this.onWifi = false});
  final SetupStage stage;
  final int percent;
  final String? message;
  final VisionTier? tier; // elegido automáticamente según la RAM
  final bool onWifi;

  int get totalBytes => (tier?.sizeBytes ?? 0) + SttConfig.sizeBytes;

  SetupState copyWith({SetupStage? stage, int? percent, String? message, bool? onWifi}) => SetupState(
        stage ?? this.stage,
        percent: percent ?? this.percent,
        message: message,
        tier: tier,
        onWifi: onWifi ?? this.onWifi,
      );
}

/// Primera ejecución: comprueba y descarga los modelos.
///
/// Con Wi-Fi la descarga empieza sola: el adulto no tiene que decidir nada.
/// Con datos móviles se espera a que pulse el botón (o a que llegue el Wi-Fi).
class SetupController extends Notifier<SetupState> {
  CancelToken? _cancel;
  StreamSubscription<List<ConnectivityResult>>? _net;
  bool _userCancelled = false;

  @override
  SetupState build() {
    ref.onDispose(() => _net?.cancel());
    Future.microtask(check);
    return const SetupState(SetupStage.checking);
  }

  static bool _isWifi(List<ConnectivityResult> r) =>
      r.contains(ConnectivityResult.wifi) || r.contains(ConnectivityResult.ethernet);

  Future<void> check() async {
    final model = ref.read(modelServiceProvider);
    try {
      await model.initialize();
      if (await model.isInstalled()) {
        state = const SetupState(SetupStage.ready);
        return;
      }
    } catch (e) {
      debugPrint('check: $e');
    }
    final tier = await model.plannedTier();
    var wifi = false;
    try {
      wifi = _isWifi(await Connectivity().checkConnectivity());
    } catch (_) {}
    state = SetupState(SetupStage.needsDownload, tier: tier, onWifi: wifi);
    if (wifi) {
      unawaited(download());
    } else {
      // En cuanto aparezca el Wi-Fi, empieza sola.
      _net ??= Connectivity().onConnectivityChanged.listen((r) {
        final w = _isWifi(r);
        state = state.copyWith(onWifi: w, message: state.message);
        if (w && !_userCancelled && (state.stage == SetupStage.needsDownload || state.stage == SetupStage.failed)) {
          unawaited(download());
        }
      });
    }
  }

  Future<void> download() async {
    if (state.stage == SetupStage.downloading) return;
    _userCancelled = false;
    _cancel = CancelToken();
    state = state.copyWith(stage: SetupStage.downloading, percent: 0);
    // Notificación de progreso (Android 13+): permite descargar en primer plano.
    try {
      await Permission.notification.request();
    } catch (_) {}
    try {
      await ref.read(modelServiceProvider).download(
            cancelToken: _cancel,
            onProgress: (p) => state = state.copyWith(stage: SetupStage.downloading, percent: p),
          );
      state = state.copyWith(stage: SetupStage.ready, percent: 100);
    } catch (e) {
      final cancelled = CancelToken.isCancel(e);
      debugPrint('download: $e');
      state = state.copyWith(
        stage: cancelled ? SetupStage.needsDownload : SetupStage.failed,
        message: cancelled
            ? null
            : 'No se pudo completar la descarga. Se reintentará sola al volver el Wi-Fi '
                '(continúa donde se quedó). Comprueba que hay unos 3 GB libres.',
      );
    } finally {
      _cancel = null;
    }
  }

  void cancel() {
    _userCancelled = true;
    _cancel?.cancel('Cancelado por el adulto');
  }

  /// Desde la zona de padres: borrar los modelos y volver a la pantalla de descarga.
  Future<void> uninstall() async {
    await ref.read(modelServiceProvider).uninstall();
    _userCancelled = true; // no volver a descargar sin que lo pidan
    final tier = await ref.read(modelServiceProvider).plannedTier();
    state = SetupState(SetupStage.needsDownload, tier: tier);
  }
}

final setupProvider = NotifierProvider<SetupController, SetupState>(SetupController.new);
