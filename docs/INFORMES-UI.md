# Informes de la revisión de interfaz (22-12-2026)

18 críticos revisaron capturas y código de la versión 6.64; otros 2 contrastaron el resultado. No jugaron con la app en la mano. Las rutas `ux_*`, `responsive_*`, etc. son nombres de capturas temporales que no se conservan en el repositorio.

El plan que sale de aquí: [PLAN-UI.md](PLAN-UI.md).

## Contraste de hallazgos graves

**Verificación contra el código (árbol de trabajo actual, con cambios sin commitear) y las capturas. Ningún hallazgo es falso por completo. Estos tienen partes exageradas o erróneas:**

1. **textos, «Barra de teclas… siempre visibles»: exagerado.** Por defecto solo se ve durante 7 s en las 3 primeras salidas (`hintsMode = 1`, `RideView+HUD.swift:215-219`). La propuesta de ocultarla a partir de la tercera salida ya está implementada. Sí es cierto que son 12 teclas, incluso en el tutorial.
2. **controles, «Demasiados controles de truco»: justificación falsa en parte.** H (sin manos) sí afecta a la física: anula el peso y el freno delantero y convierte el freno en trasero (`BikePhysics.swift:231-232`). G activa un giro en el aire, así que tampoco es solo puntuación. Quitar controles sigue siendo una opinión de diseño defendible.
3. **novato, «la primera experiencia es volcar»: exagerado.** La caída a los 2,4 s de ux_05 a ux_07 sale de una entrada automatizada de captura y no prueba lo que le pasa a un novato. Sí es cierto que el tutorial pide solo 4 m y no enseña a sostener el caballito. Por lo mismo, «la escena de caída dura más que la partida» (pausa-caida) no es representativo.

**Correcciones menores (el hallazgo se mantiene):**
- **«13 teclas» (hud-base, auditoria-modos):** son 12.
- **«Rodar» gris o con poco peso (novato):** es un artefacto de captura sin foco. El código ya le da color de acento, tamaño extraLarge y tecla Intro.
- **Barra de herramientas (novato, taller-jerarquia):** no sale en las capturas y ya incluye un botón de play «Rodar», solo con icono (`main.swift:518,526`). El del inspector no es el único.
- **Caída (pausa-caida):** R y ⌘R se documentan en la Ayuda o en el menú. Es cierto que en pantalla no se indica nada y que Intro no responde.

**Confirmados: 48 de 51** (algunos con las correcciones menores de arriba). Los otros 3 quedan como exagerados o mal justificados. Los efectos que sus autores marcan como «deducido» o «calculado» y que no he ejecutado siguen sin probarse en la app.

## Contraste de recortes (abogado del diablo)

**Abogado del diablo: 18 críticos** (cifra = críticos distintos que apoyan). El riesgo es B (bajo), M (medio) o A (alto). Las dependencias salen de grep y lectura parcial del código; no he ejecutado tests.

**HUD y resultados**

| Grupo | N | Veredicto | Qué se pierde | Dependencias y riesgo |
|---|---|---|---|---|
| Barra de teclas y teclas de trucos | 8 | Esconder: 3 teclas y aviso contextual; el resto en pausa | Que se descubran los trucos | B. Mantener la opción «Siempre» y las teclas reasignadas |
| rpm y marcha | 7 | Esconder; marcha solo en manual | Casi nada | B |
| Comentarista | 5 | Fuera de resultados; en marcha, apagado por defecto | Algo de personalidad | M: `CommentaryTests`, `say()` y ajuste de accesibilidad. `announce()` de VoiceOver va aparte y se queda |
| Desglose de resultados (logros, premios, valores a 0, puntos perdidos) | 6 | Fusionar en «+N monedas» desplegable; ocultar ceros | Detalle | B |
| Gráfica de velocidad | 3 | Eliminar | Análisis posterior | M: la prueba de humo exige `chartView`; `DaylightTests` compila `RideRunChart` |
| Desgaste de neumáticos y amortiguadores | 4 | Quitar del HUD, conservar la física | Pista de por qué patina | B; A si se quita la física (`PhysicsTests` comprueba el desgaste) |
| Distancia duplicada (`progressText`, fila «Carrera») | 4 | Eliminar | Nada | B |
| Tramo, zona, nivel y clima fijos | 4 | Mostrar solo al cambiar | Nada | B |
| Reloj en modos sin tiempo y datos en el tutorial | 3 | Esconder | Nada | B |
| Cifra del fantasma, tramos, casilla y distancia al rival | 5 | Quitar cifras; **conservar fantasma y rival visibles** | Precisión | B; `ChallengeTests` si se toca la sesión |
| Puntos, cadena y popups | 3 | Fusionar en un total, multiplicador y «+N»; **no eliminar** | Eliminarlos quita el incentivo de los trucos | A: `ScoreTests`, monedas (`score/200`), misiones `score` y `combo`, logros de combo, marcadores |
| HUD durante la caída, «Tu ruta sigue aquí» | 1 | Esconder. La **caída es seña de identidad** | Nada | B |
| Placa grande de velocidad | 1 | Reducir | Sensación de velocidad | B |

**Taller y ajustes**

| Grupo | N | Veredicto | Qué se pierde | Dependencias y riesgo |
|---|---|---|---|---|
| Desplegable «Vehículo» duplicado | 6 | Mostrar solo con la barra lateral plegada | Nada | B/M: ganchos `ui…` de la prueba de humo |
| Progreso repartido (sección, alerta, Centro) | 6 | Fusionar en una sola vista | Nada | M: menú, Dock y pruebas |
| Monedas y saldo duplicados | 5 | Dejar una cápsula | Nada | B |
| Ficha técnica (mm, kg, m/s²) | 5 | Esconder tras «Ficha» | Sensación de máquina real | B |
| Placas de récords | 2 | Fusionar en una línea junto a la ruta | Vistosidad | B |
| Textos fijos y descripciones | 2 | Bajo demanda | Nada | B |
| Deslizadores de suspensión y ABS | 3 | Eliminar los controles; ABS según dificultad | Afinado | **M/A**: conservar `100.100` en `runContext` o quedan huérfanos los récords; retos de taller fijan dureza; la prueba de humo comprueba 1,3 y ABS; `PhysicsTests` usa `absEnabled` |
| Cosmética y precios de estilos | 4 | Esconder en «Aspecto»; si sobran precios, hacerlos gratis, no borrar | Destino de las monedas | M: la prueba de humo comprueba compra y dibuja todas las combinaciones; respetar lo ya comprado |
| Acompañante | 3 | Esconder | Nada | B escondido; M borrado (`RiderRigTests`, ragdoll) |
| Hoja «Hazla tuya» | 3 | Eliminar si el inspector cubre todo en pausa | Personalizar sin salir de la partida | M: pruebas de humo de `customize()` y Touch Bar |
| Obstáculos, clima y noche | 3 | Esconder y fijar por ruta | Variedad | M: `WeatherTests`, `DaylightTests`; forman parte del contexto del récord |
| Menú de conos | 2 | Eliminar | Nada | B |
| Dificultad | 2 | **Conservar visible** (es un selector) | Esconderla frustra al novato | Ninguno |
| Modo sencillo y equilibrio asistido | 2 | Fusionar en Relajado, con cuidado | Ayuda independiente de la dificultad (accesibilidad) | M: prefiero dejarlo en Accesibilidad |
| Candados de rutas | 1 | **Conservar** | Metas intermedias | A: la prueba de humo comprueba compras de ruta |
| Ocultar 4 motos | 1 | **Conservar las 10**: diferencian al juego | Variedad | Ninguno si se conserva |
| Ayudas de accesibilidad (daltonismo, cámara lenta, ayuda tras caídas) | 1 | **Conservar** en Avanzado | Accesibilidad | B |

**Controles, modos y metajuego**

| Grupo | N | Veredicto | Qué se pierde | Dependencias y riesgo |
|---|---|---|---|---|
| Superman, sin manos, 360° | 3 | **Esconder, no eliminar** | Profundidad y animaciones propias | A si se borran: `TouchBarTests`, `RiderRigTests`, `ProgressTests`; misiones `spins`/`noHands` quedarían imposibles, igual que 2 logros |
| Invertido y voltereta | 2 | **Conservar** como núcleo, enseñar después | El invertido diferencia al juego | Ninguno |
| Frenos separados Z/X | 5 | Esconder | Nada si se conservan | A si se borran (invertido, `InputTests`) |
| Tecla E duplicada | 1 | Eliminar | Un atajo | B/M: reasignación y mando |
| Cambio manual | 3 | Esconder en Ajustes | Nada | M si se borra: `TransmissionTests`, `TouchBarTests` |
| Bifurcaciones y C | 2 | Fusionar en un aviso corto; conservar | Decisión de ruta | A si se quitan: `PhysicsTests`, `ChallengeTests`, humo. Elegir saltando exige física nueva |
| Reiniciar en Touch Bar al conducir | 1 | Eliminar | Un atajo | M: `TouchBarTests` |
| Diario | 7 (4 eliminar, 3 esconder) | Eliminar | Narrativa | M: `ContentTests`, contenedor del Centro |
| Secretos | 5 | Conservar estrellas y contador; quitar las notas en marcha | Las frases | B; M si se borran (`ContentTests` exige 15 con nota, monedas) |
| Marcadores top 10 | 4 | Eliminar; queda el récord | Historial | M: `ContentTests`, la prueba de humo comprueba la entrada |
| Ventana Centro del piloto | 1 (+6 fusiones) | Fusionar en «Progreso» | Un destino | M/A: humo exige 4 pestañas; atajo de Siri, Dock, menú, enlaces `center`, `journal`, `missions` |
| Retos de taller y objetivos como «modos» | 4 | Fusionar en una lista «Retos» | La historia de cada reto | M: `startPuzzle` en humo; `ContentTests` |
| Logros y misión semanal | 3 | Esconder; semanal como fila extra | Retención si se borran | M: `ProgressTests` |
| Carrera y circuito en un modo | 1 | Fusionar selector; **conservar circuito** y rival | La opción «mismo vehículo» | M: `RideRace`, humo |
| Tutorial | 2 | Autoarranque y botón «Aprender»; acortar | Lecciones avanzadas | M: `ProgressTests`, humo |
| Longitudes 3.000 y 6.000 m | 1 | Esconder | Récords por longitud | M: contexto de récord |
| Ayuda en alerta y párrafos de hardware | 3 | Esquema visual; Touch Bar y mando solo si existen | Nada | B |
| Ajustes únicos (⌘,) y botones de barra duplicados | 1 | Fusionar | Nada | M: pruebas de hojas |

**Lo que hay que defender**
- La física de equilibrio, la zona de maestría y el invertido.
- La caída con ragdoll.
- Las 10 motos con mecánica a la vista.
- El fantasma y los rivales.
- Las estrellas como motivo para saltar.
- La integración nativa de Mac y la accesibilidad.

El problema es lo que está a la vista, más que lo que existe: casi todo se arregla escondiendo.

**Orden sugerido**
1. Solo interfaz (riesgo bajo): HUD, duplicados y resultados.
2. Plegar el taller y los ajustes sin cambiar `runContext`.
3. Fusionar Progreso y el Centro del piloto, actualizando la prueba de humo.
4. No borrar trucos, economía ni física sin datos de uso.

Cualquier retirada de controles del inspector obliga a actualizar la prueba de humo en `/Users/usuario/wheelie-ride-mac/Sources/main.swift`.

## Jugador novato (primer arranque)

Arrancar es corto (Intro en el taller y luego ↑ + ←, caballito a los 1,9 s en la captura), pero nada lo dice: el recién llegado ve un configurador con decenas de datos, 12 teclas a la vez y una caída a los 2,4 s sin saber cómo evitarla. El juego de equilibrio, que es el núcleo, no se enseña y es de lo más pequeño en pantalla.

**Jerarquía propuesta:** En el primer arranque: 1) la moto en la carretera con [↑]+[←] grandes, ya jugando; 2) el equilibrio (zona verde y flecha de corrección) junto a la moto y los metros de caballito; 3) al caer, «Otra vez» con un consejo de una línea. Después aparecen, en este orden, el taller con RODAR dominante, el vehículo y la ruta. Desaparecen del primer minuto: fichas técnicas, misiones, monedas, candados, popups de ajustes, las 12 teclas, rpm, tramo, cronómetro y puntos.

### Hallazgos

- **[Crítico, M] El primer arranque es un configurador, no una invitación a jugar**
  - Evidencia: Visto en ux_01: 10 vehículos (7 con candado), 4 fichas técnicas (incl. «masa suspendida»), monedas dos veces, «misiones 0/4», popups de vehículo (duplica la lista), ruta, longitud, noche, reto, dificultad, fantasma, «Más ajustes» y dos récords a 0 m. «Rodar» está abajo a la derecha, gris y con menos peso que el nombre de la moto (gris quizá por la captura sin foco). El código (grep de tutorial/firstRun/showHelp) no tiene flujo de primer uso.
  - Propuesta: Primer arranque (stats.totals.runs==0): saltar el taller y abrir directamente la carretera con la Street 125 y dos teclas grandes. El taller aparece tras la primera salida. En el taller normal: botón «RODAR ↵» grande y de color de acento, centrado bajo la moto; ocultar fichas, récords a 0 y misiones. Aceptar también ↑ y Espacio para salir (hoy solo Intro, GameView.swift:225).
- **[Crítico, M] 12 teclas a la vez: el gesto del caballito se pierde**
  - Evidencia: Visto en ux_03/04/05/11: dos filas con acelerar, levantar, peso delante, frenos, saltar, frenar delante, frenar detrás, invertido, sin manos, giro 360°, superman y voltereta. Ninguna indica que ↑ y ← se pulsan JUNTAS (solo lo dice la Ayuda, ux_15). Además desaparecen a los 7 s (RideView+HUD.swift:214-219; lista en 245-256).
  - Propuesta: En las primeras salidas, una sola indicación grande junto a la moto: [↑]+[←] «mantén las dos», y que se quite cuando se haya logrado el gesto, no por reloj. Después, al subir: «suelta ← · pulsa →». Trucos y frenos separados: solo en la pausa.
- **[Crítico, M] El equilibrio no se enseña y la primera experiencia es volcar**
  - Evidencia: Visto: ux_05 (1,9 s, 2 m) a ux_07 (2,4 s, volcado, 10 m). En el código, el paso 2 del tutorial pide 4 m y el paso 3 pide soltar ← y «mantener ambas ruedas en el suelo» (RideTutorial.swift:38, 59): enseña a bajar la rueda, nunca a sostenerla.
  - Propuesta: Sustituir el paso 3 por «Aguanta 3 s en la zona verde» con flecha en vivo (→ si se pasa, ← si cae). En las 3 primeras salidas, usar la asistencia Relajado o un tope antivuelco, y avisar al pasar a Normal.
- **[Crítico, M] El medidor de equilibrio es diminuto frente a la velocidad**
  - Evidencia: Visto en ux_05: el caballito es una caja de 200 pt arriba, lejos de la moto, con título de 11 pt y barra de 4 pt (RideView+HUD.swift:108-126). La velocidad usa 38 pt abajo en el centro, más marchas y rpm (líneas 224-233), datos que no sirven para equilibrar.
  - Propuesta: Arco o barra gruesa pegada a la moto, con zona verde y flecha de corrección; metros en grande durante el caballito. Velocidad pequeña en una esquina; quitar rpm y marcha en automático; puntos, tiempo y tramo ocultos en las primeras salidas.
- **[Importante, S] El resultado obliga a leer y no dice cómo mejorar**
  - Evidencia: Visto en ux_08: «Otra vuelta» y 6 líneas, con ceros («0.0 m de invertido», «0 puntos (récord 0) · +0 monedas»), «cadena», «Diario: nueva página». El titular son los metros recorridos, no el caballito (RideView+Overlay.swift:46-63). Los dos botones se ven iguales (composición aproximada).
  - Propuesta: Una cifra gigante («6 m de caballito» + récord), un consejo según la causa («Suelta ← antes») y un botón dominante «Otra vez ↵»; «Taller» como enlace pequeño. Omitir líneas a cero y llevar el resto a «Detalles».
- **[Importante, M] El tutorial está escondido y es largo para quien no lee**
  - Evidencia: El reto por defecto es «Rodar libre» (GameView.swift:151); el tutorial es el noveno valor del popup Reto (RideChallenges.swift:6). Visto en ux_11: banner de frases a 12 pt que convive con las 12 teclas y todo el HUD. Seis pasos, incluida la voltereta con tres teclas (RideTutorial.swift:41).
  - Propuesta: Ofrecerlo solo en la primera salida, reducido a 3 pasos (acelera, levanta, aguanta), con teclas dibujadas en vez de frases y sin más HUD. Freno, salto y voltereta: avisos sueltos cuando tocan.
- **[Importante, S] Curiosear una moto bloquea «Rodar»**
  - Evidencia: Visto en ux_02: al pulsar Hyper R 1000, «Rodar» queda desactivado, con texto de cómo ganar monedas y un botón «Desbloquear Hyper R 1000 y Nieve · 320» ilegible y también desactivado. Código: playButton.isEnabled = canEdit && locked.isEmpty (NativeGarage.swift, hacia la línea 578).
  - Propuesta: Los bloqueados se previsualizan pero «Rodar» sigue activo y sale con el último vehículo y ruta válidos. Mostrar solo «Faltan 70» con barra. Plegar los bloqueados en una sola fila «7 por desbloquear».
- **[Importante, S] Tras la caída hay espera muda y el reintento rápido no se anuncia**
  - Evidencia: Código, no probado: el resultado llega 2,6 s después de caer (RideView+Simulation.swift:112); durante ese tiempo Intro no hace nada (GameView.swift:225) aunque R sí reinicia (línea 227), y en ux_07 no se indica.
  - Propuesta: Intro, Espacio o ↑ reinician ya durante la caída; mostrar «↵ otra vez» desde el primer segundo.

### Recortes

- *fusionar* Barra de 12 ayudas de teclas en carrera: Dejar un solo aviso contextual; la lista completa va en la pausa.
- *esconder* Fichas técnicas (velocidad, aceleración, suspensión, masa): No ayudan a decidir a un novato; dejarlas tras un botón de información.
- *eliminar* Popup «Vehículo» del panel derecho: Duplica la lista lateral, visible a la vez (ux_01); conservarlo solo si la lista está plegada (ux_14).
- *esconder* Ruta, longitud, noche, reto, dificultad y fantasma en el panel: Todo en un «Cambiar salida» plegado, con un resumen de una línea junto a Rodar.
- *eliminar* Segundo contador de monedas y «misiones 0/4» en la cabecera: Las monedas salen dos veces y las misiones no significan nada antes de la primera salida.
- *esconder* Invertido, sin manos, giro 360°, superman, voltereta y frenos separados: Presentarlos después de dominar el caballito; no descartarlos.
- *eliminar* Rpm y marcha en automático: Ruido en el HUD; mostrar la marcha solo en cambio manual.
- *fusionar* Ayuda en un alert de texto corrido (ux_15): Sustituir por un esquema de teclas visual, el mismo de la pausa; Touch Bar y mando en pestañas aparte.

## Jerarquía del taller

El taller se lee como una ficha técnica con un formulario al lado: cuatro cifras de catálogo, monedas repetidas y récords a 0 m pesan tanto o más que la única acción (Rodar) y que la única meta del juego (el caballito). Con jerarquizar y quitar duplicados basta; no hace falta rediseñarlo desde cero.

