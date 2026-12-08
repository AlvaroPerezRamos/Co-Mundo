# Recorrido cognitivo

**Autoría y alcance.** Recorrido hecho por Álvaro Pérez Ramos con apoyo de Claude (Anthropic) el 08.12.2026, sobre la versión de `main` con la instrucción v14. Cada respuesta se apoya en lo que hace la app (código y pantallas) y, cuando la hay, en una prueba real: la prueba de voz de Alejandro Feo en un vivo V2550 (06 y 07.12.2026) y las pruebas del equipo en un vivo V2337. No se hicieron pruebas con usuarios reales aparte de la de Alejandro: las personas son ficticias ([personas.md](personas.md)) y las conclusiones son hipótesis.

## Método

Para cada pareja y cada tarea se responden las cuatro preguntas del recorrido cognitivo:

1. **Objetivo:** ¿sabe qué tiene que hacer?
2. **Control:** ¿ve el control que necesita?
3. **Relación:** ¿entiende que ese control hace lo que quiere?
4. **Respuesta:** ¿entiende lo que le responde la app?

Cada «no» o «en parte» genera un problema (P1, P2…) en la tabla final, con su gravedad en la escala de Nielsen: **0** no es un problema, **1** estético, **2** menor, **3** importante, **4** catastrófico.

## Tareas

| #  | Tarea                                                        | Éxito si…                                                         |
| -- | ------------------------------------------------------------ | ----------------------------------------------------------------- |
| T1 | Configurar la app para un niño (primer uso)                  | Descarga el modelo, crea el PIN, elige la edad y acaba el tutorial |
| T2 | Hacer una foto y preguntar qué es, hablando                  | Recibe una respuesta a una pregunta hablada sobre la foto         |
| T3 | Hacer una pregunta más sobre la misma foto                   | Obtiene otra respuesta sin hacer otra foto                        |
| T4 | Hacer que el personaje se calle mientras habla               | Lo interrumpe                                                     |
| T5 | Pedir otra foto con la voz                                   | Se abre la cámara al decir «¡Saca la foto!» con la oreja pulsada  |
| T6 | Cambiar la edad del niño                                     | Entra en la zona de padres y cambia la edad                       |
| T7 | Cambiar la voz y el aspecto del personaje                    | Cambia las dos cosas y vuelve a la pantalla del niño              |

## A1 Carmen + N1 Leo: primer uso sin conocimientos técnicos; niño que no lee

**T1 · Primer uso (Carmen)**

| Pregunta  | Resultado | Por qué |
| --------- | --------- | ------- |
| Objetivo  | Sí        | La pantalla «Antes de empezar» explica que hay que descargar el modelo una vez y recomienda Wi-Fi y el móvil enchufado. |
| Control   | Sí        | Botón único «Descargar (2,4 GB)». |
| Relación  | Sí        | El texto del botón dice lo que hace. |
| Respuesta | En parte  | Ve el porcentaje y los GB, pero son unos siete minutos: sin un tiempo estimado puede pensar que se ha colgado (**P11**). Después, el PIN rechaza los obvios como 1234 sin que ella sepa por qué hasta leer el aviso. |

**T2 · Foto y pregunta (Leo)**

| Pregunta  | Resultado | Por qué |
| --------- | --------- | ------- |
| Objetivo  | Sí        | El tutorial se lo dice en voz alta, y el personaje lo repite tras la foto: «Ahora mantén pulsada mi orejita y pregúntame». |
| Control   | Sí        | El ojo y la oreja son dibujos grandes, sin texto. |
| Relación  | En parte  | Toca la oreja en vez de mantenerla: oye «mantenla pulsada» y lo aprende, pero el primer intento falla. |
| Respuesta | En parte  | La respuesta se oye y es corta (nivel 3–5 años), pero **tarda 30–50 s** tras la foto (**P1**). Si sale un dibujo, sus etiquetas son texto que no puede leer (**P5**). |

**T3 · Otra pregunta (Leo)**

| Pregunta  | Resultado | Por qué |
| --------- | --------- | ------- |
| Objetivo  | Sí        | Es repetir lo que acaba de hacer. |
| Control   | Sí        | La misma oreja. |
| Relación  | Sí        | — |
| Respuesta | Sí        | Ya sin la espera de la foto, unos 2 s hasta la primera palabra. |

## A2 Javier + N2 Hugo: privacidad y confianza; esperas e interrupciones

**T2 · Foto y pregunta (Hugo)**

| Pregunta  | Resultado | Por qué |
| --------- | --------- | ------- |
| Objetivo  | Sí        | — |
| Control   | Sí        | — |
| Relación  | Sí        | — |
| Respuesta | **No**    | Entre la foto y la respuesta pasan 30–50 s con solo una animación de «pensando» (**P1**). Hugo pulsa otra vez el ojo: la foto nueva cancela la preparación de la anterior y vuelve a empezar la espera (**P1**). |

