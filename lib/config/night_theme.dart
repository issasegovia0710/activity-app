import 'package:flutter/material.dart';

/// Paleta "noche en el bosque" usada por el tablero, la mascota y los paneles nuevos.
class Noche {
  static const Color fondo = Color(0xFF130F36);
  static const Color fondoAlto = Color(0xFF2A1F6E);
  static const Color panel = Color(0xFF221B58);
  static const Color panelClaro = Color(0xFF2C2470);
  static const Color borde = Color(0xFF5B4BC4);

  static const Color morado = Color(0xFF8B5CF6);
  static const Color moradoFuerte = Color(0xFF7C3AED);
  static const Color lila = Color(0xFFC4B5FD);
  static const Color rosa = Color(0xFFE879F9);
  static const Color azul = Color(0xFF3B82F6);
  static const Color cian = Color(0xFF22D3EE);
  static const Color verde = Color(0xFF34D399);
  static const Color ambar = Color(0xFFF59E0B);
  static const Color naranja = Color(0xFFF97316);
  static const Color rojo = Color(0xFFF43F5E);

  static const Color texto = Colors.white;
  static const Color textoSuave = Color(0xFFC9C3F2);
  static const Color textoTenue = Color(0xFF9C94D6);

  // Tarjetas de misión (claras, como en el diseño)
  static const Color tarjetaTexto = Color(0xFF1E1B4B);
  static const Color tarjetaTextoSuave = Color(0xFF6B6894);

  static const LinearGradient barraXp = LinearGradient(
    colors: [Color(0xFFD946EF), Color(0xFF8B5CF6), Color(0xFF3B82F6)],
  );

  static BoxDecoration panelDecoracion({
    Color? borde,
    double radio = 22,
    Gradient? gradiente,
  }) {
    return BoxDecoration(
      gradient: gradiente ??
          LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF2E2575).withOpacity(0.92),
              const Color(0xFF1C1650).withOpacity(0.92),
            ],
          ),
      borderRadius: BorderRadius.circular(radio),
      border: Border.all(
        color: (borde ?? Noche.borde).withOpacity(0.55),
        width: 1.3,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.28),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  static String rangoPorNivel(int nivel) {
    if (nivel >= 50) return 'Leyenda';
    if (nivel >= 40) return 'Héroe';
    if (nivel >= 30) return 'Guardián';
    if (nivel >= 20) return 'Explorador';
    if (nivel >= 10) return 'Aventurero';
    return 'Novato';
  }
}
