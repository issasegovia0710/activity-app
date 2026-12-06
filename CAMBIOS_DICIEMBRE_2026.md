# Cambios de diciembre 2026 — Activity Day Life

## Qué cambió en la app

- **Sin ejercicio**: se quitó la pantalla, la pestaña, la ruta `/ejercicios` y todo lo que cargaba rutinas.
- **Nuevo tablero estilo noche** (como los diseños): barra lateral en computadora, barra inferior en celular,
  tarjetas de filtro, Progreso general, Racha, Experiencia de la semana y Metas del día.
- **Vida diaria** muestra `hechas/total` del día (ej. `0/10`, `4/10`, `10/10`). Se reinicia sola al cambiar de día.
- **Terminadas** muestra solo lo que completaste **hoy**; mañana ya no aparece.
- **Prioridades**: arrastra cada misión desde el ícono ⠿ para cambiar el orden. Para agregar una misión a
  prioridades usa el menú ⋯ de la tarjeta.
- **Recarga automática**: después de cualquier acción (completar, cambiar fecha, prioridades, submisiones,
  regresar de otra pantalla) el tablero se recarga solo. El botón de recarga sigue arriba.
- **Notas con IA**: botón "Redactar con IA" en el formulario de misión, en el editor de actividades y en el
  detalle de cada misión. Corrige ortografía y da coherencia; tú eliges si usas el texto.
- **Submisiones**: se agregan al crear la misión o en su detalle (toca la tarjeta). Al marcar la última,
  la misión se completa sola y te da la XP. Las misiones repetitivas copian sus submisiones a la siguiente fecha.
- **Mascota** (nueva sección): el lobito de tu hoja de personaje, animado (respira, flota, salta, cambia de
  expresión). Puedes acariciarla, jugar, darle premio y salir a explorar. Puedes ponerle nombre.

## Mascota: niveles y bono

- Cada nivel de la mascota = **+1% de XP** en misiones y vida diaria (el servidor lo aplica al completar).
- Costo por nivel: niveles 0–19 → 15,000 XP; 20–39 → 17,500; 40–59 → 20,000; y así +2,500 cada 20 niveles.
- Puedes subir un nivel exacto o invertir cualquier cantidad (se acumula).
- **Tu XP total y tu nivel no bajan** al invertir: se descuenta de tu "XP disponible para la mascota"
  (XP total − XP ya invertida). Si prefieres que sí se reste de tu XP total, es un cambio pequeño.

## Cómo probar

```bash
flutter pub get
flutter run -d chrome     # o tu dispositivo
```

Las imágenes de la mascota están en `assets/mascota/` (ya registradas en `pubspec.yaml`).

## Mascota en 3D con Meshy (siguiente paso)

Desde aquí no se pudo entrar a Meshy (el entorno de trabajo no tiene salida a internet). La app ya funciona
con la mascota 2D animada. Para hacer la versión 3D en tu cuenta de Meshy:

1. En Meshy → **Image to 3D**, sube la imagen grande del lobito (la de pie, de tu hoja de personaje).
2. Activa textura; estilo "cartoon / stylized".
3. Cuando esté listo: **Animate → Rig**, y agrega animaciones *Idle*, *Walk* y *Jump/Happy*.
4. Descarga en **GLB** y guárdalo como `assets/mascota/mascota.glb`.

Con el `.glb` se puede mostrar en la sección Mascota con el paquete `model_viewer_plus`
(funciona en Android, iOS y web; en Windows no).
