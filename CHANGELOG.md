# Changelog — Activity Day Life (app)

## 2.1.3 — 10 de diciembre de 2026

- **Meta de misiones** (antes "Meta del día"): ya no se reinicia cada día. Cada **15** completadas (misiones + vida diaria) ganas **+500 XP y +2 monedas** y el contador vuelve a 0/15. El avance se guarda aunque cambie la fecha.
- La tarjeta del inicio muestra cuántas te faltan y cuántos premios llevas en total.

## 2.1.2 — 10 de diciembre de 2026

- **Desglose de XP**: al completar una misión (o vida diaria, o al terminar la última submisión) aparece una ventana que muestra cuánta XP viene de la misión, de las mascotas, del pañuelo, el collar o la pelota, del x2 y de la meta del día, más las monedas ganadas.
- **La vida diaria también da monedas**: 1 por cada una completada.

## 2.1.1 — 10 de diciembre de 2026

- **Submisiones editables**: el texto de cada submisión se puede cambiar (lápiz o tocando el texto), tanto al crear la misión como en el detalle de una misión pendiente.
- **Meta del día nueva**: cuenta lo que completas en el día (misiones + vida diaria), no lo que estaba programado para hoy.
  - Cada **10 completadas** te da **+500 XP y +2 monedas**; el contador vuelve a 0/10 y puedes ganarlo otra vez.
  - Se reinicia a medianoche (hora de México).
  - Al completar la que llega a 10 te avisa con el premio.

## 2.1.0 — 10 de diciembre de 2026

### Mascotas
- Ahora puedes tener varias mascotas: un **equipo de 3 posiciones** (la posición 1 es la líder) y una **estancia** donde descansan las demás.
- Puedes cambiarlas de posición o mandarlas a la estancia cuando quieras.
- El bono de nivel suma los niveles de las 3 mascotas del equipo (+1% de XP por nivel).
- Nuevo costo por nivel: **7,500 XP** del nivel 0 al 19 y **+2,500 cada 20 niveles** (10,000 del 20 al 39, 12,500 del 40 al 59…).
- Botón **Recuperar XP**: te regresa toda la XP invertida en una mascota y la deja en nivel 0. Cuesta 5 monedas, con **1 uso gratis** al instalar esta versión.

### Tortuga (nueva mascota)
- Bloqueada hasta el **20 de diciembre**, con cuenta regresiva.
- Habilidad: **ruleta diaria** que se gira a mano (la tortuga tiene que estar en el equipo).
  - Nivel 1: 90% 100 XP · 5% 500 XP · 4.9% 1,000 XP · 0.1% 5,000 XP.
  - Desde el nivel 5 aparece el **multiplicador x2** (0.1%).
  - Nivel 50: 5% 100 · 10% 500 · 20% 1,000 · 40% 5,000 · 25% x2, y **2 giros al día**.
  - Entre el 1 y el 50 las probabilidades suben poco a poco.
- El x2 se usa desde el menú ⋯ de una misión pendiente ("Usar multiplicador x2"): esa misión da el doble de XP.

### Objetos y tienda
- Cada mascota puede llevar **2 objetos**.
  - **Pañuelo amarillo**: +10% de XP por misión (solo en la posición 1).
  - **Collar con garra**: +500 XP por misión completada (solo en la posición 1).
  - **Pelota**: +200 XP por misión (en cualquier mascota del equipo).
- **Monedas**: ganas 1 por cada misión completada (desde ya).
- **Tienda**: cada objeto cuesta 50 monedas y se compra una sola vez. Abre el **20 de diciembre**.

### Otros
- Las misiones aceptan cualquier cantidad de horas (antes se trababa arriba de 1,000).
- La IA de redacción es más resistente: prueba varios modelos de Gemini y muestra el error exacto si falla.
- El inicio y Estadísticas muestran monedas, bono del equipo y multiplicadores.