**T4 · Hacer que se calle (Hugo)**

| Pregunta  | Resultado | Por qué |
| --------- | --------- | ------- |
| Objetivo  | Sí        | — |
| Control   | Sí        | Mientras piensa aparece el botón rojo de la mano; mientras habla, basta con tocar al personaje. |
| Relación  | Sí        | El personaje contesta «¡Vale, me callo! Te escucho.» |
| Respuesta | En parte  | Funciona, pero lo mismo pasa **sin querer**: tocar la oreja durante la respuesta la corta y no se puede recuperar. Le pasó a Alejandro en el punto 11 de su prueba (**P2**). |

**T6 · Cambiar la edad (Javier)**

| Pregunta  | Resultado | Por qué |
| --------- | --------- | ------- |
| Objetivo  | Sí        | — |
| Control   | En parte  | El acceso escondido (mantener el sol 3 s) se explica en la pantalla de descarga y en el tutorial, pero no se ve en la pantalla del niño (**P6**). Es a propósito, para que el niño no entre. |
| Relación  | Sí        | La sección «Niño» muestra las edades como botones. |
| Respuesta | Sí        | Además, ve la explicación de privacidad al final de la zona de padres, incluida la de las estadísticas de ML Kit, que es lo que a él le importa. |

## A3 Laura + N4 Iker: voz con dificultades del habla

**T2 · Foto y pregunta (Iker)**

| Pregunta  | Resultado | Por qué |
| --------- | --------- | ------- |
| Objetivo  | Sí        | — |
| Control   | Sí        | — |
| Relación  | Sí        | — |
| Respuesta | En parte  | En los dos vivo, el reconocedor del móvil falla la primera vez (`error_busy`) y el personaje dice «Uy, no te he oído bien» (**P4**). Después la app manda el audio a Gemma, que en la prueba de Alejandro entendió 14 de 15 preguntas, incluida una con ruido de fondo. Si Iker hace pausas largas, el reconocedor puede cortar antes de tiempo. |

**T5 · Pedir la foto con la voz (Iker)**

| Pregunta  | Resultado | Por qué |
| --------- | --------- | ------- |
| Objetivo  | En parte  | El tutorial no menciona la orden «¡Saca la foto!» (**P10**). |
| Control   | Sí        | La oreja. |
| Relación  | En parte  | Con la instrucción v14 el modelo abre la cámara (4 de 4 en el V2337), pero si lo pide justo después de una foto tarda unos 50 s (**P9**). |
| Respuesta | Sí        | Se abre la cámara con la cuenta atrás. |

Laura no sabe que existe «Enviar siempre el audio al modelo», pero no le hace falta: la app cambia sola tras el primer fallo (**P4**).

## A4 Andrés + N3 Sara: exactitud y predictibilidad; ajustes avanzados

**T2 · Foto y pregunta (Sara)**

| Pregunta  | Resultado | Por qué |
| --------- | --------- | ------- |
| Objetivo  | Sí        | — |
| Control   | Sí        | — |
| Relación  | Sí        | — |
| Respuesta | En parte  | La cuenta atrás en voz alta, el obturador y el destello son siempre iguales (predecibles), pero no se pueden quitar (**P12**). Si el modelo falla en un dato que ella sabe —las patas de los insectos, que la prueba de herramientas falla en v13 y v14—, pierde la confianza (**P8**). |

**T3 · Otra pregunta (Sara)**

| Pregunta  | Resultado | Por qué |
| --------- | --------- | ------- |
| Objetivo  | Sí        | — |
| Control   | Sí        | — |
| Relación  | Sí        | — |
| Respuesta | En parte  | Si sale un dibujo, ocupa el sitio de la miniatura de la foto, que desaparece hasta que se cierra el dibujo (**P3**). En la captura 02 de Alejandro se ve: ya no queda a la vista qué se fotografió. |

**T7 · Voz y aspecto (Andrés)**

| Pregunta  | Resultado | Por qué |
| --------- | --------- | ------- |
| Objetivo  | Sí        | — |
| Control   | Sí        | Secciones «Personaje» y «Voz del personaje» con vista previa y botón para escuchar la voz. |
| Relación  | Sí        | — |
| Respuesta | Sí        | Los cambios se ven al momento. En el diagnóstico, cambiar el texto a GPU recarga el modelo y puede dar texto corrupto en GPU Adreno: hay un aviso, pero solo lo entiende alguien como Andrés (**P13**). |

## A5 Rosa + N5 Lucía: uso sin tutorial; respuestas largas

**T1 · Primer uso saltando el tutorial (Rosa)**

