# Plan de acción de interfaz (22-12-2026, sobre la 6.64)

**Diagnóstico.** La app no tiene un problema de funciones sino de jerarquía: enseña todo a la vez y lo que decide el juego, el equilibrio del caballito, es de lo más pequeño en pantalla. Casi todo se arregla escondiendo, no borrando.

- Informes completos: [INFORMES-UI.md](INFORMES-UI.md) (18 críticos, 141 hallazgos, 51 marcados como críticos; el contraste confirmó 48 de esos 51).
- Maquetas en Claude Design: https://claude.ai/artifact/JT68r5FqYpaXMBTGbCTo4h
- Límite: se revisaron capturas y código. Nadie ha jugado con la app en la mano; antes de dar por buena cada fase conviene que juegues tú.

## La regla

| Momento | 1.º | 2.º | 3.º | Fuera |
|---|---|---|---|---|
| Primera salida | La moto en la carretera | ↑ + ← «Mantén las dos» | Zona verde | Taller, monedas, candados, 12 teclas |
| En marcha | Equilibrio, junto a la moto | Metros de caballito y récord | Un peligro (icono) | rpm, desgaste, clima escrito, avisos de logros |
| Al caer | Metros de caballito | «Otra vez» | Un consejo y cuánto falta para la siguiente moto | Gráfica, diario, ceros, lista de notas |
| Taller | Moto y «Rodar» | Modo, dificultad, ruta | Una misión | Ficha técnica, textos fijos, duplicados |

## Fase 0 · Fallos que no son de gusto

| # | Qué | Dónde | Cómo se comprueba |
|---|---|---|---|
| 0.1 | «Rodar» se desactiva al mirar algo bloqueado (moto, ruta o estilo). Debe seguir activo y salir con lo último desbloqueado | `NativeGarage.swift:576`, `GameView.start` | Elegir la Hyper con pocas monedas y pulsar Intro |
| 0.2 | Durante la caída (2,6 s) Intro no responde y nada dice que R reinicia. Intro o Espacio reinician desde 0,6 s y se muestra «↵ Otra vez» | `GameView.keyDown`, `RideView+Simulation.swift` | Caer y pulsar Intro al instante |
| 0.3 | Una caída reinicia el tutorial desde el paso 1. Debe seguir en el paso en curso | `RideView+Rules.swift`, `RideTutorial.swift` | Caer en el paso 4 |
| 0.4 | R reinicia en plena salida sin aviso, junto a E y T. Exigir mantenerla medio segundo (⌘R sigue inmediato) | `GameView.keyDown` | Tocar R rodando |
| 0.5 | ⌘, en el taller no hace nada visible | `main.swift` (`customize`) | Pulsar ⌘, |

## Fase 1 · En marcha y al caer (lo que más se nota)

1. **Medidor de equilibrio** en arco junto a la moto, grueso, con zona verde; visible en cuanto se pulsa levantar, no solo tras 0,2 m.
2. **Metros del caballito** como cifra mayor de la pantalla, con el récord debajo.
3. **Limpiar el HUD:** velocidad pequeña en una esquina; fuera rpm, placa de desgaste, etiqueta de clima, nombre de tramo fijo, distancia repetida y metros al rival. Marcha solo con cambio manual. Reloj solo si se compite contra él.
4. **Un solo aviso a la vez,** de 3 o 4 palabras o un icono. Logros, misiones y comentarista pasan a resultados.
5. **Suelo de legibilidad:** ningún texto por debajo de 13 pt reales al encoger la ventana.
6. **Resultados:** caballito en grande, «Nuevo récord» o cuánto faltó, un consejo según la caída, botón «Otra vez», barra hacia la siguiente moto y «Taller» pequeño. Las líneas a cero no salen; la gráfica se elimina.

Maquetas 2 y 3.

## Fase 2 · Aprender sin leer

1. Primer arranque: abrir la carretera, no el taller.
2. Fuera las dos filas de 12 teclas. Una indicación que desaparece cuando haces el gesto, no a los 7 segundos: ↑ + ←, después → para bajar.
3. Tutorial de 3 pasos (acelera, levanta, **aguanta 3 s en la zona verde**). Freno, salto y voltereta se enseñan sueltos cuando tocan.
4. Los cinco controles viven en la pausa, con «Trucos ›» aparte. La ayuda deja de ser un muro de texto y usa ese mismo esquema.

Maquetas 1 y 5.

## Fase 3 · Taller

1. «Rodar» grande bajo la moto. Aceptar también Espacio.
2. Fuera las cuatro cifras técnicas (como mucho, «Ficha» bajo demanda), las monedas repetidas y las placas de récord a 0.
3. Panel derecho: Modo (Libre, Sin fin, Carrera; el resto en «Retos»), Dificultad, Ruta y una misión. Desplegable de vehículo solo si la lista está oculta.
4. Lista ordenada por precio, con lo que ya puedes comprar resaltado; 6 motos a la vista y «Más motos».
5. «Aspecto» reúne colores y estilos. «Más ajustes» desaparece.
6. Actualizar `docs/ESTILO.md`, que hoy pide las cuatro cifras.

Maqueta 4. En ella «Fácil» es el actual «Relajado».

## Fase 4 · Progreso y ajustes

1. Una sola vista **Progreso** (monedas, misiones, récords, estrellas, retos de taller) en lugar de Centro del piloto, sección Progreso y alerta de estadísticas.
2. Una sola ventana **Ajustes** (⌘,): juego, accesibilidad y teclas. Desaparece la hoja «Hazla tuya».
3. Fundir ayudas solapadas (modo sencillo y equilibrio asistido) dentro de la dificultad, sin quitar las de accesibilidad.

## Qué descartar, esconder o fusionar

**Eliminar** (decides tú; recomiendo que sí):

| Función | Por qué | Cuidado |
|---|---|---|
| Diario del piloto | Texto sin valor de juego | `ContentTests` |
| Marcadores top 10 | Comparan salidas no comparables; basta el récord | Smoke test y `ContentTests` |
| Gráfica de resultados | No se entiende de un vistazo | Smoke test, `DaylightTests` |
| rpm y placa de desgaste (solo la vista) | No se puede actuar sobre ellas | La física de desgaste se queda |
| Deslizadores de suspensión y casilla ABS | Ajuste de simulador | Mantener la clave de récords o se pierden; ABS pasa a la dificultad |
| Casillas «mi mejor recorrido» y «mismo vehículo» | Una decisión menos; queda el valor por defecto | Ninguno relevante |
| Hoja «Hazla tuya» y menú de conos | Duplicados con otros nombres | Smoke test |

**Esconder** (siguen existiendo): trucos (sin manos, 360°, superman) y frenos separados, cambio manual, longitudes de 3.000 y 6.000 m, noche, clima y obstáculos, acompañante, cosméticos, 4 motos.

**Fusionar:** Centro del piloto, Progreso y estadísticas; los dos sitios de personalizar; carrera y circuito en un selector.

**No tocar:** la física de equilibrio y el invertido, la caída con muñeco, las diez motos, el fantasma y los rivales, las estrellas, las ayudas de accesibilidad.

## Cómo se ejecuta

- Antes de empezar: la 6.64 está instalada pero sin commitear; conviene cerrarla en su propio commit.
- Una fase, una versión: `./test.sh`, smoke test, commit e instalación, como marca `CLAUDE.md`.
- Las fases 3 y 4 obligan a actualizar el smoke test de `main.swift`, que hoy comprueba esos controles.
- Criterio de éxito, a probar con alguien que no conozca el juego: hace un caballito en menos de 30 segundos sin leer la ayuda, y repite tras caer con una sola tecla.
