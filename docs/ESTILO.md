# Guía de estilo visual

«Cartel de carretera»: el juego tiene su propio lenguaje, no el de una utilidad del sistema. Los motivos y el detalle están en [REDISENO.md](REDISENO.md); el código común, en `Sources/RideTheme.swift`.

- **Identidad:** el caballito como juego de equilibrio con física creíble. Todo lo demás es contexto.
- **Siempre oscuro:** tinta `#14171F`, panel `#1E232E`, crema `#F4EBD9`, humo `#B4BAC7`, ámbar `#FFB423`, peligro `#FF5A45`, bien `#2FD18C`.
- **Tipografía:** títulos en SF expandida black; cifras en SF condensada black con números tabulares; texto de 13 pt como mínimo.
- **Placas opacas** de tinta, nunca texto suelto sobre la escena. Un solo botón ámbar por pantalla, que se hunde al pulsarlo.
- **Controles propios** (`RideButton`, `RideSegments`, `RideCycler`, `RideToggle`, `RideSwatches`): todos con foco visible, teclado y VoiceOver; objetivo mínimo de 28 pt y contraste de 4,5:1.
- **Una ventana, una escena:** Taller y Progreso son páginas de la ventana; Ajustes es la única hoja. Esc siempre vuelve.
- **Colores de estado:** nunca solo color; con «No depender solo del color» se añaden símbolos ▲ ▼ ★ ⚠.
- **Teclas:** las ayudas de teclado se dibujan como teclas con relieve (`art.keycap`), no como una línea de texto.
- **Movimiento:** con Reducir movimiento no hay zoom de cámara, polvo mínimo ni cámara lenta.
- **Icono:** un solo glifo blanco (la moto en caballito) sobre placa cálida de curva continua, con sombra y brillo; sin escenas ni detalles que se pierdan a 16 px.
- **Mecánica a la vista:** cada vehículo muestra sus piezas reales; ninguna pieza flota y los guardabarros van por fuera del neumático.
