# Evaluación heurística

**Autoría y alcance.** Evaluación hecha por Álvaro Pérez Ramos con apoyo de Claude (Anthropic) el 08.12.2026, sobre la versión de `main` con la instrucción v14, con las 10 heurísticas de Nielsen. Lo ideal son 3–5 evaluadores independientes; aquí hay uno, así que la lista de problemas no es exhaustiva. Los problemas P1–P14 son los del [recorrido cognitivo](recorrido_cognitivo.md), donde están su evidencia y su gravedad.

## Resumen

| #   | Heurística                                         | Valoración | Problemas          |
| --- | -------------------------------------------------- | ---------- | ------------------ |
| H1  | Visibilidad del estado del sistema                 | En parte   | P1, P11            |
| H2  | Relación entre el sistema y el mundo real          | Cumple     | P13                |
| H3  | Control y libertad del usuario                     | En parte   | P2                 |
| H4  | Consistencia y estándares                          | Cumple     | P6                 |
| H5  | Prevención de errores                              | En parte   | P1                 |
| H6  | Reconocer antes que recordar                       | En parte   | P6, P10            |
| H7  | Flexibilidad y eficiencia de uso                   | En parte   | P9, P14            |
| H8  | Estética y diseño minimalista                      | Cumple     | P3, P14            |
| H9  | Ayudar a reconocer, diagnosticar y corregir errores | En parte   | P4, P8             |
| H10 | Ayuda y documentación                              | En parte   | P7, P10            |

## Detalle

### H1 · Visibilidad del estado del sistema

- **Bien:** el personaje cambia según la fase: escucha con la oreja, pensando con puntos suspensivos, hablando o durmiendo. La reacción inmediata («¡Mmm!», «¡A ver!») confirma que se ha oído la pregunta. Durante la descarga se ven el porcentaje y los GB.
- **Mal:** tras la foto, el modelo tarda 30–50 s en procesarla y nada lo indica. Si el niño pregunta, la espera se ve como un «pensando» que no acaba (**P1**). La descarga no dice cuánto falta (**P11**).

### H2 · Relación entre el sistema y el mundo real

- **Bien:** la metáfora es física y no necesita leer: el **ojo** mira (cámara) y la **oreja** escucha (micrófono). El personaje habla como un amigo, sin palabras técnicas, adaptado a tres niveles de edad.
- **Mal:** el diagnóstico usa términos técnicos (CPU, GPU, fp32, tokens), pero está en la zona de padres y es para quien quiera medir (**P13**). Gravedad baja.

### H3 · Control y libertad del usuario

- **Bien:** se puede interrumpir al personaje en cualquier momento. Si el niño arrastra el dedo fuera de la oreja, la pregunta se descarta («Lo olvido»). El dibujo se cierra con una X. Borrar el historial o el modelo pide confirmación.
- **Mal:** tocar la oreja sin querer corta la respuesta y no se puede recuperar ni repetir (**P2**). Para un niño pequeño es una acción fácil de hacer sin querer.

### H4 · Consistencia y estándares

- **Bien:** la pantalla del niño tiene siempre los mismos dos controles en el mismo sitio. Las frases del personaje siguen siempre el mismo patrón. La zona de padres sigue las convenciones de Android (secciones, interruptores, desplegables).
- **Matiz:** «mantener pulsado para hablar» y «mantener pulsado el sol para entrar» no son el gesto habitual (un toque). En el primer caso lo explica el tutorial y la app avisa si se suelta antes de tiempo. En el segundo es a propósito, para que el niño no entre (**P6**).

### H5 · Prevención de errores

- **Bien:**
  - El PIN rechaza los obvios (1234) y se bloquea 60 s tras 5 fallos, también al reabrir la app.
  - El tutorial enseña cómo hacer una foto que se entienda (una cosa, en el centro, con luz y de cerca).
  - Las caras se pixelan antes de que la foto llegue al modelo.
- **Mal:** se puede hacer una foto nueva mientras se prepara la anterior; la preparación se cancela y la espera vuelve a empezar (**P1**). Lo razonable sería no aceptar otra foto hasta que acabe, o avisar.

### H6 · Reconocer antes que recordar

- **Bien:** los controles del niño están siempre a la vista; no hay menús.
- **Mal:**
  - La orden «¡Saca la foto!» hay que conocerla de antemano: el tutorial no la menciona (**P10**).
  - El acceso a la zona de padres hay que recordarlo: se explica en la descarga y en el tutorial, pero no se ve después (**P6**).

### H7 · Flexibilidad y eficiencia de uso

- **Bien:** hay atajos para quien los conoce: la orden de voz para hacer la foto, el modo manos libres, enviar siempre el audio al modelo y la pregunta escrita en el diagnóstico.
- **Mal:**
  - El manos libres depende del reconocedor del móvil y en los vivo no funciona. La orden de voz con la oreja pulsada sí, pero tarda unos 50 s si se pide justo después de una foto (**P9**).
  - La única forma de adaptar las respuestas es la edad: no hay opción de respuestas más sencillas para un niño mayor que lee con dificultad (**P14**).

### H8 · Estética y diseño minimalista

- **Bien:** la pantalla del niño solo tiene el personaje, el ojo, la oreja y la respuesta. Los ajustes están fuera de su vista.
- **Mal:** en el nivel de 9–12 años la burbuja puede tener 45–65 palabras (**P14**). Cuando sale un dibujo, sustituye a la miniatura de la foto (**P3**): mantiene la pantalla limpia, pero se pierde la referencia de qué se fotografió.

### H9 · Ayudar a reconocer, diagnosticar y corregir errores

- **Bien:** los errores se dicen con frases amables y con lo que hay que hacer: «Uy, no te he oído bien. ¿Me lo repites?», «Mantén pulsada la oreja», el aviso de cámara o micrófono bloqueados. Si el reconocedor falla, la app cambia sola a enviar el audio al modelo.
- **Mal:**
  - En los vivo, la **primera** pregunta de cada sesión falla siempre por el reconocedor (`error_busy`) antes de que la app cambie de método (**P4**).
  - Cuando el modelo se equivoca en un dato (**P8**), nada lo indica. Es una limitación del modelo, no de la interfaz, pero el adulto debería saberlo. Hay una propuesta en el apartado siguiente.

### H10 · Ayuda y documentación

- **Bien:** el tutorial es corto (8 páginas), se lee en voz alta, tiene una página para el adulto al principio y otra al final, y se puede repetir desde la zona de padres.
- **Mal:** quien lo salta no vuelve a ver las normas ni los consejos de la foto (**P7**). No explica la orden de voz (**P10**).

## Propuestas que salen de la heurística

| Propuesta | Problemas | Esfuerzo |
| --------- | --------- | -------- |
| Frase del personaje al terminar la foto, como «Estoy mirando tu foto, dame un momento», y no aceptar otra foto hasta que acabe | P1 | Bajo |
| Solo una pulsación mantenida en la oreja interrumpe la respuesta | P2 | Bajo |
| Añadir «también puedes decir ¡saca la foto!» a la página de la oreja del tutorial | P10 | Bajo |
| Aviso en la zona de padres: «El personaje puede equivocarse; si algo no te cuadra, coméntalo con el niño» | P8 | Bajo |
| Ofrecer el tutorial otra vez la primera vez que se entra en la zona de padres si se saltó | P7 | Medio |
| Opción «respuestas más sencillas», independiente de la edad | P14 | Medio |
| Palabra de activación sin conexión (por ejemplo, Vosk con gramática cerrada) para el manos libres | P9 | Alto (trabajo futuro) |
