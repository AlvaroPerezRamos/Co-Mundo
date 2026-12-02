/// Temas de los diagramas que el personaje puede enseñar.
library;

/// Diagrama de la biblioteca cerrada de la app.
///
/// El modelo no dibuja ni inventa imágenes: solo elige uno de estos temas con
/// la herramienta `show_diagram`, y la app muestra el dibujo correspondiente.
/// Así cualquier elección del modelo se puede validar contra esta lista.
enum DiagramTopic {
  /// Raíz, tallo, hojas y flor.
  plantParts('plant_parts'),

  /// Evaporación, nubes, lluvia y ríos.
  waterCycle('water_cycle'),

  /// Cabeza, tórax, abdomen, seis patas y antenas.
  insectParts('insect_parts'),

  /// Huevo, oruga, crisálida y mariposa.
  butterflyLifeCycle('butterfly_life_cycle'),

  /// Pico, alas, plumas y patas.
  birdParts('bird_parts'),

  /// La Tierra gira y el Sol ilumina la mitad que mira hacia él.
  dayAndNight('day_and_night');

  const DiagramTopic(this.toolId);

  /// Identificador que usa el modelo en la herramienta (en inglés y sin espacios).
  final String toolId;

  /// Devuelve el tema con el identificador [toolId], o `null` si el modelo
  /// ha pedido uno que no existe.
  static DiagramTopic? fromToolId(Object? toolId) {
    for (final topic in values) {
      if (topic.toolId == toolId) return topic;
    }
    return null;
  }
}
