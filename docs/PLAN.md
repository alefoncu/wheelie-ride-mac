# Plan de acción: criterios Apple Design Awards

Origen: revisión de los premios de juegos 2024–2026 (categorías Delight and Fun, Innovation, Interaction,
Visuals and Graphics, Inclusivity, Social Impact) y 25 propuestas para Wheelie Ride.

Leyenda: ✅ hecho · 🟡 parcial · ⛔ bloqueado (motivo) · ⏭ aplazado (motivo).

## Fase 1 · ajustes de juego (Inclusivity / Delight)
| # | Propuesta | Estado |
|---|---|---|
| 6 | Velocidad de juego 100 / 80 / 60 % | ✅ |
| 8 | Cámara lenta al borde de la caída | ✅ |
| 25 | Ayuda dinámica tras caídas seguidas | ✅ |
| 4 | Modo de un solo botón (gas y equilibrio automáticos) | ✅ |
| 15 | Game Mode declarado en el Info.plist | ✅ |

## Fase 2 · accesibilidad
| # | Propuesta | Estado |
|---|---|---|
| 5 | Paletas para daltonismo | ✅ |
| 2 | Avisos de VoiceOver de eventos de juego | ✅ |
| 3 | Tono sonoro de equilibrio del caballito | ✅ |
| 1 | Inglés | 🟡 HUD, resultados y ajustes; el resto del texto sigue en español |

## Fase 3 · sensación de juego
| # | Propuesta | Estado |
|---|---|---|
| 12 | Comentarista con frases breves | ✅ |
| 11 | Reacciones del piloto | 🟡 celebración con una mano al cobrar una cadena grande |
| 7 | Frase de identidad | ✅ README |
| 20 | Guía de estilo visual | ✅ docs/ESTILO.md |
| 21 | HUD coherente con el arte | ✅ ya es propio (se dibuja con `art.text`); la guía fija sus reglas |

## Fase 4 · tecnología Apple
| # | Propuesta | Estado |
|---|---|---|
| 16 | Rumble por rueda en mando | ✅ compilado; no probado sin mando físico |
| 10 | Modo foto (PNG a Imágenes) | 🟡 captura de la escena; sin cámara libre |
| 14 | Game Center | ⛔ exige firma con cuenta de desarrollador y App Store Connect; con firma ad hoc no autentica |
| 17 | Widget | ⛔ exige extensión WidgetKit, grupo de apps y firma de desarrollador; `build.sh` solo usa `swiftc` |
| 18 | Continuidad iPhone/iPad | ⛔ requiere una app iOS aparte e iCloud con firma de desarrollador |
| 19 | Sonido espacial | ⏭ el motor es una sola fuente mono; requiere rehacer el motor de audio |

## Fase 5 · grandes (aplazadas)
| # | Propuesta | Estado |
|---|---|---|
| 9 | Repetición instantánea | ⏭ la física usa el reloj real; hay que grabar entradas y pasos de tiempo |
| 13 | Taller que se construye | ⏭ trabajo de arte |
| 22 | Metal para partículas | ⏭ riesgo alto; hoy va a 60 fps con Core Animation |
| 23 | Tutorial con fantasma | ⏭ necesita un fantasma guionizado |
| 24 | Editor de pistas | ⏭ el terreno es procedural; hay que diseñar un formato |

## Verificación
`./test.sh`, `--smoke-test` y comprobación de versión instalada, según CLAUDE.md.