**Jerarquía propuesta:** 1.º La moto, grande, con su nombre y, justo debajo, el botón «Rodar ⏎». 2.º Tu mejor caballito (una línea, solo si es mayor que 0) y los dos indicadores Potencia y Caballito; si está bloqueado, candado y lo que falta. 3.º Reto, ruta y dificultad en el lateral, y arriba una cápsula discreta de monedas y misiones. Desaparecen o se guardan: cifras técnicas, saldo duplicado, récords duplicados, récord de ruta como placa, desplegable de vehículo redundante y textos explicativos fijos.

### Hallazgos

- **[Crítico, M] Las cifras técnicas ocupan el centro visual y no ayudan a decidir**
  - Evidencia: Visto: ux_01, ux_14, responsive_garage-820x600. Cuatro bloques de 26 pt con barra (RideView+Drawing.swift:122-136) llenan el tercio superior, casi la mitad del alto en la ventana pequeña, y empujan la moto abajo y a tamaño reducido. «Masa suspendida 170 kg» y «Suspensión 160/130 mm» no dicen si más es mejor, aunque la barra lo sugiere. Ninguna habla del caballito. docs/ESTILO.md:6 pide «cuatro cifras», así que habría que cambiar la guía.
  - Propuesta: Sustituir las cuatro cifras por dos indicadores sin unidades bajo el nombre: «Potencia» y «Caballito: fácil / medio / difícil» (5 puntos cada uno). Las cifras reales, en un botón (i) o popover «Ficha». La moto sube y crece hasta ser el elemento principal. Actualizar ESTILO.md.
- **[Crítico, M] Rodar está lejos del vehículo y compite con todo lo demás**
  - Evidencia: Visto: en ux_01 y responsive_garage-1360x760 el botón es una etiqueta de 15 pt (NativeGarage.swift:356) en el pie de la columna derecha, mientras el nombre va a 38 pt y el título «Ajustes de salida» a 24 pt (NativeGarage.swift:179). El gris de las capturas puede ser por falta de foco: no lo cuento como defecto. No hay pista visible de que Intro arranca (keyEquivalent en :348).
  - Propuesta: Poner un botón grande «Rodar ⏎» centrado bajo la moto, en el propio escenario, con color de acento y 17-20 pt. Es el único elemento de alto contraste de la pantalla. El inspector queda para opciones; quitar el título «Ajustes de salida» o bajarlo a 13 pt.
- **[Importante, S] Récords: dos placas grandes a 0 m en el primer arranque, sin contexto y repetidas en el inspector**
  - Evidencia: Visto: ux_01 y ux_02 muestran «Mejor caballito 0 m» y «Récord de ruta 0 m» con 26 pt, igual que las cifras técnicas. En ux_14 y responsive_garage-820x600 las placas tapan el reflejo y ocupan casi todo el ancho. En responsive_inspector-sport, Progreso repite distancia, caballito, invertido y puntos (NativeGarage.swift:326-329). Código: el récord depende de recordKey (RideView+Persistence.swift:19) y la placa no dice de qué combinación es.
  - Propuesta: Una sola línea bajo el nombre: «Tu mejor caballito: 37 m», oculta si es 0 (en su lugar, «Levanta la rueda con ←»). El récord de ruta pasa al selector de ruta o a la pantalla de resultados. Borrar las cuatro filas de récords de Progreso y dejarlas en «Estadísticas y logros».
- **[Importante, S] Las monedas aparecen dos o tres veces, junto a un contador de misiones que no se puede pulsar**
  - Evidencia: Visto: en ux_01, «150 monedas» está en la cápsula del escenario (RideView+Drawing.swift:138-141) y bajo «Ajustes de salida» (NativeGarage.swift:558), a la misma altura. responsive_inspector-sport muestra una tercera vez, «Saldo». «misiones 0/4» es texto suelto y las misiones están tras «Más ajustes» > Progreso.
  - Propuesta: Dejar solo la cápsula de monedas. Eliminar summaryLabel y la fila «Saldo». Junto a la cápsula, otra pulsable «Misiones 0/4» que abra el Centro del piloto.
- **[Crítico, M] El vehículo bloqueado no se nota en el escenario y el pie se convierte en un problema de cuentas**
  - Evidencia: Visto en ux_02: la Hyper R bloqueada se presenta igual que una propia (color, cifras, récords), sin candado ni precio en el centro. Abajo hay dos líneas de reglas de monedas, un botón apagado «Desbloquear Hyper R 1000 y Nieve · 320» que mezcla dos compras, y Rodar desactivado. La ruta bloqueada (Nieve) sigue elegida al cambiar de moto.
  - Propuesta: En el escenario: moto atenuada, candado y «Te faltan 70» con barra de progreso. Rodar nunca se desactiva: con algo bloqueado dice «Rodar con Street 125» (última combinación desbloqueada). Un desbloqueo por elemento. La explicación de cómo se ganan monedas, al pulsar la cápsula.
- **[Importante, S] El vehículo se elige y se nombra en tres sitios**
  - Evidencia: Visto: responsive_garage-1360x760 muestra «Sport 600» en la lista, como título de 38 pt y en el desplegable «Vehículo», que además es la primera sección del inspector. Código: vehiclePopup se crea siempre (NativeGarage.swift:212) y applyContext no lo oculta con la barra lateral visible; main.swift:36-42 dice que solo sustituye a la lista en ventana estrecha.
  - Propuesta: Ocultar la sección «Vehículo» cuando la barra lateral está visible. En ventana estrecha, poner flechas ‹ › junto al nombre en el escenario en vez del desplegable. El inspector empieza entonces en Reto y Ruta.
- **[Importante, S] El inspector obliga a leer y en ventana pequeña queda cortado**
  - Evidencia: Visto: responsive_garage-820x600 corta el texto de dificultad y ux_14 corta la descripción del reto a media línea. Con Carrera (responsive_garage-1360x760) hay dos descripciones, un segmentado, un desplegable y dos casillas antes de «Más ajustes». Código: challengeDetail y difficultyHint son siempre visibles (NativeGarage.swift:235-245).
  - Propuesta: A la vista solo Reto, Ruta y Dificultad, una fila cada uno. Descripciones como tooltip o (i). Longitud, Noche, rival, «mismo vehículo» y fantasma pasan a «Más ajustes».

### Recortes

- *esconder* Cifras «Suspensión» y «Masa suspendida» del escenario: No ayudan a elegir ni se interpretan sin conocimientos de motos; a una ficha bajo demanda.
- *eliminar* Subtítulo «monedas · misiones» del inspector y fila «Saldo»: Repiten la cápsula de monedas.
- *fusionar* Filas de récords en Progreso (distancia, caballito, invertido, puntos): Duplican las placas; su sitio es «Estadísticas y logros».
- *esconder* Desplegable «Vehículo» del inspector con la barra lateral visible: Selector duplicado que desplaza Ruta y Reto.
- *fusionar* Placa «Récord de ruta» del taller: Depende de la ruta elegida: mejor junto al selector de ruta o en resultados.
- *esconder* Descripciones fijas de reto y dificultad: Texto que hay que leer en cada visita; basta bajo demanda.

## Panel de ajustes

Los tres bloques a la vista son una buena base, pero el panel repite datos, obliga a leer y esconde bajo «Más ajustes» un cajón de unos 25 controles e informes que no son ajustes de salida. Lo urgente: que «Rodar» nunca quede bloqueado, poner primero el modo de juego y vaciar Afinado y Progreso.

**Jerarquía propuesta:** 1º «Rodar», siempre activo y fijo abajo. 2º Modo de juego (con rival solo en Carrera) y dificultad. 3º Ruta, con longitud solo cuando aplica y noche como interruptor pequeño. Después, dos entradas discretas: «Aspecto» y «Cambio» (solo si el vehículo tiene marchas). Desaparecen del panel: el desplegable de vehículo (salvo barra oculta), «Más ajustes» con sus subsecciones plegables, Progreso, la suspensión, ABS, la casilla del fantasma y los textos explicativos.

### Hallazgos

- **[Crítico, M] Probar algo bloqueado deja «Rodar» desactivado**
  - Evidencia: Visto en ux_14 y ux_02: con Hyper R y Nieve elegidas, «Rodar» está apagado y encima hay dos líneas de texto y el botón «Desbloquear Hyper R 1000 y Nieve · 320». En código: NativeGarage.swift:576 (playButton.isEnabled = canEdit && locked.isEmpty) y :625-627, que incluye también los cosméticos (:516-518). Que un estilo de casco o chaqueta bloqueado apague «Rodar» lo deduzco del código, no lo he visto.
  - Propuesta: Lo bloqueado se previsualiza, pero «Rodar» sigue activo y sale con la última combinación desbloqueada, con etiqueta corta si hace falta («Rodar con Street 125»). Desbloquear pasa a ser un botón secundario compacto («Desbloquear · 320») con progreso 150/320 en lugar del párrafo. No sumar dos compras en un botón: un candado por elemento. Los cosméticos bloqueados nunca bloquean la salida.
- **[Crítico, M] Orden invertido: lo que decide la partida (el modo) va tercero y puede quedar fuera de la vista**
  - Evidencia: ux_01: el primer bloque es «Vehículo», un desplegable que duplica la lista de la izquierda y el nombre grande del centro. «Reto» va tercero. En ux_14 (ventana mínima) Reto queda cortado y la dificultad no se ve. NativeGarage.swift:184 fija el orden y :245-249 crea el desplegable siempre.
  - Propuesta: Orden: Modo, Ruta, Dificultad y «Rodar» fijo. Mostrar el desplegable de vehículo solo cuando la barra lateral esté oculta. Quitar los chevrons de estos bloques esenciales (no tiene sentido plegarlos) y el título «Ajustes de salida», o reducirlo a 15 pt para ganar altura.
- **[Importante, S] Hay que leer para configurar: dos explicaciones y una casilla de fantasma en el bloque principal**
  - Evidencia: ux_01: bajo el desplegable aparece «Recorre la ruta y compite con tu mejor fantasma», bajo la dificultad «El equilibrio estándar del juego» y después «Mostrar mi mejor recorrido», en el primer arranque, cuando no hay ningún recorrido (MEJOR 0 m, RÉCORD 0 m). NativeGarage.swift:270-288 y :586; GameView.swift:155 lo activa por defecto. Las descripciones largas están en RideChallenges.swift:28-30 (circuito, infinito).
  - Propuesta: Quitar la casilla: fantasma siempre activo cuando exista (como mucho, un ajuste en el menú Visualización). Ocultar la descripción de dificultad en Normal y dejar en los demás solo el efecto («-25 % monedas»). Descripción del modo en una línea de 6 palabras como máximo, y el detalle completo en tooltip.
- **[Importante, S] «Más ajustes» exige doble clic y mezcla cosas de naturaleza distinta**
  - Evidencia: Deducido del código: las tres secciones avanzadas no están en openByDefault (NativeGarage.swift:186-187, :420, :448), así que abrir «Más ajustes» muestra tres cabeceras plegadas y hace falta otro clic. Las capturas responsive_inspector-* las enseñan todas abiertas solo porque uiFullImage las fuerza (:596). Desplegado mide unas tres pantallas (responsive_inspector-sport).
  - Propuesta: Quitar el plegado de dos niveles. Sustituir «Más ajustes» por dos filas que abran una hoja cada una: «Aspecto» (colores y estilos) y «Vehículo» (cambio y poco más). Progreso sale del panel. Así el panel no necesita desplazamiento.
- **[Importante, M] Afinado es un cajón de sastre con opciones que sobran**
  - Evidencia: responsive_inspector-sport: cambio con su ayuda, Dureza, Amortiguación, «Restaurar suspensión», texto de ayuda, Usar casco, Acompañante, ABS, Obstáculos y Clima, todo junto. NativeGarage.swift:313-343. Con la BMX, el texto sobre su desarrollo fijo ocupa el hueco del cambio (responsive_inspector-bmx, :533).
  - Propuesta: Eliminar los dos deslizadores de suspensión con su botón y ayuda (fijos al 100 % por vehículo) y ABS (que decida la dificultad). «Usar casco» va a Aspecto. Fundir Obstáculos y Clima con Noche en «Condiciones», o dejar el clima siempre activo. El cambio manual queda como única fila, sin párrafo (teclas en tooltip), y sin texto alguno en vehículos que no tienen marchas.
- **[Importante, M] Progreso no son ajustes: monedas y récords salen dos y tres veces**
  - Evidencia: ux_01: «150 monedas» está en la píldora del escenario y bajo el título del panel; al desplegar hay además «Saldo 150 monedas» (responsive_inspector-sport). Récord de distancia y Caballito repiten las tarjetas «Mejor caballito» y «Récord de ruta». Cuatro misiones en texto de 11 pt (NativeGarage.swift:345-359, :558) y «Estadísticas y logros…» abre un NSAlert con un muro de texto (:658-673), aparte del Centro del piloto (PilotCenter.swift:17-19).
  - Propuesta: Eliminar la sección Progreso y el NSAlert. Monedas solo en la píldora; pulsarla abre el Centro del piloto, donde viven misiones, estadísticas y récords. En el panel, como mucho una línea con la misión más cercana y su barra, que también abre el Centro.
- **[Importante, S] Dos personalizaciones distintas con opciones y nombres que no coinciden**
  - Evidencia: ux_16 (hoja «Hazla tuya», en partida): colores, casco, acompañante y «Conos en la carretera». En el inspector esa misma preferencia se llama «Obstáculos y charcos», y allí hay además estilos y decoración. main.swift:583-610 frente a NativeGarage.swift:290-343; el menú Partida también dice «Activar / desactivar conos».
  - Propuesta: Eliminar la hoja «Hazla tuya» y su botón de la barra en partida: cambiar el aspecto se hace en el taller. Si se conserva, que sea la misma vista «Aspecto» del taller, sin conos ni acompañante, y con un solo nombre («Obstáculos») en menú y panel.
- **[Menor, S] Controles que no aplican o que están repetidos fuera**
  - Evidencia: Código: el selector de rival y «El rival usa mi mismo vehículo» se muestran en Circuito (NativeGarage.swift:585) pero quedan en gris porque solo se habilitan en Carrera (:572-573). Noche está en el panel (:261-262), en el menú y como botón de la barra (main.swift:517, :577).
  - Propuesta: Mostrar el rival solo en Carrera y la casilla de mismo vehículo quitarla (siempre el mismo, que ya es el valor por defecto). Dejar Noche en un solo sitio visible, la fila de Ruta, y sacar su botón de la barra.

### Recortes

- *eliminar* Deslizadores Dureza y Amortiguación, «Restaurar suspensión» y su texto: Afinado de simulador que no ayuda a hacer un caballito y son cuatro elementos en el panel.
- *fusionar* Frenos ABS: Es una ayuda: debe ir dentro de la dificultad (Relajado con ABS, Experto sin él).
- *eliminar* Casilla «Mostrar mi mejor recorrido»: Activada por defecto y sin efecto hasta tener un récord.
- *eliminar* Casilla «El rival usa mi mismo vehículo»: Una decisión más para un caso marginal.
- *fusionar* Sección Progreso (saldo, misiones, récords): Con la píldora de monedas, las tarjetas de récords y el Centro del piloto ya está cubierta.
- *fusionar* NSAlert «Estadísticas y logros»: Llevarlo al Centro del piloto, con un solo destino para el progreso.
- *eliminar* Hoja «Hazla tuya» en partida: Duplica el taller con nombres distintos y solo aplica en la próxima salida.
- *esconder* Color de piel, estilos de casco y chaqueta, decoración: Cosmética: detrás de una sola entrada «Aspecto».
- *esconder* Clima dinámico y Obstáculos: Los valores por defecto sirven; si se conservan, juntos en «Condiciones».
- *esconder* Desplegable Vehículo del inspector: Solo hace falta cuando la barra lateral está oculta.
- *esconder* Llevar acompañante: Variante de nicho; va en Aspecto, solo en vehículos de dos plazas.

## Vehículos y economía

La economía no se entiende sin leer y no tira del jugador: candados sin orden ni estado, un botón que junta compras, y el resultado nunca dice cuánto falta para la siguiente moto. Sobran vehículos a la vista (10 en lista, 7 bloqueados de entrada), dos selectores de moto y toda la tienda de estilos.

**Jerarquía propuesta:** 1º La moto grande con su estado: «Rodar» si es tuya, o precio con barra y «Desbloquear» si no lo es. 2º La lista lateral ordenada por precio (6 motos y «Más motos»), con lo comprable destacado. 3º Saldo, una sola vez, arriba. En resultados: marca conseguida, luego +monedas con la barra hacia la siguiente moto, luego «Volver a salir». Desaparecen: saldo duplicado, desplegable de vehículo (con la barra visible), fórmula de ganancia en texto, precios de estilos y rutas, el botón combinado y las cifras de suspensión y masa.

### Hallazgos

- **[Crítico, M] No hay objetivo de desbloqueo: tras cada salida no se sabe cuánto falta para nada**
  - Evidencia: Visto: en ux_08 y ux_13 «+0 monedas» / «+84 monedas» van al final de una línea tras «0 puntos (récord 0)» (RideView+Overlay.swift:37). No aparece saldo, siguiente moto ni lo que falta. La explicación de cómo ganar solo sale en el taller, con una moto cara seleccionada, en 11 pt (ux_02; NativeGarage.swift:362 y 528).
  - Propuesta: En resultados, y como primer elemento bajo la marca conseguida, una sola barra: miniatura de la siguiente moto + «234 / 220». Al alcanzarla, botón «Desbloquear» ahí mismo. En el taller, sustituir la fórmula «1 cada 80 m…» por la misma barra.
- **[Importante, S] La lista no está ordenada y no distingue lo que ya puedes comprar de lo que no**
  - Evidencia: Visto en ux_01: orden 0, 0, 80, 0, 40, 80, 100, 220, 120, 150 (la Volt queda fuera de la vista). Con 150 monedas, Sport 600 (80, comprable) se ve igual que Hyper (220, no): miniatura lavada y candado gris. main.swift:71-73 solo devuelve «N monedas».
  - Propuesta: Ordenar las filas por precio: gratis primero y luego ascendente. Solo cambia el orden de presentación, no el índice guardado en «vehicle». Comprable: precio en color de acento y «Desbloquear». No comprable: candado y «faltan 70». Quitar el pie «Selecciona un vehículo para preparar tu próxima salida».
- **[Crítico, M] El botón de desbloqueo junta moto, ruta y estilos, y bloquea Rodar**
  - Evidencia: Visto en ux_02: «Desbloquear Hyper R 1000 y Nieve · 320» en gris, con 170 que faltan, y Rodar desactivado. Código: lockedItems() suma moto, ruta, casco, chaqueta y decoración (NativeGarage.swift:625-627) y se compra todo o nada (628-633). GameView.swift:205 impide salir si cualquiera está bloqueado, incluido un estilo. Mirar un casco caro deja sin poder jugar.
  - Propuesta: Rodar siempre activo: mirar algo bloqueado es solo vista previa y se sale con lo último desbloqueado. El botón de compra, uno por objeto y junto a lo que compra (la moto bajo la vista central). Los estilos bloqueados nunca deben impedir salir.
- **[Importante, S] Demasiadas monedas-destino: rutas y 9 estilos diluyen el único premio que importa**
  - Evidencia: Precios en RideProgress.swift:19-22 y RideCosmetics.swift:7,12,17: motos 790, rutas 260, estilos 415; unas 1.465 monedas con 150 iniciales. La base por recorrido es 1 cada 80 m (BikePhysics.swift:446), es decir, 15 por una ruta de 1.200 m más puntos/200 (RideProgress.swift:75-78). Los estilos están escondidos en tres desplegables de Más ajustes (responsive_inspector-sport).
  - Propuesta: Las monedas compran solo motos. Estilos gratis (o retirar los desplegables) y rutas abiertas. Queda una sola escalera corta y visible. Las compras ya hechas se conservan.
