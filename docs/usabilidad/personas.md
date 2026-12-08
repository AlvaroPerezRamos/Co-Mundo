# Personas para la evaluación de usabilidad

> Personas ficticias, creadas por el equipo para el recorrido cognitivo ([recorrido_cognitivo.md](recorrido_cognitivo.md)). No representan a usuarios reales ni describen de forma general ningún diagnóstico: cada una es un caso plausible para detectar problemas de diseño. Sus conclusiones son hipótesis que habría que validar con familias reales.

## Adultos

### A1 · Carmen, 48 años: sin conocimientos de tecnología

- **Contexto:** auxiliar de enfermería. Usa el móvil para WhatsApp, llamadas y fotos. Abuela de Leo (N1), al que cuida por las tardes.
- **Nivel técnico:** nulo. No sabe qué es una «app de IA» ni qué significa «modelo».
- **Objetivo:** que el niño aprenda algo en los paseos sin tener que explicárselo ella todo.
- **Frustraciones:** las palabras técnicas, los menús escondidos, no saber si algo «se ha roto».
- **Riesgos en Co-Mundo:**
  - La descarga inicial de 2,6 GB y unos siete minutos: puede pensar que se ha colgado.
  - La zona de padres se abre manteniendo pulsado el sol: no lo descubrirá sin el tutorial.
  - El diagnóstico (CPU/GPU, tokens) le resulta incomprensible, aunque no necesita entrar ahí.
  - Si olvida el PIN, la multiplicación de dos cifras puede costarle.

### A2 · Javier, 41 años: escéptico con la tecnología

- **Contexto:** profesor de secundaria. Padre de Hugo (N2). Limita las pantallas en casa y desconfía de la IA.
- **Nivel técnico:** medio. Lee los permisos que pide una app antes de aceptarlos.
- **Objetivo:** comprobar que la app no espía al niño y que no le da respuestas falsas.
- **Frustraciones:** las promesas de privacidad sin pruebas, las apps que «enganchan».
- **Riesgos en Co-Mundo:**
  - Pide cámara y micrófono: querrá saber por qué y adónde va todo.
  - Las estadísticas anónimas de ML Kit: si lo descubre por su cuenta, deja de confiar en la app. Que esté explicado en la zona de padres es clave.
  - Los errores del modelo («el agua es más ligera que el pato») confirman su desconfianza.
  - Un personaje «cariñoso» le puede parecer manipulador (la instrucción v8 ya quitó los apelativos).

### A3 · Laura, 33 años: usuaria media

- **Contexto:** administrativa. Madre de Iker (N4). Usa apps de compras, banca y redes sociales.
- **Nivel técnico:** medio. Sigue un tutorial si es corto.
- **Objetivo:** que Iker practique el habla preguntando cosas.
- **Frustraciones:** que la app no entienda a su hijo y él se frustre.
- **Riesgos en Co-Mundo:**
  - «Uy, no te he oído bien» repetido: Iker se rinde.
  - No conoce el ajuste «Enviar siempre el audio al modelo», que es justo el que le ayudaría.

### A4 · Andrés, 29 años: desarrollador y aficionado a la tecnología

- **Contexto:** programador. Tío de Sara (N3), con la que pasa los fines de semana. Prueba todas las apps nuevas.
- **Nivel técnico:** alto. Abre el diagnóstico, cambia CPU/GPU, mide tiempos.
- **Objetivo:** ver qué hace la IA y sacarle partido.
- **Frustraciones:** la lentitud sin explicación y los ajustes que no hacen nada.
- **Riesgos en Co-Mundo:**
  - Cambiar el texto a GPU en un móvil con GPU Adreno puede dar texto corrupto (fp16).
  - Le irritan los 30–50 s que tarda la foto en llegar al modelo y querrá saber por qué.
  - Probará casos límite: fotos raras, preguntas trampa, cambiar el idioma a mitad de conversación.

### A5 · Rosa, 38 años: hace lo justo con el móvil

- **Contexto:** dependienta con horarios largos. Madre de Lucía (N5). Usa el móvil con prisa.
- **Nivel técnico:** bajo-medio. Se salta los tutoriales.
- **Objetivo:** algo que su hija pueda usar sola un rato.
- **Riesgos en Co-Mundo:**
  - Pulsa «Saltar» en el tutorial y se pierde las normas (pedir permiso antes de fotografiar a alguien) y cómo hacer una buena foto.
  - No configura la edad con cuidado y deja la que sale por defecto.

## Niños

### N1 · Leo, 4 años: todavía no sabe leer

