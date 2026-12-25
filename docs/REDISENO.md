# Rediseño «Cartel de carretera» (25-12-2026, sobre la 6.72)

Segunda revisión de interfaz. La primera ([INFORMES-UI.md](INFORMES-UI.md), [PLAN-UI.md](PLAN-UI.md)) ordenó la jerarquía; no bastó, porque el problema que quedaba no era de orden sino de **lenguaje visual**: convivían tres apps (un escenario de juego, unos Ajustes del Sistema y un volcado de texto).

Maquetas: https://claude.ai/artifact/VRttWvNreuMGUA5v965Aw2

## Informe de los críticos

Seis críticos con papeles distintos sobre 39 capturas de la 6.72 (claro y oscuro) y el código; un séptimo agente buscó referencias. Nadie ha jugado con la app en la mano.

| Crítico | Le gusta | No le gusta |
|---|---|---|
| Director de arte | Paisajes, motos detalladas, «Rodar» ámbar | Taller de tres columnas como un gestor de archivos; arco de equilibrio fino y tapado; Progreso como texto; ventana partida por la barra gris |
| Diseñador macOS | Vehículo protagonista, resultado con cifra grande | Tres lenguajes visuales; inspector con peso de formulario; en claro, dos losas blancas junto a un escenario negro; moto pequeña al rodar |
| Jugador novato | Paisaje, moto grande, consejo tras caer | No sabe qué tecla levanta; «x1.0 · 70» no significa nada; arco de equilibrio incomprensible; «ya puedes comprarla» sin botón |
| Jugador veterano | Metros en grande, arco, pausa limpia | Progreso es un volcado; los récords «desaparecen» al cambiar de moto; resultados pobres en recompensa |
| Arquitectura de información | HUD limpio, «Rodar» como única acción | Fuera de la partida parece una app con un juego en medio; compra partida en dos; Ajustes inalcanzable jugando |
| Accesibilidad | Respeta los ajustes del sistema, remapeo, tono de equilibrio | Placas al 30 % (contraste 1,2–2,9:1 sobre nieve); textos de 11 pt; objetivos de clic de 14 pt; texto del taller invisible a VoiceOver |

Referencias (guías de Apple para juegos, garajes y resultados de otros juegos): vehículo protagonista con tira inferior, un solo botón primario, un nivel de profundidad, reintento inmediato, misiones de tres en tres.

## La dirección

Cartel de rally de los 70 sobre los paisajes del juego: tinta opaca, crema y un solo ámbar. **Siempre oscuro.** La guía anterior pedía «una app que viniera con el sistema»; queda sustituida.

- **Color:** tinta `#14171F`, panel `#1E232E`, crema `#F4EBD9`, humo `#B4BAC7`, ámbar `#FFB423` (canto `#B8720A`), peligro `#FF5A45`, equilibrio `#2FD18C` (daltonismo `#4DA3FF`).
- **Tipo:** SF expandida negra para titulares; SF condensada negra tabular para cifras; texto ≥ 13 pt.
- **Forma:** placas de tinta casi opacas, radio 12, canto inferior; botón primario ámbar con texto tinta que se hunde al pulsar.
- **Ventana:** una sola, a sangre, sin barra de herramientas. Los menús y atajos se conservan.

## Pantallas

1. **Taller:** paisaje de la ruta elegida a toda ventana; nombre y récord arriba; la moto grande; carrusel de las diez abajo (bloqueadas en silueta con precio); «hoja de salida» a la derecha (modo, dificultad, ruta, misión, Rodar). Aspecto y condiciones en paneles aparte.
2. **En marcha:** arco de equilibrio grueso detrás del piloto; metros enormes con regla hasta el récord; línea de ruta en el borde; puntos como «×1,4»; cámara más cerca.
3. **Pausa:** panel lateral a toda altura, lista navegable con ↑↓.
4. **Resultado:** panel inferior; cifra que cuenta, récord o distancia que faltó, monedas, comprar la siguiente moto ahí mismo, «Otra vez».
5. **Progreso:** dentro de la ventana, en tarjetas: récords, misiones con barra, retos, estrellas y logros.
6. **Ajustes:** mismas filas y colores, teclas como teclas.

## Obligatorio

Texto ≥ 4,5:1 sobre el peor fondo; objetivos ≥ 28 pt; todo operable con teclado, foco visible, Esc cierra; VoiceOver lee lo que se pinta; nada solo por color; se conservan las opciones de accesibilidad.
