# Guía de estilo visual

Reglas para que arte, HUD y menús hablen el mismo lenguaje: el de una app que viniera con el sistema.

- **Identidad:** el caballito como juego de equilibrio con física creíble. Todo lo demás es contexto.
- **Una idea por pantalla:** el taller muestra un vehículo, su nombre, tu mejor caballito y «Rodar»; el HUD, lo que hace falta en ese instante.
- **Tipografía:** SF Pro; cifras en SF Rounded con números tabulares (`art.text(..., mono: true)`), para que un contador no tiemble.
  Jerarquía: cifra principal 25–38 pt semibold; etiqueta 10–12 pt medium al 66 % de opacidad; unidades junto a la cifra, más pequeñas.
- **Placas de cristal:** `art.glass`: negro al 30 % (62 % con alto contraste), brillo suave en el borde superior y filete de 0,5 pt.
  Esquinas continuas de 16–22 pt; las píldoras usan media altura. Una placa por zona (izquierda: recorrido; derecha: reloj y puntos;
  centro: equilibrio y avisos; abajo: velocidad), nunca texto suelto sobre la escena.
- **Teclas:** las ayudas de teclado se dibujan como teclas con relieve (`art.keycap`), no como una línea de texto.
- **Colores de estado:** bueno = verde (o azul con paleta de daltonismo), aviso = naranja, cadena = amarillo.
  Nunca solo color: con «No depender solo del color» se añaden símbolos ▲ ▼ ★ ⚠.
- **Taller:** fondo oscuro neutro con luz del color de la pintura de cada vehículo; reflejo que se funde con el fondo.
  Un solo botón de color (ámbar), «Rodar», bajo la moto. Las cifras técnicas solo bajo demanda (al pasar el ratón por la lista).
  A la derecha, en este orden: modo, dificultad, ruta y una misión; el resto, plegado.
- **Inspector y menús:** controles nativos de AppKit; títulos de sección en minúscula con inicial mayúscula; botón principal grande.
- **Pausa y resultados:** panel de cristal sin HUD detrás; el resumen de la partida en 15 pt, los logros y notas en 12 pt secundarios.
- **Movimiento:** con Reducir movimiento no hay zoom de cámara, polvo mínimo ni cámara lenta.
- **Icono:** un solo glifo blanco (la moto en caballito) sobre placa cálida de curva continua, con sombra y brillo; sin escenas ni detalles que se pierdan a 16 px.
- **Mecánica a la vista:** cada vehículo muestra sus piezas reales; ninguna pieza flota y los guardabarros van por fuera del neumático.