- **Contexto:** va a infantil y pregunta «¿qué es eso?» constantemente. Va con Carmen (A1).
- **Cómo usa el móvil:** toca todo lo que ve; reconoce dibujos, no letras.
- **Ayuda en Co-Mundo:** todo se dice en voz alta; el ojo y la oreja son dibujos, no botones con texto; respuestas muy cortas en el nivel de 3–5 años.
- **Riesgos:**
  - Las etiquetas de los dibujos («Partes de una planta», «raíz», «tallo») son texto que no puede leer.
  - «Mantén pulsada la oreja»: suelta demasiado pronto y oye «mantenla pulsada».
  - Tapa la cámara con el dedo o hace fotos movidas.

### N2 · Hugo, 7 años: TDAH

- **Contexto:** muy curioso, le cuesta esperar y cambia de interés rápido. Va con Javier (A2).
- **Cómo usa el móvil:** pulsa varias veces seguidas si no ve una reacción inmediata.
- **Ayuda en Co-Mundo:** la reacción inmediata del personaje y poder interrumpirle tocándole.
- **Riesgos:**
  - La espera de 30–50 s tras la foto es la parte más difícil: se va antes de que llegue la respuesta.
  - Tocar la oreja sin querer borra la respuesta (lo vio Alejandro en la prueba de voz); a Hugo le pasará a menudo.
  - Hacer fotos seguidas cancela la preparación de la anterior y nunca llega a tener respuesta.

### N3 · Sara, 9 años: autismo (TEA)

- **Contexto:** le encantan los insectos y se sabe muchos datos. Prefiere las rutinas y lo predecible. Va con Andrés (A4).
- **Cómo usa el móvil:** con cuidado; le molestan los ruidos y los cambios inesperados.
- **Ayuda en Co-Mundo:** la interfaz es siempre igual; el dibujo de las partes de un insecto; las respuestas concretas desde la instrucción v12 («tiburón y no pez»).
- **Riesgos:**
  - El sonido del obturador, la cuenta atrás en voz alta o el destello pueden incomodarla.
  - Si el modelo se equivoca en un dato que ella conoce (las patas de los insectos, que la prueba de herramientas falla), dejará de confiar en el personaje.
  - Las preguntas finales del personaje («¿Sabes qué…?»), si las interpreta como obligatorias.
  - El lenguaje figurado o las bromas del modelo.

### N4 · Iker, 6 años: dificultades del habla

- **Contexto:** va al logopeda; sustituye algunos sonidos (la «r» por la «l») y habla más despacio. Va con Laura (A3).
- **Cómo usa el móvil:** le gusta hablar con asistentes, pero se frustra si no le entienden.
- **Ayuda en Co-Mundo:** si el reconocedor del móvil falla, el audio va directamente a Gemma, que entiende mejor el habla imperfecta.
- **Riesgos:**
  - El reconocedor del móvil entiende peor el habla infantil (visto en las pruebas).
  - «No te he oído bien» puede sentirlo como un reproche; repetido, pesa.
  - Las pausas largas al hablar: si se calla varios segundos, el reconocedor corta.

### N5 · Lucía, 11 años: dificultades de comprensión lectora

- **Contexto:** sabe leer, pero le cuesta entender textos largos. Usa la app sola un rato mientras Rosa (A5) trabaja.
- **Cómo usa el móvil:** con soltura; sobre todo vídeos y notas de voz.
- **Ayuda en Co-Mundo:** la respuesta se oye además de leerse; puede pedir que la repita.
- **Riesgos:**
  - En el nivel de 9–12 años las respuestas son más largas (45–65 palabras), justo lo que le cuesta.
  - La edad decide la longitud, no la capacidad lectora: no hay forma de pedir respuestas más sencillas sin bajar la edad.

## Tareas que recorre cada pareja

Las tareas T1–T7 están en [recorrido_cognitivo.md](recorrido_cognitivo.md).

| Pareja  | Tareas                            | Foco                                                     |
| ------- | --------------------------------- | -------------------------------------------------------- |
| A1 + N1 | T1, T2, T3                        | Primer uso sin conocimientos técnicos; niño que no lee   |
| A2 + N2 | T2, T4, T6                        | Privacidad y confianza; esperas e interrupciones         |
| A3 + N4 | T2, T5                            | Voz con dificultades del habla; ajuste de audio          |
| A4 + N3 | T2, T3, T7                        | Exactitud y predictibilidad; ajustes avanzados           |
| A5 + N5 | T1 (saltando el tutorial), T2, T3 | Uso sin tutorial; respuestas largas                      |