- **[Importante, M] Sobran vehículos: 10 en lista y 7 bloqueados en el primer arranque**
  - Evidencia: Visto en ux_01: la lista no cabe entera. Velocidades del README: Scooter 85 y Trial 80 km/h casi iguales; Scrambler 165 queda entre Enduro 125 y Sport 240. Que Cruiser, Volt y Scrambler aporten poco al caballito es una suposición mía: no lo he probado jugando.
  - Propuesta: Dejar 6 visibles en escalera: Street, BMX (gratis), Enduro, Sport, Trial, Hyper. Scooter, Scrambler, Cruiser y Volt van bajo «Más motos», sin borrar código, récords ni compras. Antes de retirarlas del todo, cambiar los retos de taller p3 (Scrambler) y p5 (Volt) en RideContent.swift:67 y 69.
- **[Importante, S] El saldo sale repetido y la moto se elige en dos sitios**
  - Evidencia: Visto en ux_01: «150 monedas» en la cápsula central y otra vez bajo «Ajustes de salida», más «Saldo 150 monedas» en Progreso (responsive_inspector-sport). La lista lateral y el desplegable «Vehículo» hacen lo mismo. El desplegable usa el emoji de candado y «220» sin unidad (ux_02; NativeGarage.swift:512), la lista usa el símbolo y «220 monedas».
  - Propuesta: Saldo solo en la cápsula central. Ocultar la sección Vehículo mientras la barra lateral esté visible y mostrarla solo si está plegada (como en responsive_garage-820x600). Un único formato de precio: icono de moneda + número, sin emoji.
- **[Importante, M] Las cuatro cifras de ficha no ayudan a elegir moto en un juego de caballitos**
  - Evidencia: Visto en ux_01/ux_02: Velocidad, Aceleración, Suspensión «130 / 120 mm» y «Masa suspendida 250 kg» ocupan la parte alta, con barras donde más masa parece mejor. Nada dice si es fácil o difícil levantarla, ni qué la distingue.
  - Propuesta: Sustituirlas por una frase de 2-3 palabras y un solo indicador: «Caballito: fácil / medio / difícil», más velocidad punta. El precio o la barra de desbloqueo ocupa el hueco liberado. Las cifras técnicas, a la ayuda o fuera.
- **[Menor, S] Las monedas salen sobre todo de logros y misiones que no se anuncian como la vía para ganarlas**
  - Evidencia: Visto en ux_13: 741 m dan +84, de los que 60 son «Combo de mil» (+30) y una misión (+30), y el texto de ayuda solo menciona metros y puntos (NativeGarage.swift:528). Además «0 puntos» convive con «Combo de mil», porque la cadena se perdió al caer.
  - Propuesta: En resultados, una sola cifra grande «+84» con la barra hacia la siguiente moto y el desglose plegado. Una sola fuente secundaria visible: la misión en curso con su premio. Quitar la línea de puntos cuando sea 0.

### Recortes

- *eliminar* Precios de casco, chaqueta y decoración (9 estilos, 415 monedas): Compiten con las motos, están escondidos y pueden dejar Rodar desactivado.
- *eliminar* Candados de rutas (Dunas, Nieve, Ciudad): Segunda escalera de precios que se mezcla con la moto en un mismo botón.
- *esconder* Scooter, Scrambler, Cruiser y Volt en la lista principal: Diez opciones abruman; bajo «Más motos» se conservan arte, récords y compras.
- *esconder* Desplegable «Vehículo» del inspector: Duplica la barra lateral; solo hace falta cuando esta está plegada.
- *eliminar* Saldo en el subtítulo del inspector y en Progreso: Ya está en la cápsula central.
- *eliminar* Ficha de Suspensión mm, Masa kg y Aceleración m/s²: No ayuda a decidir; se sustituye por la dificultad de caballito.
- *fusionar* Botón «Desbloquear X y Y y Z»: Con las monedas solo para motos, queda una compra única junto a la vista de la moto.

## HUD en una salida normal

El HUD muestra entre 5 y 7 placas y hasta 13 teclas a la vez, y lo único que decide el juego (el equilibrio) es una barra de 4 pt en el borde superior, lejos de la moto, mientras la cifra más grande es la velocidad. Hay que invertirlo: equilibrio junto a la moto, metros del caballito como protagonista y todo lo demás fuera o solo cuando cambie algo.

**Jerarquía propuesta:** 1º Equilibrio (arco o barra junto a la moto, con zona verde y color de estado). 2º Metros del caballito en curso, la cifra más grande, pegada al medidor; al tocar el suelo se desvanece. 3º Peligro inminente (obstáculo o bifurcación, icono más metros). Después, pequeño y en las esquinas: progreso de ruta (barra fina), puntos (multiplicador solo con cadena), objetivo del reto, posición o tiempo si se compite, y velocidad. Desaparecen: rpm, desgaste, clima escrito, nombres de tramo permanentes, distancia duplicada, distancia al rival, popups apilados, avisos de logros y comentarista en marcha, y el muro de 13 teclas. Sin caballito, la pantalla debería quedar casi limpia.

### Hallazgos

- **[Crítico, M] El medidor de equilibrio es pequeño y está lejos de donde mira el ojo**
  - Evidencia: Visto en ux_05: la moto está hacia (520,440) y el medidor arriba en el centro (750,58), a unos 450 px en una imagen de 1500 de ancho. La zona verde mide unos 25 px y la barra es fina. Código: RideView+HUD.swift:109 (ancho 200) y :122 (alto 4). Además solo aparece cuando wheelieDistance > 0,2 (:110), así que durante el levantamiento no hay guía.
  - Propuesta: Sustituirlo por un arco grueso (8-10 pt) alrededor de la rueda apoyada, o una barra ancha justo encima del piloto, con zona verde grande y color de estado (blanco, verde, naranja) legible con visión periférica. Mostrarlo en cuanto la rueda se despega o al pulsar levantar. Quitar los textos 'Caballito', 'Maestría' y '¡Límite!': basta color y símbolo (el símbolo se mantiene con 'No depender solo del color').
- **[Crítico, S] La jerarquía tipográfica premia la velocidad y las rpm, no el caballito**
  - Evidencia: Visto en ux_05: '24 km/h' a 38 pt en su propia placa, frente a '2 m' de caballito a 25 pt y la distancia a 28 pt. Debajo 'A2 · 4943 rpm'. Código: RideView+HUD.swift:226-235 contra :118.
  - Propuesta: Los metros del caballito en curso pasan a ser la cifra mayor (38-44 pt), junto al medidor. La velocidad baja a 17-18 pt sin placa propia, en una esquina. Las rpm se eliminan, y la marcha se muestra solo con caja manual (gear != 0 y no automática).
- **[Crítico, M] 13 teclas en dos filas al empezar, justo cuando el jugador no sabe nada**
  - Evidencia: Visto en ux_03, ux_04, ux_05 y ux_12: acelerar, levantar, peso, frenos, saltar, dos frenos separados, invertido, sin manos, giro 360, superman y voltereta. Código: RideView+HUD.swift:245-255; con el modo por defecto se ven los primeros 7 s de las 3 primeras salidas (:217). Supongo, por ese mismo código, que en el tutorial desaparecen a los 7 s aunque el paso siga pendiente.
  - Propuesta: Mostrar solo 2 teclas grandes: '↑ acelerar' y '← levantar', hasta el primer caballito de 5 m, y después '→ bajar'. Trucos, frenos separados y camino quedan en Ayuda y en la pausa, y se enseñan uno a uno al desbloquearlos o cuando tocan. En el tutorial, solo las teclas del paso actual mientras dure.
- **[Importante, S] La distancia se escribe tres veces en la placa izquierda**
  - Evidencia: Visto en responsive_size-760x520: '421 m', 'de 1.200 m', barra de progreso y 'Carrera · 422 / 1200 m'. En ux_10: '46 m', barra y 'Infinito · 47 m' (incluso con cifras distintas por redondeo). Código: RideView+HUD.swift:31-44 y :59-62; RideChallenges.swift:162-163.
  - Propuesta: Dejar solo la barra de progreso fina y, como mucho, 'quedan 780 m'. Quitar progressText en carrera e infinito. En retos, mostrar solo el objetivo en una línea con su barra ('Caballito 6/15 m'). Quitar 'TRAMO 2/4 · Técnica' y 'ZONA · COLINAS' permanentes: el cambio ya se avisa (RideView+Rules.swift:149-159).
- **[Importante, S] La placa de puntos apila hasta 8 niveles de texto**
  - Evidencia: Visto en responsive_size-760x520: POSICIÓN, distancia al rival, 'PUNTOS', 30, 'x1.0 · cadena 30', barra y '+30 Obstáculo esquivado'. Con niebla el verde de posición casi no se lee. Código: RideView+HUD.swift:75-106 permite además fantasma y 3 popups (RideScore.swift:34).
  - Propuesta: Solo la cifra de puntos, sin rótulo. El multiplicador aparece a partir de x1,5, con la barra de cadena. Un único popup, al lado de la moto. En carrera, solo '1º/4'; la diferencia en metros desaparece ('a 0 m del siguiente' en ux_09 no dice nada). El fantasma, un solo '+0,8 s' junto al reloj.
- **[Importante, M] Los avisos del centro mezclan peligro e información y obligan a leer**
  - Evidencia: Visto en snapshot_fork-ahead: 'BIFURCACIÓN en 111 m · C cambia de camino · elegido: NORMAL (obstáculos)'. En ux_12: panel de tutorial más píldora 'Paso 1 conseguido'. En ux_10: 'Pérdida de tracción' a los 4 s, donde va el medidor. Código: RideView+HUD.swift:165-210 compite con obstáculos, deslizamiento, bifurcación, tramos, logros y comentarista.
  - Propuesta: En marcha, solo peligro (icono más '12 m') y la bifurcación ('C ▲ alto' o 'C ▬ normal', sin frase). La pérdida de tracción se dibuja en la rueda (humo y marca, sin texto). Logros, misiones, comentarista, consejos de tramo (:198-200) y 'Próximo tramo' pasan a resultados. Los avisos nunca ocupan el hueco del medidor.
- **[Importante, S] Desgaste, clima y reloj son datos sobre los que casi nunca se puede actuar**
  - Evidencia: Código: la placa 'Neumáticos %/Amortiguadores %' aparece abajo a la izquierda desde tyreWear > 0,08 (RideView+HUD.swift:157-162). 'LLUVIA' y 'NIEBLA' repiten lo que ya se ve en la escena (ux_09; :51-53). El reloj sale en toda salida salvo en modo relajado (:68). La placa de desgaste no la he visto en las capturas elegidas.
  - Propuesta: Eliminar la placa de desgaste (como mucho, icono de rueda naranja por debajo del 80 %). Quitar la etiqueta de clima. Mostrar el reloj solo en contrarreloj, carrera, circuito o con fantasma activo.

### Recortes

- *eliminar* Rpm y marcha en automático/CVT: No cambian ninguna decisión; la marcha solo sirve en manual.
- *eliminar* Placa de neumáticos y amortiguadores: Porcentajes sin acción posible en marcha; la física puede seguir igual.
- *esconder* Placa grande de velocidad: Dato secundario en un juego de equilibrio; dejarlo pequeño en una esquina.
- *eliminar* progressText en carrera e infinito: Duplica la distancia que ya está arriba.
- *esconder* Nombre de tramo, zona, nivel y clima permanentes: Solo interesan en el momento del cambio, y el clima ya se ve.
- *esconder* Teclas de trucos y frenos separados en el HUD: Pasan a Ayuda y pausa, o se enseñan una a una cuando tocan.
- *fusionar* Comentarista, logros y misiones en marcha: Se juntan en la pantalla de resultados; en marcha distraen del equilibrio.
- *eliminar* Distancia en metros al rival: La posición y los rivales visibles bastan.
- *esconder* Reloj en ruta libre: Solo importa cuando se compite contra el tiempo.

## HUD cargado

El HUD responde a todo a la vez y el caballito, que es el juego, queda en un medidor de 200 px mientras la velocidad, las teclas y las placas laterales mandan. Hay que dejar tres cosas en pantalla (equilibrio, puntos y progreso) y pasar el resto a pausa, resultados o nada.

**Jerarquía propuesta:** 1º Equilibrio: medidor grande junto a la moto, con los metros del caballito como número principal. 2º Puntos y multiplicador (en carrera, la posición) en una sola placa fija arriba a la derecha. 3º Progreso: metros y barra fina arriba a la izquierda, más el objetivo si lo hay. Bajo demanda: un peligro con icono, 3 teclas al empezar y un evento de 3 palabras como máximo. Desaparecen el panel de desgaste, las rpm, las líneas duplicadas, la etiqueta de clima, los avisos de tramo, el comentarista y los logros en partida.

### Hallazgos

- **[Crítico, S] 12 teclas en dos filas justo cuando se aprende, también en tutorial y caída**
  - Evidencia: Visto: ux_03, ux_05, ux_12 (tutorial pide una tecla y muestra 12) y ux_07 (siguen durante la caída). Código: RideView+HUD.swift:201-205 (con el valor por defecto, primeras 3 partidas y 7 s), :233-244 (lista completa). RideView+Drawing.swift:52 solo oculta el HUD en taller, pausa y resultado.
  - Propuesta: En partida, solo 3 teclas grandes: ↑ gas, ← levantar, → bajar. Las demás salen de una en una cuando sirven (saltar ante el primer obstáculo). En tutorial, solo la tecla del paso. Ninguna durante la caída. La lista completa va a la pausa.
- **[Crítico, M] Jerarquía invertida: la velocidad pesa más que el equilibrio**
  - Evidencia: ux_05: velocidad en 38 pt con '24 km/h · A2 · 4943 rpm' en la placa central inferior; el caballito es una barra de 4 px arriba, lejos de la moto, así que hay que apartar la vista del piloto. RideView+HUD.swift:118-139 (medidor de 200 px, título 11 pt) frente a :210-218. El reloj sale en todos los modos salvo Relajado (:70-76), incluido Infinito (ux_10).
  - Propuesta: Medidor grande y sin texto junto a la moto (arco o barra gruesa con zona verde; rojo y vibración al límite) y los metros del caballito en el número más grande de la pantalla. Quitar rpm y marcha en automático. Velocidad pequeña en una esquina o fuera. Reloj solo en carrera, circuito y contrarreloj. Prototipar 2 variantes en Claude Design.
- **[Crítico, M] Un solo hueco de aviso: el ruido tapa los premios y se pierden sin verse**
  - Evidencia: Código: contextualNotice (RideView+HUD.swift:166-198) prioriza obstáculo > derrape > bifurcación (desde 260 m) > tutorial > parcial (4 s) > solo el último toast. Los toasts caducan a los 4 s aunque no se hayan mostrado y se recortan a 3 (RideView+Rules.swift:72,83). Logro, misión, secreto, adelantamiento, comentarista, ayuda activada y captura compiten ahí. Que se pierdan lo deduzco del código, no lo he visto.
  - Propuesta: En partida, solo dos tipos: peligro (icono) y un evento corto (3 palabras como máximo). Logros, misiones y diario pasan a resultados, con una sola tarjeta destacada. El comentarista, fuera de la partida.
- **[Importante, S] Placa izquierda repite la misma cifra hasta tres veces**
  - Evidencia: ux_10: '46 m', 'INFINITO · NIVEL 1', 'ZONA · COLINAS' e 'Infinito · 47 m' (además no coinciden). responsive_size-760x520 y feature-shots_hud-accessible: '575 m / de 1.200 m / TRAMO 2/4 · Técnica / NIEBLA / Carrera · 575 / 1200 m'. Código: RideView+HUD.swift:42-66 y RideChallenges.swift:152-165. En circuito se suman los tiempos de cada vuelta (:58-62).
  - Propuesta: Metros y barra, nada más. Una segunda línea solo si hay objetivo (p. ej. '9/15 m'). Eliminar progressText en carrera, infinito y contrarreloj; quitar nombre de tramo, zona y clima (la lluvia y la niebla ya se ven). Los tiempos por vuelta van a resultados.
- **[Importante, M] Placa derecha: hasta 8 líneas que crecen y encogen**
  - Evidencia: RideView+HUD.swift:79-108: fantasma, posición, distancia al rival, 'PUNTOS', total, 'x1.1 · cadena 66', barra y hasta 3 textos flotantes. En snapshot_weather-storm se apilan dos '+Obstáculo esquivado' idénticos bajo una cadena que repite el total (66 y 66). En responsive_size-760x520 'POSICIÓN 1/2' en verde casi no se lee sobre fondo claro.
  - Propuesta: Altura fija: puntos, 'x1.5' y una barra de cadena. Un solo '+30' flotando junto a la moto, sin frase y sin avisar de obstáculos esquivados. En carrera, sustituir puntos por '2º' grande; quitar la distancia al rival y dejar el fantasma como '±0,4 s'.
- **[Importante, S] Avisos redundantes o sin acción posible**
  - Evidencia: '⚠ Pérdida de tracción' con estilo urgente en una aceleración normal a 75 km/h (ux_10; umbral 0,25 en HUD.swift:179). 'Cono a N m' usa 0,7 s de antelación (:167) y la cámara ya enseña unos 0,65 s (RideView+Simulation.swift:343), o sea, casi se ve. La bifurcación es una frase de unas 12 palabras (:185-186) y hay consejos de terreno en prosa (:199-201 aprox., 'Anticipa los cambios de pendiente…'). 'Tramo N completado' no aporta nada.
  - Propuesta: Eliminar consejos de terreno, 'Próximo tramo', 'Tramo completado' y el cartel de camino actual. Derrape: humo y vibración, sin texto. Obstáculo: un triángulo en el borde derecho, solo a alta velocidad. Bifurcación: dos flechas con la tecla C.
- **[Importante, S] Panel de desgaste: porcentajes que no piden ninguna decisión**
  - Evidencia: RideView+HUD.swift:156-162: 'Neumáticos %' y 'Amortiguadores %' abajo a la izquierda. Por fórmula solo bajan hasta 70 % y 65 %, y afectan a agarre y amortiguación (BikePhysics.swift:174, 278). No he visto el panel en capturas ni he encontrado forma de repararlos en marcha.
  - Propuesta: Eliminar el panel. Si se quiere conservar la mecánica, que se note en el humo y el sonido, o mostrar un único icono cuando el estado sea realmente crítico.
- **[Importante, M] El tutorial enseña con párrafos y con el HUD completo encima**
  - Evidencia: ux_12: título, frase de 17 palabras en 12 pt, barra, píldora 'Paso 1 conseguido', reloj, puntos, placa de distancia, velocímetro y 12 teclas. RideTutorial.swift:44-53 tiene instrucciones de dos frases (corregir, voltereta). En ventanas estrechas el panel baja bajo las placas laterales (HUD.swift:147, lo deduzco del código).
  - Propuesta: En el tutorial ocultar placas, reloj y puntos. Instrucción como tecla grande animada más 2 o 3 palabras ('Mantén ← '), junto a la moto. El paso superado se celebra con un check y sonido, sin píldora aparte.

### Recortes

