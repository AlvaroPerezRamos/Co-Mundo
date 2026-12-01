/// Configuración del motor que ejecuta el modelo en el móvil.
library;

/// Unidad de cálculo del móvil donde se ejecuta una parte del modelo.
enum ComputeUnit {
  /// Procesador principal.
  cpu('CPU'),

  /// Procesador gráfico.
  gpu('GPU');

  const ComputeUnit(this.label);

  /// Nombre visible en el diagnóstico.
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

  /// Resumen legible, por ejemplo «texto GPU fp32 · foto CPU».
  String get label {
    final precision = textUnit == ComputeUnit.gpu ? (fullPrecision ? ' fp32' : ' fp16') : '';
    return 'texto ${textUnit.label}$precision · foto ${visionUnit.label}';
  }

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