| Pregunta  | Resultado | Por qué |
| --------- | --------- | ------- |
| Objetivo  | Sí        | — |
| Control   | Sí        | «Saltar» está siempre a la vista. |
| Relación  | Sí        | — |
| Respuesta | En parte  | Al saltarlo se pierden las normas (pedir permiso antes de fotografiar a alguien) y cómo hacer una buena foto (**P7**). La app sigue avisando si hay caras, pero los consejos de la foto no vuelven a aparecer. Si no toca la edad, se queda la que sale por defecto. |

**T2 · Foto y pregunta (Lucía)**

| Pregunta  | Resultado | Por qué |
| --------- | --------- | ------- |
| Objetivo  | Sí        | — |
| Control   | Sí        | — |
| Relación  | Sí        | — |
| Respuesta | En parte  | Con 11 años las respuestas tienen 45–65 palabras (prueba por edades). Las oye, pero en pantalla son párrafos largos, y no hay forma de pedir respuestas más sencillas sin bajar la edad (**P14**). |

**T3 · Otra pregunta (Lucía)**

| Pregunta  | Resultado | Por qué |
| --------- | --------- | ------- |
| Objetivo  | Sí        | — |
| Control   | Sí        | — |
| Relación  | Sí        | — |
| Respuesta | Sí        | Ya sin la espera de la foto. |

## Problemas encontrados

| #   | Problema | Quién lo sufre | Evidencia | Gravedad |
| --- | -------- | -------------- | --------- | -------- |
| P1  | Entre la foto y la primera respuesta pasan 30–50 s, solo con la animación de «pensando»; una foto nueva reinicia la espera | N1, N2, A4 | Registros: 31–35 s en el V2550, 44–55 s en el V2337 | **4** |
| P2  | Tocar la oreja sin querer durante la respuesta la corta y no se puede recuperar | N2, N1 | Prueba de Alejandro, punto 11 | **3** |
| P3  | El dibujo ocupa el sitio de la miniatura: no queda a la vista qué se fotografió | N3, todos | Captura 02 de Alejandro; `home_screen.dart` lo hace a propósito | 2 |
| P4  | En los vivo, el reconocedor del móvil falla la primera pregunta (`error_busy`) y el niño oye «no te he oído» | N4, todos | Registros del V2550 y del V2337 | **3** |
| P5  | Las etiquetas de los dibujos son texto: un niño que no lee no las entiende | N1 | — | 2 |
| P6  | El acceso a la zona de padres no se ve; solo se explica en la descarga y en el tutorial | A1, A5 | — | 1 |
| P7  | Saltar el tutorial deja sin las normas y sin los consejos para hacer la foto | A5, N5 | — | 2 |
| P8  | Errores de conocimiento del modelo (pera verde «por el agua», el pato flota «porque el agua es más ligera») | A2, N3 | Prueba de Alejandro, puntos 9, 14 y 15 | **3** |
| P9  | «¡Saca la foto!» justo después de una foto tarda unos 50 s en abrir la cámara | N4, N2 | `EVALUACION.md`, apartado de la v14 | 2 |
| P10 | La orden «¡Saca la foto!» no se explica en el tutorial | todos | — | 2 |
| P11 | La descarga inicial (unos 7 min) no indica el tiempo que falta | A1 | — | 1 |
| P12 | La cuenta atrás, el obturador y el destello no se pueden desactivar | N3 | — | 1 |
| P13 | Los ajustes del motor (CPU/GPU, fp32) tienen avisos técnicos | A4 | — | 1 |
| P14 | La longitud de la respuesta depende solo de la edad, no de la capacidad lectora | N5 | Prueba por edades | 2 |

## Lo que funciona

- **Todo se oye:** el tutorial, las respuestas y los avisos. Un niño que no lee puede usar la app (N1, N5).
- **Controles sin texto:** el ojo y la oreja son dibujos grandes y fijos en la misma posición.
- **Privacidad visible:** caras pixeladas con aviso, explicación en la zona de padres e indicación de las estadísticas de ML Kit (A2).
- **El audio a Gemma** entiende el habla infantil mejor que el reconocedor del móvil: 14 de 15 preguntas en la prueba de Alejandro (N4).
- **Interrumpir es fácil** y el personaje lo confirma con una frase (N2).

## Qué arreglar primero

1. **P1:** mostrar qué está pasando durante la espera (un mensaje del personaje, como «Estoy mirando tu foto…», o un indicador de progreso) y no dejar hacer otra foto mientras se prepara la anterior. No acorta la espera, pero la hace comprensible.
2. **P2:** no cortar la respuesta con un toque corto en la oreja; solo con una pulsación mantenida.
3. **P10:** añadir la orden de voz a la página de la oreja del tutorial.
4. **P3, P5, P12 y P14:** trabajo futuro.