- *eliminar* Panel de neumáticos y amortiguadores: No pide ninguna decisión en marcha.
- *eliminar* rpm y marcha en el velocímetro (automático): No ayudan al equilibrio; dejar la marcha solo en cambio manual.
- *eliminar* progressText en carrera, infinito y contrarreloj: Duplica metros, barra y reloj.
- *eliminar* Comentarista en partida: Es texto que ocupa el hueco de los avisos útiles; como mucho, una línea en resultados.
- *eliminar* Avisos de tramo, próximo tramo y consejos de terreno: Informativos y sin acción inmediata.
- *esconder* Barra de 12 teclas: A la pausa; en partida, 3 teclas y el resto contextual.
- *esconder* Logros, misiones, diario y secretos durante la partida: Pasan a resultados; en partida basta un sonido.
- *esconder* Nombre de tramo o zona, etiqueta de clima y tiempos por vuelta: El clima ya se ve; lo demás es material de resultados.
- *esconder* Reloj en libre, infinito y retos sin tiempo: No influye en el objetivo.
- *fusionar* Popups, cadena y puntos en la placa derecha: Un total, un multiplicador con su barra y un '+N' junto a la moto.

## Tutorial y ayudas

Hoy se aprende leyendo: 12 teclas a la vez, un tutorial escondido que dicta frases y una ayuda que es un muro de texto. Lo único que importa (gas, levantar, sostener en la zona verde) no se enseña de forma visual ni en el primer arranque.

**Jerarquía propuesta:** 1º La tecla que hay que pulsar ahora, grande y junto a la moto (↑, luego ←, luego →). 2º El medidor de equilibrio con la zona verde y las flechas de corrección. 3º El progreso del paso, en una barra con 2-3 palabras, y la velocidad. Desaparece durante el aprendizaje: la fila de 12 teclas, crono, puntos, tramos, distancia, marcha/rpm, las frases largas y el muro de texto de la ayuda.

### Hallazgos

- **[Crítico, M] El tutorial está escondido y el primer arranque no enseña nada**
  - Evidencia: Visto: ux_01 abre el taller con 'Rodar libre' y ninguna mención al tutorial; ux_03 arranca directo a 1.200 m. Código: .tutorial es el último caso del desplegable 'Reto' (RideChallenges.swift:6, NativeGarage.swift:266). No he encontrado ningún lanzamiento automático según totals.runs o tutorialDone.
  - Propuesta: Si no hay salidas y tutorialDone es false, el primer 'Rodar' abre una lección jugable sin elegir nada, con un botón 'Saltar' (Esc). Después queda como 'Aprender' en la pausa y en el menú Ayuda, fuera del desplegable de retos.
- **[Crítico, S] Doce teclas en pantalla desde el segundo 0**
  - Evidencia: Visto: ux_03, ux_05 y ux_11 muestran dos filas con 12 combinaciones (Z, X, E, H, G, V, T+flechas...), también en el paso 1 'Acelera'. Compiten con la moto y con la lección. Código: RideView+HUD.swift:245-258. Desaparecen a los 7 s o tras 3 salidas, se haya aprendido o no (HUD.swift:217).
  - Propuesta: Mostrar solo lo que toca: primero una tecla grande '↑' junto a la moto; al superar 20 km/h, '←'; con la rueda arriba, '→'. Cada una se quita cuando el jugador la usa bien, no por cronómetro. Sacar la fila de extras del HUD y enseñar cada truco con una sola tecla la primera vez que sea posible usarlo.
- **[Crítico, M] El tutorial no enseña a sostener el caballito, que es el juego**
  - Evidencia: Código: el paso 2 pide solo 4 m de caballito y el paso 3 pide soltar y apoyar las dos ruedas 1 s (RideTutorial.swift:54-61). Ningún paso menciona la zona verde. Visto: en ux_05 el medidor 'Caballito 2 m' tiene una franja verde sin etiqueta ni indicación de qué tecla la corrige.
  - Propuesta: Tutorial de 3 pasos visuales: gas, levantar, aguantar 3 s en verde. En el medidor grande, poner '→' en el extremo de vuelco y '←' en el de caída, y que parpadee la tecla que toca. Frenar, saltar y voltereta pasan a avisos sueltos posteriores.
- **[Crítico, S] Una caída reinicia el tutorial desde el paso 1**
  - Evidencia: Código: start() llama a resetRunState(), que hace tutorial=RideTutorial() (GameView.swift:206, RideView+Rules.swift:18). El tutorial además corre sobre la ruta de 1.200 m (ux_11: 'TRAMO 1/4', crono y puntos). Supongo que la meta puede llegar antes de la voltereta; en ese caso saldría 'Ruta completada' con la lección a medias (Overlay.swift:34). No lo he probado.
  - Propuesta: Al caer, reaparecer a los 1-2 s en el mismo paso, sin panel de resultados. Pista sin final ni caídas penalizadas, y HUD sin crono, puntos, tramos ni distancia: solo velocidad, medidor y la tecla.
- **[Importante, M] Las instrucciones son frases largas, pequeñas y con teclas escritas a mano**
  - Evidencia: Visto: ux_12 muestra una frase de unos 90 caracteres a 12 pt arriba, lejos de la moto, mientras se conduce a 55 km/h. El paso 6 son dos frases (RideTutorial.swift:42). Las teclas van fijas en el texto, así que no siguen el remapeo ni sirven con mando.
  - Propuesta: Sustituir el texto por 2-3 palabras ('Levanta') y teclas dibujadas grandes, generadas desde keyMap o con glifos del mando activo, que se iluminan al pulsarlas. La barra de progreso, más gruesa (hoy mide 3 px).
- **[Importante, M] La ayuda es un muro de texto e incompleto**
  - Evidencia: Visto: ux_15 tiene unas 25 líneas que mezclan teclado, mando, técnica y Touch Bar. No aparecen H (sin manos), G (giro), V (superman) ni C (camino), que el HUD sí anuncia. El botón dice 'A rodar' pero solo cierra la hoja y reanuda si se estaba rodando (main.swift:563-571).
  - Propuesta: Una hoja visual: dibujo de teclado con 4 teclas grandes (↑ ← → ↓) más Espacio, y 'Más trucos' plegado con la lista completa. Mando en otra pestaña, solo si hay uno conectado. Botón 'Entendido' y, al lado, 'Practicar'. Quitar los párrafos de Touch Bar.
- **[Importante, S] Desde la pausa no se puede ver los controles**
  - Evidencia: Visto: ux_06 ofrece Continuar, Reiniciar ruta y Volver al taller. Código: RideView+Overlay.swift:22-26 no tiene botón de controles; la ayuda solo está en el menú Ayuda (main.swift:579).
  - Propuesta: Mostrar en el panel de pausa el mismo diagrama de 4 teclas, ya visible sin pulsar nada, y un enlace 'Aprender' para la lección.
- **[Importante, S] Al caer no se dice qué hacer la próxima vez**
  - Evidencia: Visto: ux_08 da seis líneas (metros, '0.0 m de invertido', '0 puntos (récord 0)', '+0 monedas', cadena perdida, frase de humor, diario) y ningún consejo. El momento de la caída es cuando más se aprende.
  - Propuesta: En las primeras salidas, sustituir las notas por un solo consejo según la causa del vuelco, con la tecla dibujada ('Te fuiste atrás: toca → antes'). Dejar como titular los metros de caballito y 'Otra vez' con Intro.

### Recortes

- *esconder* Fila de teclas extra en el HUD (Z, X, E, H, G, V, T): Son trucos avanzados; van a la ayuda o a un aviso contextual de una tecla.
- *fusionar* 'Tutorial guiado' dentro del desplegable Reto: No es un reto: debe ser la primera salida automática y un botón 'Aprender'.
- *esconder* Pasos de frenar, saltar y voltereta del tutorial: Alargan la primera lección; se enseñan después, de uno en uno.
- *esconder* Párrafos de Touch Bar y mando en el diálogo de ayuda: Solo interesan si ese dispositivo está presente.
- *fusionar* Ajuste de tres opciones 'Ayudas de teclas': Con ayudas que se retiran al aprender basta un interruptor 'Mostrar teclas'.
- *esconder* Teclas Z y X (frenos separados) en lo que se enseña: Con ↓ (frenos combinados) basta para aprender.
- *eliminar* Crono, puntos, tramos y distancia durante el tutorial: No aportan nada a la lección y distraen.

## Controles

El juego es de equilibrio con cinco controles (gas, peso atrás, peso delante, freno y salto), pero enseña hasta doce a la vez y suma trucos, marchas, carril y tres sistemas de mando. Hay que dejar esos cinco como mapa visible, fusionar los trucos en un solo botón y quitar los duplicados.

**Jerarquía propuesta:** 1º Los cinco controles que deciden el caballito: gas (↑), levantar (←), bajar (→), freno (↓) y salto (Espacio). Son los únicos que salen en el HUD, el tutorial, la Touch Bar y la primera vista de la ayuda, siempre con los mismos nombres. 2º Un único botón Truco (T / X), presentado cuando el jugador ya salta. 3º Pausa (Esc/P) y repetir (R o Espacio al terminar), solo en pausa y resultados. En Avanzado: frenos separados, cambio manual y reasignación de teclas. Desaparecen: V, H, G como tecla propia, E, C y los modos de ayuda duplicados.

### Hallazgos

- **[Crítico, S] La primera salida muestra dos filas con 12 teclas, también en el paso 1 del tutorial**
  - Evidencia: Visto en ux_03-salida-segundo0.png y ux_11-tutorial-inicio.png: acelerar, levantar, peso delante, frenos, saltar, Z, X, E, H, G, V y T+←/→. En el tutorial conviven con 'Mantén ↑'. RideView+HUD.swift:244-255 pinta 'basics' y 'extras' juntos; showKeyHints (línea 216-217) las retira a los 7 s, demasiado poco para leerlas.
  - Propuesta: Al salir, solo cuatro teclas grandes: ↑ gas, ← levantar, → bajar, ↓ freno. Espacio y Truco aparecen la primera vez que sirven. En el tutorial, una sola tecla grande, la del paso actual, sin la tira. Borrar la fila 'extras' del HUD; el resto se consulta en la pausa.
- **[Crítico, M] Demasiados controles de truco: T+flecha, G, V, H, E y además C**
  - Evidencia: RideInput.swift:6-8 define 12 acciones remapeables, más Q, F, C, P, R, Esc y Return. README.md:85-91. La voltereta pide gas, Espacio, T y ←/→ encadenados. G, V y H son variantes de puntuación que no afectan al equilibrio (RideScore.swift:73-75).
  - Propuesta: Un solo botón 'Truco' (T): en el aire con ←/→ hace voltereta y solo hace giro 360. Quitar superman (V) y sin manos (H) como controles; el gesto sin manos puede quedar automático como celebración (RideView+Simulation.swift:47 ya lo hace). Sustituir C por 'saltar antes de la bifurcación = camino alto', o quitar las bifurcaciones. Retirar o adaptar las misiones de sin manos y giros (RideMissions.swift:54-56) y sus logros.
- **[Crítico, S] R reinicia al instante y está junto a E (invertido) y T (truco)**
  - Evidencia: GameView.swift:227: 'case 15: if mode != .garage { start() }', sin confirmación ni mantener pulsado, también en plena partida. Un dedo desviado al buscar E o T borra la vuelta y la cadena de puntos. El riesgo de pulsarla sin querer lo deduzco de la disposición del teclado; no lo he probado.
  - Propuesta: En marcha, exigir mantener R unos 0,6 s con un anillo de progreso, o dejar R solo en pausa y resultados (⌘R ya existe en el menú). En caída y resultados, que siga siendo instantáneo y que Espacio también repita.
- **[Importante, S] Cuatro formas de frenar e invertido duplicado**
  - Evidencia: ↓/S combinado, Z delantero, X trasero y E invertido (README.md:80-83). GameView.swift:219 confirma que E es solo una macro de freno + peso delante, o sea ↓+→.
  - Propuesta: Un solo freno (↓). Invertido = ↓+→, explicado una vez. Quitar Z, X y E del mapa por defecto, de la ayuda y de la Touch Bar; si se quiere conservar, como opción 'Frenos separados' en Avanzado. Cambio manual (Q/F) también solo en Avanzado.
- **[Importante, S] La Touch Bar ofrece 14 controles opcionales y de serie no trae Salto**
  - Evidencia: TouchBarController.swift:200-204: por defecto GAS, LEVANTAR, BAJAR, FRENO, estado, pausa y reinicio; permitidos además DELANTE, DETRÁS, marchas, SALTO, TRUCO, INVERTIDO, SIN MANOS, GIRO 360 y SUPERMAN. Con solo Touch Bar no se puede saltar sin personalizar, y el tutorial pide saltar (RideTutorial.swift:40). Reiniciar queda pegado a Pausa. No probado en hardware.
  - Propuesta: Barra fija: LEVANTAR, BAJAR | SALTO, FRENO, GAS | Pausa. Quitar Reiniciar durante la conducción. Truco como único botón opcional y retirar los demás de la lista de personalización.
- **[Importante, M] La ayuda es un muro de texto y además está incompleta**
  - Evidencia: Visto en ux_15-ayuda.png: unas 25 líneas que mezclan teclado, mando y Touch Bar. main.swift:564 no menciona H, G, V ni C, que sí salen en el HUD; tampoco cruceta arriba/abajo (superman y 360, RideInput.swift:61-62). El mismo control se llama 'peso delante', 'inclinarte hacia delante' y 'BAJAR'.
  - Propuesta: Sustituir por una sola lámina: dibujo de las cuatro flechas y Espacio con una palabra cada una (GAS, LEVANTAR, BAJAR, FRENO, SALTO), más 'Ver todo' plegado, con pestañas Teclado y Mando según lo conectado. Usar esos mismos nombres en HUD, tutorial, teclas y Touch Bar.
- **[Importante, S] El mapa del mando repite entradas y mezcla inclinación con trucos en la cruceta**
  - Evidencia: RideInput.swift:49-63: A y RT son gas, B y LT frenan, LB invertido, RB sin manos, cruceta izquierda/derecha inclina y arriba/abajo hace superman y 360. RideFeedback.swift:118-120: marchas en los pulsadores de los sticks. Solo hay comandos de pausa y marchas, así que no se puede volver al taller ni reiniciar (GameView.swift:172-175). Las diagonales accidentales en la cruceta son una suposición.
  - Propuesta: RT gas, LT freno, stick izquierdo peso, A salto, X truco, Menú pausa; en resultados, A repite y B va al taller. Quitar LB, RB, cruceta arriba/abajo y marchas en los sticks.
- **[Importante, S] Varias ayudas de conducción hacen lo mismo que la dificultad**
  - Evidencia: RideView+Access.swift:9-10: 'Relajado' y 'Modo sencillo' producen exactamente el mismo gas y equilibrio automáticos; además existen 'Equilibrio asistido' y 'Ayuda automática tras caídas' (AccessibilitySheet.swift:107-110).
  - Propuesta: Dejar solo el selector Relajado / Normal / Experto. Eliminar 'Modo sencillo' y 'Equilibrio asistido' (migrando a Relajado a quien los tenga activos) y que la ayuda tras caídas sea automática sin casilla.

### Recortes

- *eliminar* Superman (V, cruceta arriba, botón Touch Bar): Una tecla propia para una variante de puntos en el aire, ajena al equilibrio.
- *eliminar* Sin manos como control (H, RB, Touch Bar): Anula peso y freno delantero y añade reglas; puede quedar como celebración automática.
- *fusionar* Giro 360 con tecla propia (G): Dentro del botón Truco. El propio README dice que es una ilusión visual.
- *eliminar* Tecla E / LB de invertido: Duplica exactamente ↓+→.
- *esconder* Frenos separados Z y X (y DELANTE/DETRÁS en Touch Bar): Matiz de simulación; el freno combinado basta.
- *esconder* Cambio manual Q/F y marchas en mando y Touch Bar: El cambio es automático por defecto.
- *fusionar* Tecla C de bifurcación: Elegir camino saltando evita una tecla y un aviso largo.
- *fusionar* Modo sencillo y Equilibrio asistido: Ya los cubre la dificultad Relajado.
- *eliminar* Reiniciar en la Touch Bar durante la conducción: Está junto a Pausa y borra la vuelta con un roce.

## Caída y pausa

Reintentar ya es barato en teclas (una: Retorno o R), pero el jugador no lo sabe, espera 2,6 s fijos y aterriza en un parte de 6 a 10 líneas donde no se ve qué ha conseguido ni qué hacer. La caída debe ser saltable y el resultado quedarse en una cifra, una comparación y un botón.

**Jerarquía propuesta:** Caída: 1º la escena limpia, 2º la pastilla «↩ Otra vez» (desde 0,6 s); desaparecen HUD, velocímetro y teclas.
Resultado: 1º los metros de caballito en grande, 2º la comparación con el récord, 3º el botón «Otra vez ↩». Debajo y discretos: monedas en una línea, «Detalles» y «Taller». Desaparecen la gráfica, el comentario, el diario y los valores a cero.
Pausa: 1º «Continuar», 2º las teclas básicas, 3º «Reiniciar» y «Taller» discretos; desaparece la frase de relleno.

### Hallazgos

- **[Crítico, S] La caída impone 2,6 s y la única forma de saltarla está oculta**
  - Evidencia: Código: RideView+Simulation.swift:111-112 pasa a resultados cuando crashTime>2.6, en tiempo real (la cámara lenta no lo alarga más). En ese estado Retorno no hace nada (GameView.swift:225), el botón de la barra está desactivado (main.swift:513) y la Touch Bar bloqueada (GameView.swift:200). R sí reinicia (GameView.swift:228), pero nada lo indica (ux_07). En ux_07/08 la salida había durado 2,4 s, así que la escena dura más que la partida.
  - Propuesta: Desde 0,6 s de caída, aceptar Retorno, Espacio, R, clic y el botón A del mando para volver a salir, con una pastilla pequeña «↩ Otra vez». Sin entrada, mostrar el resultado a los 1,5 s y dejar que el piloto siga rodando detrás del panel. Los datos ya se guardan al instante de caer (Simulation.swift:84), así que saltar no pierde nada.
- **[Crítico, M] El panel de resultado es un informe y no dice lo importante**
  - Evidencia: Capturas ux_08 y ux_13 (7 y 8 líneas; ux_13 añade gráfica). Primero salen los metros de recorrido, no el caballito, que es el núcleo. «0.0 m de invertido» es ruido. «0 puntos (récord 0)» convive con «Perdiste 3309 puntos», que desconcierta y desanima. No hay comparación con el récord de caballito. RideView+Overlay.swift:44-56 puede añadir además tramos, rival, reto y notas sin límite.
  - Propuesta: Dejar arriba una cifra grande, los metros de caballito de esta salida, y debajo una sola línea («Récord 41 m, te faltan 4» o «Récord nuevo»). Como mucho una recompensa («+84 monedas, 2 logros»). Botón principal «Otra vez». El resto va a un «Detalles» plegado o al Centro del piloto. Quitar la frase de comentario, la nota del diario, la línea de puntos perdidos y todo valor a cero.
- **[Crítico, M] En el tutorial, una caída borra todo el progreso**
  - Evidencia: Código, no visto en ejecución: resetRunState crea tutorial=RideTutorial() (RideView+Rules.swift:18) y la caída (Simulation.swift:74-84) no distingue el tutorial, así que tras 2,6 s y el panel de resultados «Volver a salir» empieza en el paso 1 de 6.
  - Propuesta: En el tutorial no abrir el panel de resultados. A los 0,8 s de caer, recolocar la moto y repetir solo el paso actual, conservando los anteriores, con un aviso de una línea («Otra vez: suelta un poco el gas»).
- **[Importante, S] Ningún botón muestra su tecla y Espacio o clic no reintentan**
  - Evidencia: ux_06 y ux_08: botones sin atajo. Espacio (código 49) solo actúa en marcha (GameView.swift:231) y el clic en la vista solo da foco (GameView.swift:242). Esc en resultados saca al taller (GameView.swift:226), mientras que en marcha y en pausa Esc pausa o continúa, así que dos Esc seguidos pueden echar al jugador de la pantalla.
  - Propuesta: Escribir la tecla en el botón («Otra vez ↩», «Continuar Esc») y aceptar Espacio en resultados tras unos 0,4 s para evitar saltos involuntarios. «Volver al taller» pasa a enlace discreto, no a botón del mismo tamaño que el principal.
