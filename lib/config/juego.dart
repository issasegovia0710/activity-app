/// Catálogo visual del juego de mascotas (versión 2.1.0).
/// Las reglas y precios reales viven en la API; aquí solo van imágenes y textos de apoyo.
class Juego {
  static const String version = '2.1.0';

  static const String moneda = 'assets/objetos/moneda.png';
  static const String estancia = 'assets/mascotas/estancia.jpg';

  static String imagenMascota(String? especie) {
    switch (especie) {
      case 'tortuga':
        return 'assets/mascotas/tortuga.png';
      default:
        return 'assets/mascotas/lobo.png';
    }
  }

  static String nombreEspecie(String? especie) {
    switch (especie) {
      case 'tortuga':
        return 'Tortuga';
      default:
        return 'Lobito';
    }
  }

  static String imagenObjeto(String? item) {
    switch (item) {
      case 'panuelo':
        return 'assets/objetos/panuelo.png';
      case 'collar':
        return 'assets/objetos/collar.png';
      default:
        return 'assets/objetos/pelota.png';
    }
  }

  static String nombreObjeto(String? item) {
    switch (item) {
      case 'panuelo':
        return 'Pañuelo amarillo';
      case 'collar':
        return 'Collar con garra';
      case 'pelota':
        return 'Pelota';
      default:
        return 'Objeto';
    }
  }

  static String miles(int numero) {
    final texto = numero.abs().toString();
    final buffer = StringBuffer();

    for (int i = 0; i < texto.length; i++) {
      if (i > 0 && (texto.length - i) % 3 == 0) buffer.write(',');
      buffer.write(texto[i]);
    }

    return numero < 0 ? '-$buffer' : buffer.toString();
  }

  /// 9d 04h 12m 30s
  static String cuentaRegresiva(int segundos) {
    if (segundos <= 0) return '¡Ya está aquí!';

    final dias = segundos ~/ 86400;
    final horas = (segundos % 86400) ~/ 3600;
    final minutos = (segundos % 3600) ~/ 60;
    final seg = segundos % 60;

    String dos(int n) => n.toString().padLeft(2, '0');

    if (dias > 0) return '${dias}d ${dos(horas)}h ${dos(minutos)}m ${dos(seg)}s';
    return '${dos(horas)}h ${dos(minutos)}m ${dos(seg)}s';
  }

  static int entero(dynamic v) {
    if (v is int) return v;
    if (v is double) return v.round();
    return int.tryParse('${v ?? ''}') ?? 0;
  }
}
