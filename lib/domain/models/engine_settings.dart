// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-01
// Versión: 1.0.0
// Descripción: Configuración del motor que ejecuta el modelo en el móvil.

/// Configuración del motor que ejecuta el modelo en el móvil.
library;

/// Unidad de cálculo del móvil donde se ejecuta una parte del modelo.
enum ComputeUnit {
  /// Procesador principal.
  cpu('CPU'),

  /// Procesador gráfico.
  gpu('GPU');

  const ComputeUnit(this.label);

  /// Nombre técnico, igual en todos los idiomas.
  final String label;
}

/// Dónde y cómo se ejecuta el modelo.
///
/// Cada móvil rinde distinto: en unos la GPU es mucho más rápida y en otros
/// es más lenta que la CPU o produce texto corrupto. Por eso es configurable
/// desde el diagnóstico y se puede medir cada combinación.
final class EngineSettings {
  /// Crea una configuración.
  ///
  /// Por defecto el texto va en la CPU: en el móvil de pruebas (Snapdragon con
  /// GPU Adreno) generaba unas 20 veces más rápido que en la GPU, que además
  /// corrompía el texto con precisión media. La foto va en la CPU, como en la
  /// librería, a la espera de medir la GPU.
  const EngineSettings({
    this.textUnit = ComputeUnit.cpu,
    this.fullPrecision = false,
    this.visionUnit = ComputeUnit.cpu,
  });

  /// Dónde se genera el texto (la parte que más tiempo pasa trabajando).
  final ComputeUnit textUnit;

  /// Si la GPU calcula el texto con precisión completa (32 bits) en vez de
  /// media (16 bits).
  ///
  /// Con Gemma 4 en GPU Adreno, la precisión media puede corromper el texto
  /// (palabras partidas o letras de otros alfabetos). La completa lo evita a
  /// cambio de más memoria y de un procesado inicial más lento. En CPU no
  /// tiene efecto.
  final bool fullPrecision;

  /// Dónde se procesa la foto.
  final ComputeUnit visionUnit;

  /// Etiqueta técnica del motor del texto, igual en todos los idiomas:
  /// «CPU», «GPU fp16» o «GPU fp32».
  String get textEngineLabel =>
      textUnit == ComputeUnit.gpu ? '${textUnit.label} ${fullPrecision ? 'fp32' : 'fp16'}' : textUnit.label;

  /// Copia con los campos indicados cambiados.
  EngineSettings copyWith({ComputeUnit? textUnit, bool? fullPrecision, ComputeUnit? visionUnit}) => EngineSettings(
    textUnit: textUnit ?? this.textUnit,
    fullPrecision: fullPrecision ?? this.fullPrecision,
    visionUnit: visionUnit ?? this.visionUnit,
  );

  @override
  bool operator ==(Object other) =>
      other is EngineSettings &&
      other.textUnit == textUnit &&
      other.fullPrecision == fullPrecision &&
      other.visionUnit == visionUnit;

  @override
  int get hashCode => Object.hash(textUnit, fullPrecision, visionUnit);
}