- **[Importante, S] R reinicia en plena salida sin aviso y está junto a E y T**
  - Evidencia: Código: GameView.swift:228 llama a start() con una sola pulsación en marcha o en pausa. E es invertido y T voltereta (RideInput.swift, teclas por defecto). Un dedo desviado tira la salida y la cadena de puntos.
  - Propuesta: En marcha, exigir mantener R 0,4 s con un anillo de progreso. En caída y resultados, dejarla instantánea. ⌘R puede seguir igual.
- **[Importante, S] Al caer sigue todo el HUD, con 12 teclas de ayuda sobre la escena**
  - Evidencia: ux_07: dos tiras de atajos, velocímetro «22 km/h · A2 · 5707 rpm», cronómetro, puntos y tramo mientras el piloto vuela. RideView+Drawing.swift:64 solo oculta el HUD en taller, pausa y resultado. La pausa, donde sí hay tiempo para leer, no enseña ninguna tecla (ux_06).
  - Propuesta: En .crashing ocultar todo el HUD salvo la pastilla de reintento. Mover la chuleta completa a la pausa y dejar en marcha solo 3 teclas (gas, levantar, freno).
- **[Importante, S] Tras reintentar o continuar, una tecla ya pulsada no responde**
  - Evidencia: Deducido del código, sin probar: start() y pause() vacían la entrada (clearInput, GameView.swift:206 y 210) y keyDown descarta las repeticiones (GameView.swift:223). Quien mantiene ↑ mientras pulsa R o Retorno sale sin gas hasta soltarla y volver a pulsar.
  - Propuesta: Al empezar o reanudar, releer las teclas físicamente pulsadas (CGEventSource.keyState), o aceptar las repeticiones para las teclas de conducción. Verificarlo jugando.
- **[Menor, S] La gráfica de la ruta no aporta y apenas se ve**
  - Evidencia: ux_13: solo destacan las bandas naranjas de «aire». La línea de velocidad y su área son blancas fijas (RideRunChart.swift:38-43) sobre panel claro. La captura es una composición aproximada, así que el contraste real con Liquid Glass está por comprobar. Además, alarga el panel unos 100 px antes de los botones.
  - Propuesta: Quitarla del panel de resultado. Si se conserva, llevarla a «Detalles» y usar colores semánticos (labelColor).

### Recortes

- *esconder* Gráfica de velocidad en el resultado: Es análisis posterior que no ayuda a decidir si reintentar.
- *eliminar* Frase de comentario («El caballito ganó esta vez») y «Diario: nueva página»: Texto que hay que leer y no cambia nada de lo que hará el jugador; el diario ya se consulta en el Centro del piloto.
- *fusionar* Logros, misiones, marcadores y premios como líneas separadas: Basta una línea «+N monedas · 2 logros» que se pueda desplegar.
- *esconder* «Perdiste N puntos», «0.0 m de invertido», tramos frente al fantasma: Son datos secundarios o negativos; van en «Detalles» y nunca con valor cero.
- *eliminar* «Tu ruta sigue aquí.» en la pausa: Relleno; ese espacio es mejor para las teclas.
- *esconder* HUD y ayudas de teclas durante la caída: No se puede conducir en ese momento y tapan la escena.

## Resultados

La pantalla de resultados es un párrafo centrado de 6 a 9 líneas sin número protagonista, sin decir si has mejorado y con la recompensa enterrada. Debe leerse en 2 segundos: cuánto aguantaste el caballito, si es récord, qué ganaste y "Otra vez".

**Jerarquía propuesta:** 1º Caballito de la partida en grande, con "Nuevo récord" o cuánto faltó. 2º Botón "Otra vez" (Intro o R), el único con color. 3º Una barra de recompensa: monedas ganadas y distancia al siguiente desbloqueo. Después, en pequeño, recorrido y puntos (si no son 0) y el enlace "Taller". Desaparecen la gráfica, la frase de comentario, el diario, el marcador y la lista de notas. En carrera o circuito, el puesto pasa a ser el dato número 1.

### Hallazgos

- **[Crítico, M] No hay dato protagonista: todo pesa igual**
  - Evidencia: Visto en ux_08 y ux_13: tres líneas idénticas de 15 pt con 5 o 6 cifras (recorrido, caballito, invertido, puntos, récord, monedas), bajo un título de 30 pt que no dice nada. Código: RideView+Overlay.swift:37 y :39 concatenan texto, y :51-57 solo distingue dos tamaños (15 y 12 pt).
  - Propuesta: Sustituir el párrafo por vistas propias. Arriba, el mejor caballito de la partida en 64-72 pt ("37 m") con la etiqueta "de caballito". Debajo, el estado de récord. Después, monedas y botón. Recorrido y puntos en una sola línea secundaria. El invertido solo si es de 1 m o más (ahora sale "0.0 m de invertido").
- **[Crítico, M] No se sabe si has batido tu récord**
  - Evidencia: Visto: "0 puntos (récord 0)" en ux_08 y ux_13. Deducido del código: saveRun guarda el máximo y llama a loadRecords antes de pintar (RideView+Persistence.swift:36-40 y :63), así que al batirlo sale "N puntos (récord N)". Los récords de caballito y distancia se cargan (:19) pero no se muestran. El récord nuevo solo se menciona con una frase gris al llegar a meta (RideView+Simulation.swift:85), nunca tras caída. Además, la clave del récord cambia al tocar suspensión, clima, ABS o dificultad (:7).
  - Propuesta: Guardar el récord anterior antes de saveRun y mostrar una sola cosa: "NUEVO RÉCORD +8 m" en color de acento, o "Te faltaron 12 m para tu récord" con una barra de progreso. La primera vez, "Primera marca: 6 m", nunca "récord 0". Simplificar la clave a vehículo, ruta y modo.
- **[Crítico, M] Cola de avisos sin límite, en gris pequeño**
  - Evidencia: Visto en ux_13: cadena perdida, frase de comentario, logro y misión en 12 pt gris. En ux_08 aparece además "Diario: nueva página". El código puede sumar tramos contra el fantasma, tutorial, logros, misiones, premio, reto de taller, marcador, diario, posición y progreso del reto (RideView+Overlay.swift:41-49, RideView+Persistence.swift:51-55, RideView+Content.swift:45-56), sin tope. Calculado, no visto: con muchas notas, gráfica y botones puede no caber en la ventana mínima de 760x520.
  - Propuesta: Como máximo una fila de premio: icono y texto corto ("Misión cumplida +30"), agrupando el resto en "+2 más" que lleve al Centro del piloto. Eliminar de esta pantalla la frase de comentario, el diario y el marcador. Tramos contra el fantasma solo en contrarreloj y circuito, con un único delta total.
- **[Importante, S] Lo primero que se siente es castigo: 0 puntos y 'Perdiste 3309'**
  - Evidencia: Visto en ux_13: tras 741 m, "0 puntos" seguido de "Perdiste 3309 puntos de una cadena al caerte". En ux_08, "0 puntos" y "Perdiste 87". La causa es RideScore.swift (crash descarta la cadena pendiente).
  - Propuesta: No mostrar nunca "0 puntos"; ocultar los puntos si son 0. Convertir la pérdida en un reto solo cuando sea relevante ("Cadena de 3.309: aterriza para cobrarla") como única línea de consejo. Si es pequeña, omitirla. Decidir aparte si puntos, metros y monedas deben ser tres monedas de éxito distintas.
- **[Importante, S] La gráfica ocupa mucho y no se entiende**
  - Evidencia: Visto en ux_13 (composición aproximada): la línea de velocidad casi no se ve sobre el panel claro y solo destacan bandas naranjas ("aire") sin ejes, con leyenda de 9,5 pt. RideRunChart.swift fija la línea y el área en blanco (NSColor.white), sea cual sea la apariencia; la altura de 84 pt está en RideView+Overlay.swift:28.
  - Propuesta: Quitarla de resultados (chartView en RideView+Overlay.swift:59). Si se quiere conservar, moverla a un "Detalles" plegado, con colores semánticos y sin velocidad: solo una barra de recorrido con los tramos de caballito.
- **[Importante, S] 'Otra vez' no destaca y el título confunde**
  - Evidencia: Visto en ux_08 y ux_13: "Volver a salir" y "Volver al taller" tienen el mismo tamaño, color y peso (el gris puede deberse a ventana sin foco). En código, retryButton no tiene bezelColor ni extraLarge, a diferencia de continueButton (RideView+Overlay.swift:25-26). El título "Otra vuelta" tras caer (:34) suena a botón o a vuelta de circuito. No se enseña ninguna tecla.
  - Propuesta: Botón principal "Otra vez" con color de acento, extraLarge y la pista "Intro" o "R". "Taller" como enlace pequeño sin fondo, con "Esc". Quitar el título o sustituirlo por el estado: "Caída", "Meta" o "Récord".
- **[Importante, S] Espera obligada de 2,6 s antes de poder repetir con Intro**
  - Evidencia: Del código: el resultado aparece cuando crashTime supera 2,6 (RideView+Simulation.swift:112). Durante .crashing, Intro no hace nada (GameView.swift:225 solo atiende garage, result y paused). R sí reinicia (GameView.swift:227), pero ninguna pantalla vista lo indica; ux_07 muestra en ese momento dos filas de controles.
  - Propuesta: Permitir Intro, espacio o botón del mando para saltar la caída pasados unos 0,6 s y reiniciar directamente. Durante la caída, ocultar las filas de controles y mostrar solo "R · otra vez".
- **[Importante, M] No hay motivo visible para la siguiente partida**
  - Evidencia: Visto: "+84 monedas" al final de la tercera línea, sin saldo ni para qué sirven; las misiones solo aparecen cuando ya están cumplidas (ux_13). Los costes de desbloqueo y el saldo existen (RideProgress.swift:16 y :60-66) y el taller ya calcula "Te faltan N monedas" (NativeGarage.swift:528).
  - Propuesta: Una sola barra bajo el récord: "+84 · faltan 116 para Trial" (el siguiente desbloqueo más barato). Si ya alcanza, botón secundario "Desbloquear". Sin desbloqueos pendientes, mostrar en su lugar la misión diaria más cercana ("32/40 m de caballito").

### Recortes

- *eliminar* Gráfica de la ruta en resultados: No se lee y no ayuda a decidir si repetir.
- *eliminar* Frase del comentarista en resultados: Texto que no informa ("El caballito ganó esta vez").
- *esconder* Aviso 'Diario: nueva página': Indicarlo con un punto en el Centro del piloto, no al morir.
- *fusionar* Puesto en el marcador local: Es otra forma de récord; fundirlo en la línea única de récord.
- *fusionar* Logros, misiones, premio de posición y reto de taller: Una sola fila de recompensa con el total de monedas.
- *esconder* Tramos vs fantasma e invertido a 0 m: Solo en los modos cronometrados o cuando el valor sea relevante.
- *esconder* 'Perdiste N puntos de una cadena': Solo si la cadena era grande, y redactado como reto.

## Accesibilidad y ajustes

Los ajustes están repartidos en cinco sitios (inspector, hoja «Hazla tuya», «Accesibilidad y controles», menús y barra), con duplicados y cuatro ayudas de equilibrio que se solapan. Se puede dejar en dos sitios: el taller (qué monto y dónde) y un único «Ajustes» en ⌘, (cómo se juega y se ve).

**Jerarquía propuesta:** 1º Jugar: dificultad (única ayuda), visible en el taller junto a vehículo, ruta y «Rodar». 2º Aspecto: un solo «Personalizar» en el taller (color de moto y chaqueta primero; casco, estilos, piel y acompañante debajo). 3º «Ajustes» (⌘,): pestaña Juego (sonido, idioma), luego Accesibilidad (movimiento, contraste, tamaño de texto, daltonismo, velocidad) y Controles (5 teclas básicas; trucos plegados). Desaparecen: hoja «Hazla tuya», «Avanzado», sección «Afinado», Modo sencillo, Equilibrio asistido, menú de conos, deslizadores de suspensión, ABS y el muro de texto de Ayuda. Nota: la captura feature-shots_accessibility-sheet sale en blanco y la he ignorado; los efectos en ejecución están deducidos del código, sin abrir la app.

### Hallazgos

- **[Crítico, M] Cuatro ayudas de equilibrio solapadas, además de la dificultad**
  - Evidencia: Visto en código: «Relajado», «Modo sencillo», «Equilibrio asistido» y «Ayuda automática tras caídas» desembocan en la misma lógica (RideView+Access.swift:9-12 y 30-32). Las opciones están en AccessibilitySheet.swift:110-112, bajo «Avanzado»; la dificultad está en el taller. Relajado ya equivale a gas y equilibrio automáticos, igual que Modo sencillo. A esto se suman cámara lenta y velocidad del juego (líneas 108 y 113).
  - Propuesta: Dejar un solo control, la dificultad Relajado / Normal / Experto. Eliminar «Modo sencillo» y «Equilibrio asistido», y migrar a Relajado a quien los tenga activos. La ayuda tras caídas pasa a ser automática y sin casilla (ya no actúa en Experto). La cámara lenta queda siempre activa salvo con Reducir movimiento. La velocidad del juego se mantiene como único ajuste de accesibilidad de ritmo.
- **[Crítico, M] «Hazla tuya» duplica el inspector y ⌘, no lleva a ningún ajuste visible en el taller**
  - Evidencia: ux_16 repite Moto, Chaqueta, Casco, Piel, Usar casco y Acompañante, que ya están en responsive_inspector-sport (main.swift:596-601 y NativeGarage.swift:292 y 339). La hoja no tiene los estilos ni la decoración. En el taller, «Personalizar…» (⌘,) solo despliega el panel inspector (main.swift:587), y Personalizar sigue plegado bajo «Más ajustes» (NativeGarage.swift:185 y 455), así que puede no verse cambio alguno (deducido del código). El subtítulo «se guardan para la próxima salida» no coincide con optionChanged, que aplica al momento (main.swift:614-618).
  - Propuesta: Eliminar la hoja «Hazla tuya». El aspecto se edita solo en el taller, con un botón «Personalizar» junto al vehículo que abra esa sección ya desplegada. ⌘, abre el único «Ajustes», como en cualquier app de Mac.
- **[Crítico, M] La ayuda es un muro de texto, incompleto y estático**
  - Evidencia: ux_15: unas 25 líneas seguidas. No menciona H (sin manos), G (360°) ni V (superman), que sí aparecen en responsive_accessibility-1; T se llama «truco» en la ayuda y «Voltereta» en Teclas. El texto es fijo (main.swift:564), así que no refleja las teclas reasignadas.
  - Propuesta: Sustituirla por una tarjeta visual con 4 teclas grandes (gas, levantar, bajar, freno), una frase («Gas + levantar; corrige antes de volcar») y un botón «Aprender jugando» que abra el tutorial. Trucos, mando y Touch Bar van a Ajustes > Controles, generados desde keyMap.
- **[Importante, S] Conos: tres sitios, dos nombres y se pueden quitar a mitad de una salida**
  - Evidencia: «Conos en la carretera» (ux_16), «Obstáculos y charcos» (responsive_inspector-sport) y «Activar / desactivar conos» sin marca de estado (main.swift:576 y 556). Deducido del código: el récord se fija al salir (GameView.swift:206, runRecordKey), pero obstaclesOn se lee en vivo (GameView.swift:82, RideView+Simulation.swift:53). Desactivarlos en pausa dejaría puntuar sin obstáculos en la tabla «con conos».
  - Propuesta: Un solo interruptor «Obstáculos» en Ruta, junto a Noche. Quitarlo del menú y de la hoja, y no permitir cambiarlo con una salida en curso.
- **[Importante, M] «Afinado» mezcla mecánica, vestuario y entorno en una lista de casillas**
  - Evidencia: responsive_inspector-sport: cambio, dos deslizadores de suspensión, botón Restaurar, texto explicativo, casco, acompañante, ABS, obstáculos y clima (NativeGarage.swift:339). responsive_inspector-bmx muestra que sin suspensión la sección queda en casco y entorno. Cada combinación de cambio, suspensión, ABS y clima crea una tabla de récords distinta (RideView+Persistence.swift:6).
  - Propuesta: Eliminar los deslizadores de suspensión y Restaurar (valor fijo por vehículo) y el ABS. Cambio automático/manual pasa a Ajustes > Controles. Casco y acompañante van a Personalizar; obstáculos, clima y noche a Ruta. La sección «Afinado» desaparece.
- **[Importante, M] «Accesibilidad y controles» es el cajón de todos los ajustes, pero sin sonido y con mucho que leer**
  - Evidencia: responsive_accessibility-0 abre con un párrafo de 3 líneas y esconde bajo «Avanzado» 3 desplegables o casillas de vista, 7 de ritmo y 2 de sensaciones (AccessibilitySheet.swift:99-118). Incluye idioma, háptica, mando y comentarista, que no son accesibilidad. El sonido solo está en la barra y en el menú Visualización (main.swift:577). «Se aplica al volver a abrir» del idioma solo se ve como tooltip (AccessibilitySheet.swift:86).
  - Propuesta: Renombrar a «Ajustes» (⌘,) con tres pestañas: Juego (sonido, idioma, háptica, comentarista), Accesibilidad (movimiento, contraste, tamaño, colores, velocidad, tono de equilibrio) y Controles. Quitar el párrafo y «Avanzado». Unir «No depender solo del color» con la paleta daltónica. Mostrar «Reinicia para aplicar» al cambiar de idioma.
- **[Importante, S] Las ayudas que alteran el juego no separan los récords**
  - Evidencia: Visto en código: la clave de récord (RideView+Persistence.swift:6) distingue dificultad, ABS o clima, pero no simpleMode, autoBalance, assistActive ni gameSpeed. Con Experto y Modo sencillo se puntuaría en la tabla de Experto (deducido; no encontré otro filtro).
  - Propuesta: Al unificar las ayudas en la dificultad el problema casi desaparece. Para lo que quede (velocidad reducida, ayuda automática), marcar la salida como «con ayuda» en resultados y no mezclarla en Experto.
- **[Menor, S] Teclas: 12 acciones al mismo nivel y faltan las esenciales**
  - Evidencia: responsive_accessibility-1: Superman, Giro 360° o freno delantero pesan lo mismo que Acelerar. No aparecen pausa, reiniciar, marchas (Q/F) ni camino alto (C), porque son reservadas (RideInput.swift:10).
  - Propuesta: Mostrar arriba «Lo básico» (Acelerar, Levantar, Peso delante, Frenos, Saltar) y plegar «Trucos y frenos separados». Añadir una línea de solo lectura con P, R y C. Valorar fundir freno delantero y trasero en Frenos.

### Recortes

- *eliminar* Hoja «Hazla tuya» (Personalizar en ventana aparte): Duplica el inspector; en el taller ya ni siquiera se abre.
- *fusionar* Modo sencillo y Equilibrio asistido: Hacen lo mismo que la dificultad Relajado.
- *eliminar* Casillas de ayuda automática tras caídas y de cámara lenta: Deben funcionar solas; Reducir movimiento ya apaga la cámara lenta.
- *eliminar* Menú «Activar / desactivar conos»: Tercera copia, sin estado visible y activa a mitad de salida.
- *eliminar* Deslizadores de suspensión, Restaurar y ABS: Afinado técnico que no sirve al caballito y fragmenta los récords.
- *fusionar* «No depender solo del color» y paleta daltónica: Un solo ajuste «Apto para daltonismo»; el del sistema se sigue respetando.
- *esconder* Cambio manual, mando y háptica: Van a Ajustes > Controles; los valores por defecto sirven a casi todos.
- *esconder* Teclas de trucos y frenos separados: Plegadas; lo primero son las 5 teclas básicas.
- *esconder* Color de piel y acompañante: Cosméticos secundarios, dentro de Personalizar.

