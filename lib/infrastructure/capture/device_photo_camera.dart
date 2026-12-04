// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Implementación de [PhotoCamera] con el plugin `camera`.

/// Implementación de [PhotoCamera] con el plugin `camera`.
library;

import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../domain/models/permission_outcome.dart';
import '../../domain/ports/photo_camera.dart';
import 'permission_requester.dart';
import 'temporary_files.dart';

/// Cámara trasera del móvil.
///
/// Privacidad: la foto se lee en memoria y el fichero temporal que crea el
/// plugin se borra en el acto.
class DevicePhotoCamera implements PhotoCamera {
  CameraController? _controller;

  @override
  bool get isReady => _controller?.value.isInitialized ?? false;

  @override
  Future<PermissionOutcome> ensurePermission() => PermissionRequester.ensure(Permission.camera);

  @override
  Future<void> open() async {
    if (isReady) return;
    final availableCameraList = await availableCameras();
    if (availableCameraList.isEmpty) throw StateError('El dispositivo no tiene cámara');
    final backCamera = availableCameraList.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.back,
      orElse: () => availableCameraList.first,
    );
    final controller = CameraController(
      backCamera,
      // Alta resolución: el modelo recorta y reduce, pero así los objetos pequeños se ven nítidos.
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    await controller.initialize();
    try {
      await controller.setFlashMode(FlashMode.off);
    } on CameraException catch (error) {
      debugPrint('Flash: ${error.description}');
    }
    _controller = controller;
  }

  @override
  Widget? buildPreview() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return null;
    final previewSize = controller.value.previewSize;
    return FittedBox(
      fit: BoxFit.cover,
      // El tamaño de la vista previa viene en horizontal; en vertical se invierte.
      child: SizedBox(
        width: previewSize?.height ?? 1,
        height: previewSize?.width ?? 1,
        child: CameraPreview(controller),
      ),
    );
  }

  @override
  Future<Uint8List> takePhoto() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) throw StateError('La cámara está cerrada');
    final photoFile = await controller.takePicture();
    final photoBytes = await photoFile.readAsBytes();
    unawaited(TemporaryFiles.deleteQuietly(photoFile.path));
    return photoBytes;
  }

  @override
  Future<void> close() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }

  @override
  Future<void> purgeTemporaryFiles() => TemporaryFiles.purgeCaptures();

  @override
  Future<void> dispose() => close();
}