## Centro del piloto

El Centro del piloto no debe existir como ventana: junta cuatro sistemas sin relación con el equilibrio del caballito, escondidos en un menú y duplicados con Misiones y Estadísticas y logros. Solo merecen sobrevivir las estrellas en la carretera y los retos de taller, integrados donde ya se juega.

**Jerarquía propuesta:** En mi zona: 1.º el objetivo activo (una sola misión o reto, con icono y barra), visible en el taller junto a Rodar y fuera de 'Más ajustes'. 2.º el récord a batir en esa ruta, celebrado en grande en el resultado. 3.º las estrellas ☆☆☆ de la ruta y la recompensa en monedas. Desaparecen: la ventana Centro del piloto, el Diario, el top 10, las notas de los secretos y las líneas de 'Diario' y 'Marcador' en los resultados.

### Hallazgos

- **[Crítico, M] Cinco sistemas de meta-progreso repartidos en tres sitios**
  - Evidencia: Visto en código: PilotCenter.swift:18 tiene 4 pestañas (Diario, Retos de taller, Marcadores, Secretos). Las misiones diarias y la semanal están en el inspector, en Más ajustes > Progreso (captura responsive_inspector-sport.png). Logros y estadísticas van en otro diálogo (NativeGarage.swift:353 y 717), junto a otro bloque de récords (distancia, caballito, invertido, puntos). Las 4 capturas feature-shots_pilot-* salen en blanco, así que el aspecto de la ventana no lo he podido ver.
  - Propuesta: Eliminar el Centro del piloto. Dejar un solo concepto visible, 'Objetivos': las 3 misiones del día con barra, la semanal y los retos de taller como filas debajo. Récords: un número por ruta en el taller. Logros: solo aviso al conseguirlos y una lista secundaria en el menú.
- **[Importante, S] El contenido del Centro es invisible y el juego lo anuncia sin dar acceso**
  - Evidencia: showPilotCenter solo se invoca desde el menú Visualización (main.swift:577, ⌥⌘J), el menú del Dock (main.swift:633), enlaces (main.swift:648) y Siri (RideIntents.swift:68). No hay botón en el taller ni en resultados. Aun así, ux_08-resultado-caida.png muestra 'Diario: nueva página «Primera salida»' tras una caída a los 10 m.
  - Propuesta: Quitar ya del panel de resultados las líneas 'Diario: ...' y 'Marcador de ...: puesto Nº' (RideView+Content.swift:50 y 56). En resultados, como mucho una línea de recompensa: el objetivo cumplido o 'Nuevo récord'.
- **[Importante, S] El Diario es texto para leer sin ningún valor de juego**
  - Evidencia: RideContent.swift:43-54 tiene 10 entradas en prosa que se desbloquean solas y no dan nada. Varias repiten condiciones de logros (primera meta, voltereta, 10.000 m: RideStats.swift:46-51). PilotCenter.swift:42-50 las vuelca como un muro de texto, con candados y notas de secretos debajo.
  - Propuesta: Eliminar el Diario entero (RideJournal, journal.seen y sus notas de resultado). Choca de frente con el objetivo de que casi no haya que leer.
- **[Importante, S] Los marcadores comparan partidas que no son comparables**
  - Evidencia: Por código, sin verlo en pantalla: la clave es solo board.<ruta> (RideContent.swift:80) y settleContent envía cualquier partida con puntos (RideView+Content.swift:48-50). No filtra modo (libre, infinito, circuito de 3.600 m), longitud ni dificultad (Relajado, Normal, Experto). La tabla muestra puesto, puntos, metros, vehículo y fecha (PilotCenter.swift:99), pero no el modo. Es local y de un solo jugador.
  - Propuesta: Eliminar la pestaña y el top 10. Conservar el récord por ruta que ya existe y celebrarlo con '¡Récord!' en grande en el resultado. No invertir en un top 10 separado por modo.
- **[Importante, S] 5 de los 6 retos de taller están bloqueados al empezar, con botón activo**
  - Evidencia: RideProgress.swift:19-21: gratis solo Street 125, Enduro, BMX y las rutas 0 y 1. Con RidePuzzle.all (RideContent.swift:65-70) solo p6 es jugable. PilotCenter.swift:65 pinta 'Empezar' igual en todos y el bloqueo aparece después, como alerta (RideView+Content.swift:64-69). Cada fila lleva además historia, moto, ruta y tipo de reto en 11 pt (PilotCenter.swift:63-64).
  - Propuesta: Fila de una sola línea: icono de moto, objetivo corto ('15 m de caballito · Trial') y recompensa, con candado y precio visibles. Mostrar primero los jugables y como mucho el siguiente bloqueado. Quitar el campo story.
- **[Importante, S] Empezar un reto de taller pisa la configuración del jugador**
  - Evidencia: Por código: RideView+Content.swift:71-74 guarda en preferencias el vehículo, la ruta, el modo y la dureza y amortiguación de la suspensión del reto, sin restaurarlos. Para cobrar, la suspensión debe quedar a menos de 0,06 del valor fijado (línea 44). En el juego no he encontrado ninguna señal de que sea un reto de taller.
  - Propuesta: Tratar el reto como sesión temporal: aplicar la configuración sin persistirla y restaurarla al volver al taller. Mostrar una sola etiqueta con el objetivo y su barra, y al cumplirlo 'Reto superado +40' al instante.
- **[Importante, S] Los secretos obligan a leer frases en pleno salto**
  - Evidencia: RideView+Content.swift:21-22 lanza en marcha 'Secreto n/15 (+15): ' seguido de una frase completa (RideContent.swift:8-24), justo en el aire. El aviso dura 4 s (RideView+Rules.swift:72). La pestaña Secretos solo cuenta estrellas por ruta (PilotCenter.swift:104-113).
  - Propuesta: Conservar las estrellas, que son un incentivo visual para saltar y no requieren leer. El aviso pasa a '★ +15'. Eliminar las 15 notas y la pestaña, y mostrar ☆☆☆ junto al selector de ruta en el taller.

### Recortes

- *eliminar* Ventana Centro del piloto (incluidas la orden de menú, la entrada del Dock, el atajo de Siri y los enlaces center y journal): Contenedor oculto de cosas sin relación entre sí. Antes hay que ajustar la prueba de humo, que exige 4 pestañas (main.swift:1031).
- *eliminar* Diario del piloto: Solo lectura, sin efecto en el juego y duplica logros.
- *eliminar* Marcadores top 10 por ruta: Mezcla modos y dificultades, y el récord por ruta ya cubre la necesidad.
- *eliminar* Notas de texto de los secretos y pestaña Secretos: Obligan a leer en marcha; bastan la estrella y un contador ☆☆☆.
- *fusionar* Retos de taller: Pasan al selector de Reto o a 'Objetivos' del taller, donde ya se elige qué jugar.
- *esconder* Logros: Aviso al conseguirlos; la lista, en una vista secundaria junto a las estadísticas.
- *fusionar* Misión semanal: Una fila más bajo las diarias, sin apartado propio.

## Textos

El texto está escrito como manual y como registro de telemetría: el jugador tiene que leer unas 20 palabras de teclas mientras conduce, 6-10 líneas al caer y una ayuda de más de 150 palabras. Con recortar a la mitad y dejar una sola cifra protagonista por pantalla, la app se entiende sin leer.

**Jerarquía propuesta:** En partida: 1º la cifra del caballito con su récord y la barra de equilibrio; 2º un único aviso de 4 palabras como máximo; 3º velocidad y distancia, pequeñas. Desaparecen rpm, marcha, rótulo de tramo, «cadena» y la barra de 12 teclas. En el resultado: 1º cómo acabó y la cifra de caballito o récord; 2º el botón «Otra vez»; 3º monedas y premios en una línea. Desaparecen la frase, los puntos perdidos, los parciales y la gráfica por defecto. En el taller: 1º «Jugar»; 2º vehículo y modo; 3º monedas, una sola vez. Desaparecen los subtítulos explicativos y las unidades técnicas.

### Hallazgos

- **[Crítico, S] Barra de teclas en partida: 12-13 atajos siempre visibles**
  - Evidencia: Visto en ux_05, ux_09, ux_11 y ux_12: dos filas, 12 teclas y unas 20 palabras, desde el segundo 0 e incluso en el paso 1 del tutorial (que solo pide ↑). Se construye en RideView+HUD.swift:245-258. Incluye trucos como «T + ←/→ voltereta» y «superman». Hay opción para ocultarla (AccessibilitySheet.swift:102), pero está escondida en Accesibilidad > Avanzado.
  - Propuesta: Dejar solo 3: «↑ gas · ← levanta · → baja», más «↓ freno» tras la primera salida. En el tutorial, mostrar solo la tecla del paso. Los trucos pasan a la pausa como «Trucos». Ocultar la barra a partir de la tercera salida por defecto.
- **[Crítico, M] Resultado: entre 6 y 10 líneas de texto y el dato importante no destaca**
  - Evidencia: ux_08 y ux_13; RideView+Overlay.swift:34-49. «10 m de recorrido», «6 m de caballito · 0.0 m de invertido», «0 puntos (récord 0) · +0 monedas», «Perdiste 87 puntos de una cadena al caerte», frase del comentarista, «Diario: nueva página…», logro, misión y gráfica. En ux_13 salen 741 m, «0 puntos» y «Perdiste 3309 puntos», que se contradicen a ojos del jugador. El título «Otra vuelta» no dice que te has caído.
  - Propuesta: Título «Te has caído» / «¡Meta!». Una cifra grande: «37 m» con el subtítulo «caballito · récord 52 m». Una línea: «741 m · +84 monedas». Una sola pastilla de premio: «2 premios +60». Botón principal «Otra vez» (Intro) y secundario «Taller». Eliminar la frase del comentarista, «Perdiste…», los parciales T1-T4, el aviso del diario y «0.0 m de invertido» cuando es cero.
- **[Importante, M] Ayuda: un muro de texto**
  - Evidencia: ux_15; main.swift:564. Más de 150 palabras, con teclado, mando y Touch Bar seguidos. Además está incompleta: no aparecen H (sin manos), G (giro), V (superman) ni C (camino), que sí salen en la barra de partida. Usa «T: truco» donde el HUD dice «voltereta», y «frenos combinados» donde el HUD dice «frenos».
  - Propuesta: Hoja visual con 4 teclas grandes: «↑ Gas», «← Levanta», «→ Baja», «↓ Freno», y la frase «Levanta y corrige antes de volcar.» Botón «Probar en el tutorial». El resto, en una pestaña «Trucos» generada desde el mismo mapa de teclas que el HUD. Mando y Touch Bar, solo si están presentes.
- **[Importante, S] Avisos en marcha y tutorial con frases demasiado largas para leer conduciendo**
  - Evidencia: RideView+HUD.swift:186 «BIFURCACIÓN en N m · C cambia de camino · elegido: NORMAL (obstáculos)»; :199 «Anticipa los cambios de pendiente y dosifica el gas» y «Terreno más irregular · controla los aterrizajes»; RideView+Rules.swift:20 «Ayuda de equilibrio activada: se desactiva al completar una buena vuelta». RideTutorial.swift:37-41, vistas en ux_12 (17 palabras en el paso 2).
  - Propuesta: «C: camino alto · 80 m», «Cuesta», «Terreno roto», «Ayuda activada». Tutorial: «Mantén ↑» / «↑ + ← · 4 m» / «Suelta ← y pulsa →» / «Frena con ↓» / «Salta: Espacio» / «Espacio + T + ←», con la tecla dibujada como keycap y sin «(o W)».
- **[Importante, M] Jerga y cifras sin contexto en HUD y taller**
  - Evidencia: ux_05: «x1.0 · cadena 31», «A2 · 4943 rpm», «TRAMO 1/4 · Iniciación», y el récord de caballito no aparece junto a «2 m». ux_01: «ACELERACIÓN 4.3 m/s²», «MASA SUSPENDIDA 170 kg», «SUSPENSIÓN 160 / 130 mm» (RideView+Drawing.swift:123-126). RideView+HUD.swift:116 «◆ Maestría»; :160-161 «Neumáticos %» y «Amortiguadores %».
  - Propuesta: HUD: «Caballito 2 m · récord 37», puntos solos («x2» únicamente si es mayor que 1), velocidad sin marcha ni rpm en automático, y barra de progreso sin rótulo de tramo. «Maestría» pasa a «¡Perfecto!». Desgaste solo como aviso «Neumáticos gastados». Taller: tres barras «Velocidad», «Potencia», «Peso» sin unidades, y las cifras solo al pasar el cursor.
- **[Importante, S] Panel del taller lleno de explicaciones y compra mal redactada**
  - Evidencia: ux_01 y ux_02. «Recorre la ruta y compite con tu mejor fantasma.», «El equilibrio estándar del juego.», «Selecciona un vehículo para preparar tu próxima salida.» (NativeGarage.swift:47), «Te faltan 170 monedas. Se ganan al rodar: 1 cada 80 m y 1 por cada 200 puntos.» (:528), «Desbloquear Hyper R 1000 y Nieve · 320» sin unidad. Las descripciones de circuito e infinito tienen unas 35 palabras (RideChallenges.swift:28 y :30). Las monedas salen dos veces (ux_01).
  - Propuesta: Quitar el pie de la lista, la pista de dificultad y el subtítulo «150 monedas · misiones 0/4». Modos: «Vence a tu fantasma», «3 vueltas, 3 rivales», «Sin meta». Compra: «Faltan 170 monedas» y botón «Comprar · 320 monedas». Título «Ajustes de salida» pasa a «Salida»; «Mostrar mi mejor recorrido» a «Fantasma».
- **[Importante, M] Vocabulario inconsistente: demasiados nombres para lo mismo**
  - Evidencia: La partida se llama «salida» («Volver a salir»), «ruta» («Reiniciar ruta»), «vuelta» («Otra vuelta», «buena vuelta» y también vueltas de circuito) y «partida» (RideMissions.swift:39). «Reto» designa el modo (NativeGarage.swift:268) y los «Retos de taller» (PilotCenter.swift:18). Conviven misiones, logros, secretos, diario, marcadores y récords. Para el menú es «inspector» y el panel se titula «Ajustes de salida» (main.swift:524). «Centro del piloto» y «Taller» son dos sitios distintos.
  - Propuesta: Glosario fijo: «Partida» (jugar), «Modo» (antes Reto), «Vuelta» solo en circuito, «Objetivos» (misiones, logros y retos de taller juntos), «Récords» (marcadores). Botones: «Jugar», «Otra vez», «Taller». «Inspector» pasa a «ajustes».
- **[Menor, S] Errores de formato y gramática en español**
  - Evidencia: «Aterriza 1 volteretas» (responsive_inspector-sport; RideMissions.swift:33-35 no distingue singular salvo en rutas). «16000 m» y «437/16000» sin separador de millares (misma captura), «de 3600 m» en circuito (ux_09; RideView+HUD.swift:37) frente a «de 1.200 m». Decimales con punto: «0.4 m», «x1.0», «4.3 m/s²» (ux_13, ux_05, ux_01).
  - Propuesta: Un único formateador con locale (NumberFormatter) para metros, puntos y decimales, y plurales en todas las misiones: «1 voltereta». Sin decimales en el invertido por encima de 1 m.

### Recortes

- *eliminar* Frases del comentarista (RideCommentary.swift): Añaden lectura en el resultado sin informar de nada accionable.
- *eliminar* «Perdiste N puntos de una cadena al caerte» y parciales «T1 +x s» en el resultado: Es jerga y telemetría; la primera además desmoraliza.
- *esconder* Barra de 12 atajos en partida: Tres teclas bastan para el caballito; el resto va a pausa > Trucos.
- *esconder* rpm, marcha en automático y desgaste en porcentaje: No ayudan a decidir nada mientras se busca el equilibrio.
- *fusionar* Misiones, logros, retos de taller, diario y secretos: Una sola lista «Objetivos» evita cinco conceptos con nombres propios.
- *eliminar* Diario del piloto (páginas de texto): Es contenido de lectura larga en un juego de reflejos. Visto en código (PilotCenter.swift:41-50); la captura salió en blanco.
- *esconder* Estadísticas físicas con unidades en el taller: Bastan barras comparativas; las cifras, al pasar el cursor.

## Auditoría de modos

El caballito queda enterrado bajo 9 retos, unas 13 teclas en pantalla y varios sistemas de progreso paralelos. Se puede quitar cerca de la mitad de las opciones sin tocar el núcleo de equilibrio.

**Jerarquía propuesta:** Taller: 1º la moto y un botón Rodar destacado con el récord de caballito; 2º tres modos (Rodar, Sin fin, Carrera) y la ruta; 3º objetivos del día en una línea. Todo lo demás va a un icono de Ajustes. En partida: 1º medidor de equilibrio; 2º metros de caballito y de recorrido; 3º puntos, con la velocidad en pequeño. Desaparecen: Longitud, Noche, Afinado completo, bifurcaciones, rpm y marcha, placa de desgaste, etiquetas de tramo y clima, las dos filas de 13 teclas, diario, secretos, misión semanal y marcadores.

### Hallazgos

- **[Crítico, S] En cada salida de principiante aparecen 13 teclas, incluidos trucos avanzados**
  - Evidencia: Visto en ux_05-caballito y ux_11-tutorial-inicio: dos filas de teclas (Z, X, E, H, G, V, T+flechas...) sobre la moto, incluso en el paso 1/6 del tutorial, que solo pide ↑. RideView+HUD.swift:236-275 las pinta siempre juntas, durante 7 s en las 3 primeras partidas (modo por defecto, :168).
  - Propuesta: Mostrar solo ↑ acelerar, ← levantar y → corregir. En el tutorial, solo la tecla del paso, en grande. Enseñar salto y voltereta cuando toquen. Sacar 360°, superman, sin manos y freno delantero/trasero del HUD y dejarlos en Ayuda como trucos secretos.
- **[Crítico, M] Nueve retos en un desplegable, con el tutorial el último**
  - Evidencia: RideChallenges.swift:6 define free, endless, race, circuit, timeTrial, wheelie, stoppie, jump y tutorial. En ux_01-primer-arranque el primer arranque propone 'Rodar libre' y nada lleva al tutorial. Además hay 6 retos de taller en otra ventana (RideContent.swift, RidePuzzle.all).
  - Propuesta: Dejar 3 modos visibles: Rodar (ruta con meta), Sin fin y Carrera (con el circuito como opción). Caballito 15 m, Invertido 3 m, Salto y Contrarreloj pasan, junto con los retos de taller, a una sola lista 'Retos'. El tutorial arranca solo la primera vez y después queda en Ayuda.
- **[Crítico, L] Demasiados sistemas de objetivos compiten con el caballito**
  - Evidencia: Retos, retos de taller (6), misiones diarias (3) y semanal, logros (14), secretos (15 estrellas), diario (10 páginas), marcadores por ruta, récords, fantasma y monedas (RideMissions.swift, RideContent.swift, PilotCenter.swift:21). En responsive_inspector-sport, 'Progreso' es un muro de texto. En ux_13-resultado-meta se apilan cadena perdida, comentario, logro y misión.
  - Propuesta: Un solo sistema: 3 objetivos visibles que dan monedas, más el récord de caballito como cifra principal. Eliminar diario, secretos, misión semanal y marcadores. Fundir retos de taller con misiones. Los logros, si se quedan, solo en el menú.
- **[Crítico, M] El 'Afinado' añade opciones de simulador y fragmenta los récords**
  - Evidencia: responsive_inspector-sport: cambio manual, dos deslizadores de suspensión, ABS, acompañante, casco, obstáculos y clima. RideView+Persistence.swift:6 mete cambio, dureza, amortiguación, ABS, conos y clima en la clave de récord y fantasma: según el código, mover un deslizador un 1 % deja el récord a 0 y sin fantasma (no probado en la app).
  - Propuesta: Eliminar cambio manual (y Q/F), suspensión, ABS y acompañante, con un ajuste fijo por vehículo. Obstáculos y clima siempre según la ruta, sin casilla. La clave de récord queda en vehículo, ruta y dificultad, migrando la configuración por defecto para no perder récords.
- **[Importante, M] Bifurcaciones: una tecla y un aviso largo para una función marginal**
  - Evidencia: snapshot_fork-ahead: 'BIFURCACIÓN en 111 m · C cambia de camino · elegido: NORMAL (obstáculos)' ocupa la parte superior. RideView+HUD.swift:183-207 añade además avisos de camino y de carril del fantasma. Solo existen en el infinito y en rutas largas (BikePhysics.swift:756).
  - Propuesta: Eliminarlas. Las rampas del camino alto pasan al trazado normal. Si se conservan, solo en Sin fin, sin tecla C (se toma el alto saltando desde una rampa) y con un icono en lugar de texto.
- **[Importante, S] El HUD enseña datos que no ayudan a mantener el equilibrio**
  - Evidencia: ux_05, snapshot_fork-ahead y snapshot_weather-fog: 'A2 · 4943 rpm', 'TRAMO 1/4 · Iniciación', 'NIEBLA DENSA' (la niebla ya se ve), 'Infinito · 540 m' repetido junto a '539 m', y cadena con multiplicador x1.0. RideView+HUD.swift:157-162 añade una placa de porcentajes de neumáticos y amortiguadores (desgaste que se reinicia en cada salida, BikePhysics.swift:194).
  - Propuesta: En partida: medidor de equilibrio (protagonista y más grande), metros con barra, y puntos. Velocidad pequeña. Quitar rpm y marcha, tramo, etiqueta de clima, línea repetida, x1.0 y la placa de desgaste; el desgaste se puede eliminar como mecánica (supongo que casi no se nota en 1.200 m).
- **[Importante, M] Tres longitudes, noche y clima multiplican combinaciones sin cambiar el juego**
  - Evidencia: ux_01 muestra 'Longitud' y 'Noche' en el primer arranque. GameView.swift:90: la longitud solo vale en Rodar libre y Carrera, y en los demás queda desactivada. 3.000 y 6.000 m usan otro generador de terreno (GameView.swift:95). ux_09-circuito-noche-cargado junta noche, lluvia, 3 rivales y HUD.
  - Propuesta: Eliminar el selector de longitud: rutas de 1.200 m y 'Sin fin' para lo largo. Quitar el interruptor Noche y asignar la hora a cada ruta (p. ej. Ciudad nocturna y lluviosa). Clima fijo por ruta. Queda un único selector de Ruta, con miniaturas.
- **[Menor, S] La personalización y los conos están duplicados y con nombres distintos**
  - Evidencia: ux_16-personalizar (⌘,) repite colores, casco, acompañante y 'Conos en la carretera', que en el inspector se llama 'Obstáculos y charcos' (NativeGarage.swift:339). El menú Partida añade 'Activar / desactivar conos' (main.swift:576).
  - Propuesta: Un solo sitio para apariencia (la hoja 'Hazla tuya', con los estilos comprables dentro) y ninguno para conos. Quitar la sección Personalizar del inspector y la opción del menú.

### Recortes

- *fusionar* Rodar libre: Conservar como modo por defecto 'Rodar', con fantasma automático y sin casilla.
- *fusionar* Modo infinito: Conservar visible como 'Sin fin'. Es donde va lo de larga distancia.
- *fusionar* Carrera contra rival y circuito de 3 vueltas: Un solo modo 'Carrera' con un selector de rival. Quitar 'El rival usa mi mismo vehículo' (siempre el mismo).
- *fusionar* Retos Caballito 15 m, Invertido 3 m, Salto, Contrarreloj: Son objetivos, no modos. Van a una lista única 'Retos' con los de taller.
- *esconder* Tutorial guiado: Conservar: arranca solo la primera vez y se repite desde Ayuda. La voltereta pasa a ser opcional.
- *fusionar* Retos de taller: Se funden en 'Retos' y desaparece el requisito de ajuste de suspensión.
- *esconder* Misiones diarias: Conservar 3, visibles en resultados y taller en una línea.
- *eliminar* Misión semanal, diario del piloto, secretos, marcadores: Lectura y contabilidad ajenas al caballito.
- *esconder* Logros y estadísticas: Solo desde el menú.
- *esconder* Rutas (5): Conservar las 5 en un único selector visual. Las bloqueadas, atenuadas.
- *eliminar* Longitudes 3.000 y 6.000 m: 'Sin fin' ya cubre lo largo.
- *esconder* Dificultad Relajado / Normal / Experto: Conservar los tres, con Normal por defecto y cambio en Ajustes.
- *eliminar* Interruptor Noche: Solo estético. La hora se asigna por ruta.
- *eliminar* Clima dinámico (casilla y etiqueta en el HUD): Se conserva el clima como carácter fijo de cada ruta, sin opción ni texto.
- *eliminar* Bifurcaciones y tecla C: Función marginal con aviso largo y tecla propia.
- *esconder* Caballito, invertido, salto, voltereta: Conservar como núcleo. Invertido y voltereta se enseñan después, no en la primera pantalla.
- *esconder* 360°, superman, sin manos: Trucos secretos en Ayuda, fuera del HUD y del inspector.
- *esconder* Obstáculos: Siempre según el modo y la ruta, sin casilla ni menú.
- *eliminar* Desgaste de neumáticos y amortiguadores: Dos porcentajes que distraen y no permiten actuar.
- *eliminar* Cambio manual, rpm y marcha: Añade dos teclas y lectura; el automático basta.
- *eliminar* Ajuste de suspensión, ABS, acompañante: Simulador dentro de un arcade, y suspensión y ABS fragmentan los récords.

## Auditoría de progreso

Hay unos 15 sistemas de progreso superpuestos para un juego que es "aguanta el caballito", y la métrica de ese núcleo ni se celebra ni se ve mientras juegas. Bastan tres: récord de caballito, monedas que abren motos y rutas, y 3 misiones.

**Jerarquía propuesta:** En meta-juego. 1º: récord de caballito (en el HUD bajo el medidor, gigante en el resultado y una sola placa en el taller). 2º: monedas y próximo desbloqueo ("te faltan 30 para la Sport"), una línea en resultado y taller. 3º: una misión del día junto a Rodar, con las otras dos al pulsar. Escondido: estadísticas. Desaparece: puntos y cadenas, marcadores, diario, estrellas con notas, logros, misión semanal, Centro del piloto, gráfica y avisos de progreso en marcha.

### Hallazgos

- **[Crítico, L] Unos 15 sistemas de progreso paralelos**
  - Evidencia: Visto en código y capturas: monedas y desbloqueos de motos y rutas (RideProgress.swift), 12 estilos (RideCosmetics.swift), puntos con cadena y multiplicador (RideScore.swift), récords, 3 misiones diarias y 1 semanal (RideMissions.swift), 14 logros y estadísticas (RideStats.swift), 15 estrellas, 10 páginas de diario, 6 retos de taller y 10 puestos por ruta (RideChallenges.swift), fantasma y tramos, premios de carrera y 9 tipos de reto. Reparten premios y avisos por las mismas acciones: completar una ruta da logro, página de diario, misión y fantasma.
  - Propuesta: Dejar tres. (1) Récord de caballito en metros, la estrella. (2) Monedas que desbloquean motos y rutas. (3) Tres misiones diarias, con una sola visible cada vez. Logros, diario, estrellas, marcadores, retos de taller y semanal se eliminan (ver recortes). Conservar las claves guardadas en UserDefaults para no destruir el progreso existente.
- **[Crítico, M] El resultado dice "0 puntos (récord 0)" después de una buena partida**
  - Evidencia: ux_13-resultado-meta: 741 m y 37 m de caballito, pero "0 puntos (récord 0)" y debajo "Perdiste 3309 puntos de una cadena al caerte". ux_08: "0 puntos" y "Perdiste 87". La caída borra la cadena abierta (RideScore.swift, crash()) y con 0 puntos no se entra en el marcador (RideChallenges.swift, submit exige score>0). En un juego donde casi siempre acabas cayéndote, el número principal castiga.
  - Propuesta: Quitar los puntos como marcador visible (HUD y resultado) y medir en metros de caballito. Si se conservan para monedas, que sean internos y que la caída no los borre. Desaparecen así cadena, multiplicador, barra de cadena y la línea de puntos perdidos.
- **[Crítico, M] Resultado: entre 6 y 9 líneas sin un dato protagonista**
  - Evidencia: ux_13: distancia, caballito e invertido (0.4 m), puntos y monedas, puntos perdidos, frase del comentarista, logro, misión, gráfica casi ilegible y dos botones. ux_08, primera caída: además "Diario: nueva página", sin botón para abrirlo. RideView+Overlay.swift:35-57 concatena todo con runNotes. El título es siempre "Otra vuelta", haya récord o no.
  - Propuesta: Tres niveles: cifra gigante "37 m" con "¡Récord!" o "te faltaron 5 m"; una línea "+84 monedas" con la barra hacia la próxima moto; botón "Otra vez" (Intro) destacado y "Taller" como enlace. Misión cumplida como una sola insignia. Fuera gráfica, puntos, invertido a cero o mínimo, tramos, comentarista y diario.
- **[Crítico, M] El récord de caballito no está presente al jugar y se fragmenta por ajustes**
  - Evidencia: ux_05: "Caballito 2 m" sin referencia al récord; no encontré récord en RideView+HUD.swift. El resultado solo da récord de puntos (Overlay.swift:37). La clave del récord (RideView+Persistence.swift:5-7) mezcla moto, ruta, conos, cambio, dureza y amortiguación al 1 %, ABS, clima, dificultad, modo, longitud y vueltas: mover un deslizador deja los récords a 0 m.
  - Propuesta: Un récord global de caballito (como mucho por moto) visible bajo el medidor ("Récord 37 m") con celebración al superarlo en marcha. Las claves finas se quedan solo para el fantasma, si sobrevive. Migrar tomando el máximo de las claves v5/v6 existentes.
- **[Importante, M] El taller repite monedas y enseña ceros, pero esconde las misiones**
  - Evidencia: ux_01: "150 monedas" en la píldora de la escena y otra vez bajo el título ("150 monedas · misiones 0/4"), y dos placas "0 m" en el primer arranque. responsive_inspector-sport: saldo por tercera vez, cuatro misiones en texto corrido ("○ Aterriza 1 volteretas · 0/1 · +30"), botón de estadísticas y cuatro récords, todo bajo Más ajustes > Progreso (NativeGarage.swift:343-360 y 558).
  - Propuesta: Una sola píldora de monedas. Junto a Rodar, una tarjeta "Hoy: haz 40 m de caballito +25" (la siguiente misión). Una placa "Mejor caballito", oculta hasta que sea mayor que 0. Borrar el grupo Progreso entero del inspector.
- **[Importante, S] Avisos de logros, misiones, secretos y fantasma compiten con el equilibrio**
  - Evidencia: Código: RideView+Rules.swift updateToasts lanza logro y misión en plena partida; RideView+Content.swift:22 muestra la frase entera de cada secreto; adelantamientos y tramos añaden más; el HUD suma "Fantasma ±s" y puntos (RideView+HUD.swift:77-101). ux_09 muestra posición, distancia a rival, puntos, tramo y clima a la vez (además de las barras de teclas).
  - Propuesta: Durante la conducción solo metros de caballito, medidor y récord, más posición en carrera. Logros y misiones solo al terminar; como mucho un destello sin texto. El fantasma se ve en la pista, sin cifra.
- **[Importante, M] El progreso está repartido en cuatro lugares y uno solo se abre por menú**
  - Evidencia: Centro del piloto con 4 pestañas (PilotCenter.swift) al que solo se llega por el menú Visualización (⌥⌘J), el menú del Dock o un enlace (main.swift:577, 633, 648); estadísticas y logros en un NSAlert de texto plano (NativeGarage.swift:717-722); misiones y récords en el inspector; récords también en la escena. Las capturas del Centro salen en blanco (artefacto), así que lo juzgo por código.
  - Propuesta: Si tras los recortes queda algo, una única hoja "Progreso" sin pestañas (récord, misiones de hoy, próximo desbloqueo) abierta desde la píldora de monedas. Eliminar el Centro del piloto y el alert.
- **[Importante, M] Cosméticos: 12 compras y dos pantallas de personalizar distintas**
  - Evidencia: ux_16 ("Hazla tuya"): colores, casco, acompañante y conos, sin estilos. responsive_inspector-sport: los mismos colores más 3 desplegables de estilos con candado, y en Afinado otra vez casco y acompañante. Los estilos compiten por las mismas monedas que las motos (RideCosmetics.swift).
  - Propuesta: Una sola hoja de personalizar con colores libres. Estilos gratis o eliminados, de modo que las monedas tengan un único destino, motos y rutas, y se pueda mostrar "te faltan N para la Sport". Quitar conos y obstáculos de personalizar.

### Recortes

- *eliminar* Puntos, cadena, multiplicador y puntos perdidos: Compiten con los metros de caballito y suelen acabar en 0 (ux_08, ux_13). Las monedas pueden salir de los metros.
- *eliminar* Marcadores locales top 10 por ruta: Es un solo jugador y ordena por puntos; duplica el récord.
- *eliminar* Diario del piloto: Es texto para leer que solo premia acciones ya premiadas por logros y misiones.
- *eliminar* 15 estrellas ocultas con notas: Exigen leer en plena partida y alimentan el diario. Si gustan, dejarlas como monedas sin texto.
- *eliminar* 14 logros: Solapan con las misiones. Quien quiera conservarlos puede esconderlos en la hoja de progreso.
- *esconder* Estadísticas de por vida: Informativas; no cambian ninguna decisión.
- *eliminar* Misión semanal: Un cuarto objetivo con cifras enormes (16000 m). Tres diarias bastan.
- *fusionar* 6 retos de taller: Son misiones con moto y ruta fijas; pueden ser de vez en cuando una misión especial con botón "Probar".
- *fusionar* Retos caballito 15 m, invertido 3 m y salto: Son objetivos de una partida, es decir, misiones; no modos en el desplegable.
- *esconder* Fantasma: cifra del HUD, tramos y casilla: El fantasma visible se explica solo; los segundos por tramo no ayudan a equilibrar.
- *eliminar* Gráfica de velocidad en resultados: Ilegible y sin decisión asociada (ux_13).
- *esconder* Estilos comprables de casco, chaqueta y moto: Dispersan las monedas; dejarlos gratis dentro de una única hoja de personalizar.

## Legibilidad

Las cifras grandes en blanco se leen, pero casi todo lo demás (10-12 pt sobre cristal al 30 %, que además encoge con la ventana) no se lee de un vistazo, y el medidor de equilibrio, que es el juego, pesa menos que la velocidad. Hace falta menos texto, más grande y sobre placas más opacas.

**Jerarquía propuesta:** 1º El equilibrio del caballito: medidor grande junto a la moto y metros actuales. 2º El aviso de peligro u obstáculo (una sola píldora, icono y 2-3 palabras). 3º Puntos con multiplicador y distancia a meta, en placas opacas; la velocidad queda por debajo, pequeña. Desaparecen rpm, la fila 'Carrera ·', el nombre del tramo, la etiqueta del clima, la etiqueta 'PUNTOS' y la pared de 12 teclas.

### Hallazgos

- **[Crítico, S] Texto verde, amarillo y atenuado casi invisible sobre el cristal del HUD**
  - Evidencia: Visto en responsive_size-760x520.png y responsive_size-2560x967.png: 'POSICIÓN 1/2' y 'a 420 m del siguiente' casi desaparecen. La placa es negro al 0,30 (HUDKit.swift, glass) y las etiquetas van al 66 % (RideView+HUD.swift:26). Contraste aproximado, medido con la mediana de píxeles de la placa en esas capturas y en la de nieve: verde 1,7-2,1:1, etiquetas al 66 % 2,4-2,9:1, amarillo 2,4-2,9:1, blanco 3,6-4,4:1. Mínimo recomendado para texto pequeño: 4,5:1.
  - Propuesta: Placa por defecto a 0,55-0,62, el valor que ya usa Alto contraste (feature-shots_hud-accessible.png se lee bien). Etiquetas en blanco al 85 % como mínimo. El verde y el naranja, solo como fondo de píldora o icono, con el texto en blanco y siempre con ▲/▼, sin depender de la opción 'No depender solo del color'. Retirar el desvanecido de popups hasta alpha 0,2 (línea 103).
- **[Crítico, M] El HUD encoge con la ventana: textos de 10-11 pt quedan en unos 7-8 pt**
  - Evidencia: RideView+Drawing.swift:27-31 escala toda la escena, HUD incluido, con s=h/720. La ventana mínima es 760×520 (main.swift:58), donde s es 0,72 o menos: 'PUNTOS' (10 pt) queda en 7,2 pt y marcha/rpm, sección y brecha (11 pt) en 7,9 pt. Es un cálculo sobre el código; responsive_size-760x520.png se ve coherente con él.
  - Propuesta: Separar la escala del HUD de la del mundo: max(1, s) para el texto, o compensar con textScale = access.textScale / min(1, s). Fijar un mínimo efectivo de 12 pt y, en ventanas pequeñas, quitar filas en vez de encogerlas.
- **[Crítico, M] El medidor de equilibrio es pequeño, lejano y secundario frente a la velocidad**
  - Evidencia: Visto en ux_05-caballito.png: caja de 200×66 arriba del todo, barra de 4 pt, título gris de 11 pt y cifra de 25 pt, mientras la velocidad va a 38 pt (RideView+HUD.swift:111-130 y 230). La zona buena es un trocito verde de unos 20 px. 'Maestría' y '¡Límite!' se añaden como texto de 11 pt al título (líneas 115-117), imposible de leer mientras se mira la moto.
  - Propuesta: Convertirlo en el elemento principal: arco o barra de unos 360×14 pt junto a la moto o justo encima, metros a 40 pt, y estado por color de todo el arco más forma (aguja que entra en la zona, parpadeo con icono ⚠ grande en el límite), sin palabras. Bajar la velocidad a unos 24 pt.
- **[Crítico, S] 12 ayudas de teclas a la vez durante los primeros 7 segundos**
  - Evidencia: Visto en ux_03, ux_05 y ux_09: dos filas con acelerar, levantar, peso, frenos, saltar, Z, X, invertido, sin manos, giro 360°, superman y voltereta, sobre la carretera y bajo la moto. Con hintsMode=1 duran elapsed<7 en las 3 primeras salidas (RideView+HUD.swift:212-217), que es justo cuando el jugador no puede leerlas. En el tutorial conviven con la instrucción (ux_12).
  - Propuesta: Mostrar solo lo necesario para el caballito (↑ acelerar, ← levantar, → corregir), en teclas grandes, hasta que el jugador haga el primero. En el tutorial, solo la tecla del paso actual. El resto, en el panel de pausa.
- **[Importante, M] El resultado es un bloque centrado de 6 o más líneas sin cifra protagonista**
  - Evidencia: Visto en ux_08-resultado-caida.png: tres líneas a 15 pt con varios datos unidos por '·' ('0.0 m de invertido', '0 puntos (récord 0) · +0 monedas') y notas en 12 pt gris. RideView+Overlay.swift:34-56 puede añadir además tramos vs fantasma, posición, logros y progreso. 'Volver a salir' tiene el mismo estilo que 'Volver al taller': solo Continuar recibe color de acento (línea 20). El color del botón en la captura es una composición aproximada.
  - Propuesta: Una cifra gigante (mejor caballito, unos 64 pt) con '¡Récord!' o 'récord 37 m', una línea con las monedas y como mucho un logro. Ocultar los valores a cero. 'Volver a salir' como botón principal con acento. Tramos, notas y gráfica tras 'Detalles'.
- **[Importante, M] La ayuda es un muro de texto**
  - Evidencia: Visto en ux_15-ayuda.png: unas 25 líneas seguidas con teclado, mando, técnica del caballito y Touch Bar, todo al mismo peso; la instrucción esencial (acelerar + levantar, corregir con →) queda en la mitad inferior.
  - Propuesta: Primera vista: tres teclas dibujadas grandes (↑, ←, →) con una palabra cada una y el botón A rodar. Pestaña o desplegable 'Todos los controles' en rejilla de dos columnas; mando y Touch Bar solo si hay hardware presente.
- **[Importante, S] Filas duplicadas o técnicas que compiten con lo importante en el HUD**
  - Evidencia: Visto en responsive_size-760x520.png y feature-shots_hud-accessible.png: la placa izquierda repite '575 m / de 1.200 m' y 'Carrera · 575 / 1200 m' (RideChallenges.swift:160), y suma tramo y clima. La placa de velocidad muestra 'A1 · 9240 rpm' (RideView+HUD.swift:234). En la derecha, posición, brecha, PUNTOS, cadena y popups apilan hasta 6-7 filas.
  - Propuesta: Izquierda: distancia y barra. Derecha: puntos y, en carrera, '1/2'. Quitar rpm, la fila 'Carrera ·', la etiqueta 'PUNTOS' y el nombre del tramo (ya lo avisa la píldora central).
- **[Menor, S] Textos de apoyo del taller en 11 pt gris o terciario**
  - Evidencia: Visto en ux_02-vehiculo-bloqueado.png: pie 'Selecciona un vehículo...' casi ilegible (NativeGarage.swift:48-49, tertiaryLabelColor), filas bloqueadas atenuadas enteras, nombre incluido, y párrafos explicativos de 11 pt en el inspector (NativeGarage.swift:271, 278, 321, 337, 362).
  - Propuesta: Eliminar el pie y las explicaciones fijas (pasarlas a tooltip). En las filas bloqueadas, atenuar solo la miniatura y dejar el nombre con contraste normal más candado y precio. Mínimo 12 pt.

### Recortes

- *esconder* Línea de marcha y rpm bajo la velocidad: 11 pt ilegibles en marcha; mostrar solo la marcha, y solo en modo manual.
- *eliminar* Fila 'Carrera · x / y m' de la placa izquierda: Repite la distancia y la meta que ya están dos filas arriba.
- *esconder* Segunda fila de ayudas (Z, X, E, H, G, V, voltereta): Trucos avanzados; llevarlos a la pausa o mostrarlos cuando ya se domine el caballito.
- *fusionar* Popups '+30 Obstáculo esquivado' bajo los puntos: Basta un '+30' breve junto al total; el texto no se lee y se desvanece.
- *eliminar* Nombre de tramo y clima en la placa izquierda: El clima se ve en la escena y el cambio de tramo ya sale en la píldora central.
- *esconder* Invertido, tramos vs fantasma y notas en el resultado: Solo deben verse si son distintos de cero o al pedir detalles.
- *esconder* Párrafos de Touch Bar y mando en la ayuda: Solo interesan a quien tiene ese hardware.

## Tamaños de ventana

La ventana grande se sostiene, pero al reducirla la interfaz solo se encoge: no hay modo compacto, el texto del HUD baja hasta unos 7-9 pt y en el taller la moto queda diminuta mientras las fichas técnicas y ajustes repetidos se comen el sitio. En ventanas muy anchas y bajas hay además un fallo de encuadre calculado en código (no capturado en el extremo).

**Jerarquía propuesta:** En partida: 1º el medidor de equilibrio y la moto despejada (sin nada sobre la carretera); 2º distancia y velocidad; 3º puntos y cadena. En ventana pequeña desaparecen las teclas de trucos, rpm, tramo, hueco al rival y popups. En el taller: 1º moto grande, 2º botón Rodar, 3º elegir vehículo y ruta; desaparecen la ficha técnica, la cabecera del inspector y las monedas repetidas.

### Hallazgos

- **[Crítico, M] El HUD escala sin suelo: en ventana mínima el texto es ilegible**
  - Evidencia: RideView+Drawing.swift:29-31: escala s=alto/720, sin mínimo. A 760x520 (main.swift:58) s=0,72: el texto de 11 pt (tramo, rpm, clima, 'a 420 m del siguiente') queda en unos 7,9 pt y 'PUNTOS' de 10 pt en 7,2 pt (calculado). Visto en responsive_size-760x520: las mismas 4 placas y 2 filas de teclas que en grande, solo más pequeñas.
  - Propuesta: Separar la escala del HUD de la del mundo, con un mínimo de 0,9. Añadir un modo compacto cuando ancho<900 o alto<600: solo distancia, velocidad, puntos y medidor de equilibrio. Fuera 'de 1.200 m', tramo, rpm/marcha, hueco al rival y popups.
- **[Importante, S] Ventana muy ancha y baja: el suelo y la moto suben hasta chocar con el HUD**
  - Evidencia: RideView+Drawing.swift:30-32 limita el ancho de escena a 1700, así que sceneHeight=1700/proporción. GameView.swift:32 resta además presentationOffset=min(0,alto-690) a un groundY que ya es 0,636*alto. Calculado, no visto: a 1512x520 el suelo queda en y≈269 de 586 y la cabeza del piloto cerca del medidor; a proporción 3,5:1 el suelo cae a y≈90 y el piloto sale de pantalla. En responsive_size-1700x640 ya se ve el inicio del desplazamiento (suelo al 56 % en vez del 64 %).
  - Propuesta: Quitar la doble corrección: groundY=max(alturaMínimaPiloto, 0,636*H) sin presentationOffset. O limitar la proporción (ampliar el tope de 1700 o usar bandas laterales). Añadir 1512x520 y 2400x600 a responsiveSnapshots (main.swift:308).
- **[Importante, S] Dos filas de 12 teclas cubren la carretera en los primeros segundos**
  - Evidencia: responsive_size-760x520 y ux_11: las dos filas ocupan cerca del 77 % del ancho justo sobre el asfalto; con la placa de velocidad, el HUD inferior llena el 23 % del alto. En feature-shots_hud-accessible (texto grande) casi tapan la rueda. RideView+HUD.swift:239-275 las parte en más filas cuanto menos ancho hay. Por defecto solo salen en las 3 primeras salidas y 7 s (HUD.swift:217), o sea, justo al jugador nuevo.
  - Propuesta: Mostrar solo 3 teclas (acelerar, levantar, peso delante), en una fila. Cada truco se enseña en el tutorial o cuando toca. Ocultar el resto de filas; en modo compacto, nada de filas, solo el texto del paso.
- **[Importante, S] Taller mínimo: la moto es lo más pequeño y la ficha técnica manda**
  - Evidencia: ux_14 (760x520): 4 cifras técnicas (velocidad, aceleración, suspensión 120/120 mm, masa suspendida) ocupan unos 160 pt de 520 y la moto unos 110 pt. RideView+Drawing.swift:77-79 fija 2 columnas x 2 filas por debajo de 1020 pt y artworkTop=282. Los dos récords se montan sobre el reflejo.
  - Propuesta: En alto<650 quitar la ficha técnica, o dejar una línea 'Potencia / Peso' en barras sin unidades. La moto debe tener al menos el 45 % del alto. Fundir los dos récords en una sola línea bajo el título.
- **[Importante, S] El inspector mínimo se corta y repite lo que ya está en pantalla**
  - Evidencia: ux_14: cabecera 'Ajustes de salida' + '234 monedas · misiones 1/4' y botón fijo dejan el desplegable de Reto y su texto cortados a media línea. Las monedas salen ya en la cápsula central (y otra vez en Progreso, NativeGarage.swift:346). Con vehículo bloqueado el pie añade 2 líneas y otro botón (ux_02), y queda aún menos scroll. responsive_inspector-sport: desplegado es una tira de unas 3 pantallas a 520 de alto.
  - Propuesta: Quitar la cabecera y el resumen. Ocultar la sección Vehículo cuando la barra lateral está visible. Pasar la descripción del reto y la dificultad a tooltip. Con bloqueo, un solo botón 'Desbloquear · 220' que sustituya a Rodar.
- **[Importante, M] El panel de resultado tiene alto libre y puede no caber en 520 pt**
  - Evidencia: RideView+Overlay.swift:24: ancho fijo 380, sin límite de alto ni scroll; apila título, 3 líneas, N notas (parciales, logros, posición), gráfica de 84 pt y 2 botones. En ux_08 (sin gráfica) ya mide unos 390 pt de escena. Que se recorte con gráfica y 4 o más notas es suposición por suma de alturas, no está capturado.
  - Propuesta: Resultado = una cifra grande (metros o caballito), una sola nota (la más relevante) y 'Otra vez' como botón primario arriba. Gráfica y resto de notas detrás de 'Detalles'.
- **[Importante, S] La ayuda es un muro de texto más alto que la ventana mínima**
  - Evidencia: ux_15-ayuda: unas 25 líneas (teclado, mando, Touch Bar) en un NSAlert (main.swift:564). La captura da unos 750 pt de alto frente a 520 de ventana; el tamaño real del alert en pantalla es suposición.
  - Propuesta: Sustituir por un dibujo de 4 teclas y una frase ('mantén ↑ + ←, corrige con →'). Mando y Touch Bar en pestañas o fuera. Botón 'Probar tutorial'.
- **[Menor, S] En ventanas altas o cuadradas sobra un tercio de tierra vacía**
  - Evidencia: responsive_size-900x900 y 1000x967: el suelo va fijo al 63,6 % (RideView+Drawing.swift:32) y bajo la carretera queda una franja marrón de cerca del 25 % donde flotan las teclas y la velocidad.
  - Propuesta: Con proporción menor de 1,3, bajar groundY a 0,72*H y anclar la velocidad en una esquina inferior.

### Recortes

- *esconder* Ficha técnica del taller (mm de suspensión, masa suspendida, m/s²): Ocupa el sitio de la moto en ventana pequeña y no ayuda a decidir; detrás de 'Ficha'.
- *eliminar* Segunda fila de teclas de trucos en partida: Tapa la carretera; los trucos se aprenden en el tutorial o en la pausa.
- *eliminar* Cabecera 'Ajustes de salida' y resumen de monedas/misiones: Las monedas ya están en la cápsula y roban alto de scroll.
- *esconder* Desplegable Vehículo del inspector cuando hay barra lateral: Duplica la lista; solo hace falta en ventana estrecha.
- *eliminar* Texto al pie de la barra lateral ('Selecciona un vehículo...'): Obvio y le quita una fila a la lista.
- *esconder* rpm/marcha, 'de 1.200 m', tramo y hueco al rival en modo compacto: Secundarios e ilegibles a 7-8 pt.
- *fusionar* Dos placas de récords del taller: Una línea basta y libera el suelo de la moto.

## Convenciones de macOS

La app tiene piezas nativas, pero no una arquitectura de navegación: la personalización, el progreso y los ajustes se reparten entre inspector, hojas, alertas y menús, con entradas duplicadas y alguna que no hace nada. Conviene dejarla en un solo taller con «Rodar», una ventana «Progreso» y una ventana «Ajustes» (⌘,); lo que digo de la barra de herramientas sale del código, porque las capturas no la muestran.

**Jerarquía propuesta:** 1.º «Rodar» (un único botón de acento, con la moto elegida en la lista) y el récord de caballito. 2.º Ruta y reto, en dos controles compactos. 3.º «Progreso» (monedas y misiones de hoy) tras un solo botón. Detrás de «Personalizar» quedan colores y afinado; en «Ajustes» (⌘,), idioma, teclas y accesibilidad. Desaparecen la hoja «Hazla tuya», el ▶ y «Taller» de la barra en el taller, el selector de vehículo duplicado, el segundo contador de monedas y las estadísticas en alerta.

### Hallazgos

- **[Crítico, M] La personalización está duplicada y ⌘, no hace nada en el taller**
  - Evidencia: Visto en código. main.swift:583-585: en el taller, «Personalizar piloto y moto… ⌘,» solo ejecuta inspectorItem.isCollapsed=false. El inspector ya está visible y «Más ajustes» no se abre. En partida o pausa abre otra hoja, «Hazla tuya» (ux_16), con un subconjunto de «Personalizar» y «Afinado» (responsive_inspector-sport). La misma clave obstacles se llama «Conos en la carretera» en la hoja (main.swift:601) y en el menú (576), y «Obstáculos y charcos» en el inspector (NativeGarage.swift:339).
  - Propuesta: Eliminar la hoja «Hazla tuya» y el elemento de barra «customize». Dejar la apariencia solo en el taller, en un apartado «Personalizar» que el menú abra, despliegue y enfoque. Reservar ⌘, para «Ajustes…». Usar un único nombre, «Obstáculos», y quitar la orden de conos del menú.
- **[Crítico, M] El progreso está en cuatro sitios y el Centro del piloto casi no se descubre**
  - Evidencia: Visto. El Centro del piloto (PilotCenter.swift: Diario, Retos de taller, Marcadores, Secretos) solo se abre desde Visualización ⌘⌥J (main.swift:577), el menú del Dock y enlaces. No hay botón en el taller ni en la barra. Las estadísticas y logros van en un NSAlert aparte (NativeGarage.swift:717). Las misiones y los récords están en «Más ajustes > Progreso» (responsive_inspector-sport). Las monedas salen dos veces a la vez, y las misiones 0/4 en la cabecera (ux_01).
  - Propuesta: Una sola ventana «Progreso» con tres apartados: Hoy (misiones), Récords (marcadores, estadísticas, logros) y Retos. Abrirla con un botón con texto en el taller, o al pulsar la pastilla de monedas, y moverla a un menú «Ventana». Quitar la sección Progreso del inspector y el NSAlert. Dejar las monedas solo en la pastilla.
- **[Importante, S] Barra de herramientas de solo iconos con botones redundantes o sin efecto**
  - Evidencia: Visto en código, no en capturas. main.swift:92 usa displayMode .iconOnly. Por defecto muestra sidebar, garage, pause, sound e inspector (518). «pause» se convierte en ▶ «Rodar» en el taller y duplica el botón grande «Rodar». «garage» usa square.grid.2x2, que no se lee como «Taller», y sigue activo estando ya en el taller (validateToolbarItem solo desactiva sidebar, inspector y pause). Los dos conmutadores de panel quedan desactivados durante la partida.
  - Propuesta: En el taller, dejar solo el sonido y, como mucho, «Progreso» con etiqueta; quitar ▶ y «Taller». En partida, mostrar «‹ Taller» con texto (isNavigational) y Pausa. Quitar el conmutador del inspector de la barra por defecto, porque ocultarlo deja el taller sin «Rodar».
- **[Importante, S] El vehículo se elige dos veces, en la barra lateral y en el inspector**
  - Evidencia: ux_01: la lista «Vehículos» con precios y candados está junto a la sección «Vehículo» del inspector, cuyo desplegable repite «Street 125». El nombre aparece además como título grande en el centro.
  - Propuesta: Quitar la sección «Vehículo» del inspector cuando la barra lateral está visible, y mostrarla solo si está plegada por ancho (ux_14). Así «Ruta» y «Reto» suben y caben sin desplazamiento.
- **[Importante, M] La ayuda es un muro de texto en un NSAlert y no aparece sola**
  - Evidencia: ux_15 y main.swift:559-565: unas 25 líneas con teclas, mando, Touch Bar y técnica en una sola alerta. En el código solo encontré su llamada desde Ayuda, sin ningún aviso de primer arranque (deducido por búsqueda). El tutorial está escondido como una opción del desplegable «Reto».
  - Propuesta: En el primer arranque, hacer que «Rodar» lance el tutorial (con «Saltar»). Sustituir la alerta por una ventana de una pantalla con cuatro teclas dibujadas (↑ ← → ↓) y un enlace «Todos los controles» a Ajustes > Teclas. Añadir «Tutorial» al menú Ayuda.
- **[Importante, M] Los ajustes globales viven en «Accesibilidad y controles», dentro de «Visualización»**
  - Evidencia: main.swift:577: el menú Visualización mezcla paneles, día/noche, sonido, pantalla completa, Touch Bar, Accesibilidad y Centro del piloto. La hoja (responsive_accessibility-0, AccessibilitySheet.swift) contiene además el idioma y las teclas, y el menú de la app no tiene «Ajustes…». Día/Noche y Sonido no muestran marca de estado (validateMenuItem, 542-546).
  - Propuesta: Crear una ventana estándar «Ajustes…» (⌘,) con las pestañas General (idioma, sonido), Controles y Accesibilidad. Dejar en «Visualización» solo paneles y pantalla completa. Poner marca de verificación en los conmutadores.
- **[Importante, S] Faltan los menús estándar de macOS**
  - Evidencia: Visto en main.swift:567-580: solo existen los menús app, Partida, Visualización y Ayuda. No hay menú «Ventana», así que no quedan definidos ⌘M ni ⌘W, ni hay Zoom. En el menú de la app falta «Ocultar otros». El comportamiento de ⌘M y ⌘W lo deduzco del código, no lo he probado.
  - Propuesta: Añadir el menú «Ventana» (Minimizar ⌘M, Zoom, Cerrar ⌘W, Progreso) y asignarlo a NSApp.windowsMenu. Añadir «Ocultar otros» y «Mostrar todo».
- **[Importante, S] El panel de resultado no prioriza la acción ni el dato**
  - Evidencia: ux_08 (composición aproximada): hay de 6 a 8 líneas antes de «Volver a salir», con «0.0 m de invertido», «0 puntos (récord 0)» y el diario. En RideView+Overlay.swift:24, retryButton no tiene bezelColor y solo «Continuar» lleva color de acento, así que en resultados no hay botón destacado aunque Intro reintente (línea 66).
  - Propuesta: Mostrar una cifra grande (caballito), como mucho una línea de récord o monedas, y «Volver a salir» como botón de acento. Llevar tramos, cadena perdida, diario y gráfica a «Detalles». Ocultar los valores a cero.

### Recortes

- *eliminar* Hoja «Hazla tuya» (personalizar en partida): Duplica el inspector del taller y usa otros nombres.
- *esconder* Desplegable «Vehículo» del inspector: Solo hace falta cuando la barra lateral está plegada.
- *eliminar* Botones de barra ▶ Rodar y «Taller» en el taller: Uno duplica el botón principal y el otro no hace nada ahí.
- *fusionar* Estadísticas y logros (NSAlert), sección Progreso y Centro del piloto: Son un mismo concepto repartido en tres superficies.
- *esconder* Diario y Secretos como pestañas propias: Son contenido de lectura, secundario frente al caballito; pueden ir como detalle dentro de «Progreso».
- *eliminar* «Activar / desactivar conos» en el menú Partida: Es un ajuste de la salida que ya está en el inspector, sin marca de estado.
- *fusionar* Accesibilidad y controles, idioma y sonido: Deben vivir en una única ventana «Ajustes» (⌘,).
