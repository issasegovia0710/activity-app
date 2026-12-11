import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/juego.dart';
import '../config/night_theme.dart';
import '../services/api_service.dart';
import '../widgets/mascota_animada.dart';
import '../widgets/noche_fondo.dart';
import '../widgets/noche_widgets.dart';
import '../widgets/ruleta.dart';

/// Mascotas 2.1.0: equipo de 3, estancia, objetos, tienda, ruleta de la tortuga y recuperar XP.
class MascotaScreen extends StatefulWidget {
  const MascotaScreen({super.key});

  @override
  State<MascotaScreen> createState() => _MascotaScreenState();
}

class _MascotaScreenState extends State<MascotaScreen> {
  final GlobalKey<MascotaAnimadaState> mascotaKey = GlobalKey<MascotaAnimadaState>();
  final TextEditingController cantidadController = TextEditingController();

  Map<String, dynamic>? estado;
  int? seleccionadaId;
  bool cargando = true;
  String? accionEnCurso;
  String? mensaje;
  Map<String, dynamic>? ultimoPremio;

  Timer? reloj;
  DateTime cargadoEn = DateTime.now();

  @override
  void initState() {
    super.initState();
    cargar();

    // Refresca las cuentas regresivas cada segundo.
    reloj = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    reloj?.cancel();
    cantidadController.dispose();
    super.dispose();
  }

  // ---------------- Datos ----------------

  int entero(dynamic v) => Juego.entero(v);

  List<Map<String, dynamic>> lista(dynamic raw) {
    if (raw is! List) return [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  List<Map<String, dynamic>> get mascotas => lista(estado?['mascotas']);
  List<Map<String, dynamic>> get bloqueadas => lista(estado?['bloqueadas']);
  List<Map<String, dynamic>> get objetos => lista(estado?['objetos']);

  Map<String, dynamic> mapa(String clave) {
    final raw = estado?[clave];
    return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  }

  List<String> objetosDe(Map<String, dynamic> m) {
    final raw = m['objetos'];
    return raw is List ? raw.map((e) => '$e').toList() : <String>[];
  }

  Map<String, dynamic>? mascotaEnPosicion(int posicion) {
    for (final m in mascotas) {
      if (m['posicion'] != null && entero(m['posicion']) == posicion) return m;
    }
    return null;
  }

  Map<String, dynamic>? get seleccionada {
    for (final m in mascotas) {
      if (entero(m['id']) == seleccionadaId) return m;
    }
    return mascotaEnPosicion(1) ?? (mascotas.isNotEmpty ? mascotas.first : null);
  }

  /// Segundos que faltan, descontando lo que ha pasado desde que se cargó el estado.
  int segundosRestantes(dynamic segundosServidor) {
    final transcurridos = DateTime.now().difference(cargadoEn).inSeconds;
    final restantes = entero(segundosServidor) - transcurridos;
    return restantes < 0 ? 0 : restantes;
  }

  String limpiarError(Object e) => e.toString().replaceFirst('Exception: ', '');

  void avisar(String texto, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: error ? const Color(0xFFB91C1C) : const Color(0xFF312E81),
          content: Text(texto, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      );
  }

  void aplicarEstado(dynamic response) {
    if (response is! Map) return;

    setState(() {
      estado = Map<String, dynamic>.from(response);
      cargadoEn = DateTime.now();
      final lider = estado?['lider'];
      if (seleccionadaId == null && lider is Map) seleccionadaId = entero(lider['id']);
    });
  }

  Future<void> cargar() async {
    try {
      final response = await ApiService.get('/mascotas');
      if (!mounted) return;
      aplicarEstado(response);
    } catch (e) {
      avisar(limpiarError(e), error: true);
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  /// Llama a la API, aplica el estado nuevo y muestra el mensaje.
  Future<Map<String, dynamic>?> ejecutar(
    String accion,
    Future<dynamic> Function() llamada, {
    bool mostrarMensaje = true,
  }) async {
    if (accionEnCurso != null) return null;

    setState(() => accionEnCurso = accion);

    try {
      final response = await llamada();
      if (!mounted) return null;

      aplicarEstado(response);

      if (response is Map) {
        final texto = response['mensaje']?.toString();
        if (mostrarMensaje && texto != null && texto.isNotEmpty) avisar(texto);
        return Map<String, dynamic>.from(response);
      }
    } catch (e) {
      avisar(limpiarError(e), error: true);
    } finally {
      if (mounted) setState(() => accionEnCurso = null);
    }

    return null;
  }

  Future<bool> confirmar(String titulo, String texto, {String boton = 'Aceptar'}) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.w900)),
        content: Text(texto),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Noche.moradoFuerte),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(boton, style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );

    return r == true;
  }

  // ---------------- Acciones ----------------

  Future<void> interactuar(Map<String, dynamic> m, String accion) async {
    mascotaKey.currentState?.reaccionar(ExpresionMascota.feliz);

    final r = await ejecutar(
      accion,
      () => ApiService.post('/mascotas/${m['id']}/interactuar', {'accion': accion}),
      mostrarMensaje: false,
    );

    if (r == null) return;

    final texto = r['mensaje']?.toString();
    setState(() => mensaje = texto);
    mascotaKey.currentState?.reaccionar(expresionDesdeTexto(r['reaccion']?.toString()));
    if (texto != null) mascotaKey.currentState?.decir(texto);
  }

  Future<void> invertir(Map<String, dynamic> m, {int? cantidad, bool subirNivel = false}) async {
    final monto = subirNivel ? entero(m['falta_siguiente_nivel']) : (cantidad ?? 0);

    if (monto <= 0) {
      avisar('Escribe una cantidad de XP mayor a 0.', error: true);
      return;
    }

    final ok = await confirmar(
      '¿Invertir XP?',
      'Vas a darle ${Juego.miles(monto)} XP a ${m['nombre']}.\n\n'
          'Tu XP total y tu nivel no bajan: se descuenta de tu XP disponible para mascotas.',
      boton: 'Invertir',
    );

    if (!ok || !mounted) return;

    final r = await ejecutar(
      'invertir',
      () => ApiService.post(
        '/mascotas/${m['id']}/invertir',
        subirNivel ? {'subir_nivel': true} : {'cantidad': monto},
      ),
    );

    if (r == null) return;
    cantidadController.clear();

    if (entero(r['niveles_subidos']) > 0) {
      mascotaKey.currentState?.reaccionar(ExpresionMascota.sorpresa);
      mascotaKey.currentState?.decir('¡Subí de nivel! Gracias 💜');
    } else {
      mascotaKey.currentState?.reaccionar(ExpresionMascota.feliz);
    }
  }

  Future<void> recuperar(Map<String, dynamic> m) async {
    final gratis = estado?['recuperacion_gratis'] == true;
    final costo = entero(estado?['costo_recuperar']);
    final invertida = entero(m['exp_invertida_total']);

    if (invertida <= 0) {
      avisar('${m['nombre']} no tiene XP invertida que recuperar.', error: true);
      return;
    }

    final ok = await confirmar(
      '¿Recuperar la XP de ${m['nombre']}?',
      'Te regresa ${Juego.miles(invertida)} XP para que la vuelvas a invertir (con los precios nuevos). '
          '${m['nombre']} vuelve a nivel 0.\n\n'
          '${gratis ? 'Esta vez es GRATIS (solo una vez).' : 'Cuesta $costo monedas.'}',
      boton: 'Recuperar',
    );

    if (!ok || !mounted) return;

    await ejecutar('recuperar', () => ApiService.post('/mascotas/${m['id']}/recuperar'));
  }

  Future<void> cambiarPosicion(Map<String, dynamic> m, int? posicion) async {
    await ejecutar(
      'posicion',
      () => ApiService.put('/mascotas/${m['id']}/posicion', {'posicion': posicion}),
    );
  }

  Future<void> equipar(Map<String, dynamic> m, String item) async {
    final r = await ejecutar('equipar', () => ApiService.put('/mascotas/${m['id']}/equipar', {'item': item}));
    if (r != null) mascotaKey.currentState?.reaccionar(ExpresionMascota.feliz);
  }

  Future<void> desequipar(Map<String, dynamic> m, String item) async {
    await ejecutar('equipar', () => ApiService.put('/mascotas/${m['id']}/desequipar', {'item': item}));
  }

  Future<void> comprar(Map<String, dynamic> objeto) async {
    final ok = await confirmar(
      '¿Comprar ${objeto['nombre']}?',
      'Cuesta ${objeto['precio']} monedas. Cada objeto se compra una sola vez.',
      boton: 'Comprar',
    );

    if (!ok || !mounted) return;

    await ejecutar('comprar', () => ApiService.post('/mascotas/tienda/comprar', {'item': objeto['id']}));
  }

  Future<void> cambiarNombre(Map<String, dynamic> m) async {
    final controller = TextEditingController(text: m['nombre']?.toString() ?? '');

    final nuevo = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Nombre', style: TextStyle(fontWeight: FontWeight.w900)),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 60,
          onSubmitted: (v) => Navigator.pop(dialogContext, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Noche.moradoFuerte),
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    // Se libera después de que termine la animación de cierre del diálogo.
    Future.delayed(const Duration(milliseconds: 400), controller.dispose);

    if (nuevo == null || nuevo.isEmpty || !mounted) return;

    await ejecutar('nombre', () => ApiService.put('/mascotas/${m['id']}/nombre', {'nombre': nuevo}));
  }

  Future<int?> girarRuleta() async {
    final r = await ejecutar(
      'ruleta',
      () => ApiService.post('/mascotas/ruleta/girar'),
      mostrarMensaje: false,
    );

    if (r == null || r['premio'] is! Map) return null;

    ultimoPremio = Map<String, dynamic>.from(r['premio']);
    return entero(ultimoPremio?['indice']);
  }

  void alTerminarRuleta(int indice) {
    final premio = ultimoPremio;
    if (premio == null || !mounted) return;

    final esMultiplicador = premio['tipo'] == 'multiplicador';

    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          padding: const EdgeInsets.all(24),
          decoration: Noche.panelDecoracion(radio: 30, borde: const Color(0xFFFACC15)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MascotaAnimada(alto: 130, especie: 'tortuga', expresion: ExpresionMascota.feliz),
              const SizedBox(height: 10),
              Text(
                esMultiplicador ? '¡Multiplicador x2!' : '¡Ganaste ${premio['nombre']}!',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text(
                esMultiplicador
                    ? 'Úsalo en una misión pendiente (menú ⋯ → Usar x2) para ganar el doble de XP.'
                    : 'La XP ya se sumó a tu cuenta.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Noche.textoSuave, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 18),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Noche.moradoFuerte),
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('¡Genial!', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // INTERFAZ
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: Noche.fondo,
        body: Stack(
          children: [
            const Positioned.fill(child: NocheFondo()),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Column(
                  children: [
                    EncabezadoNoche(
                      titulo: 'Mascotas',
                      subtitulo: 'Tu equipo, la estancia, la tienda y la ruleta',
                      icono: Icons.pets,
                      acciones: [
                        BotonRedondoNoche(
                          icono: Icons.refresh,
                          tooltip: 'Recargar',
                          cargando: cargando,
                          onTap: cargar,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (estado != null) buildRecursos(),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1B1550).withOpacity(0.8),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Noche.borde.withOpacity(0.5)),
                      ),
                      child: TabBar(
                        dividerColor: Colors.transparent,
                        indicatorSize: TabBarIndicatorSize.tab,
                        indicator: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)]),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        labelColor: Colors.white,
                        unselectedLabelColor: Noche.textoSuave,
                        labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                        tabs: const [
                          Tab(icon: Icon(Icons.groups_rounded, size: 20), text: 'Equipo'),
                          Tab(icon: Icon(Icons.cottage_rounded, size: 20), text: 'Estancia'),
                          Tab(icon: Icon(Icons.storefront_rounded, size: 20), text: 'Tienda'),
                          Tab(icon: Icon(Icons.casino_rounded, size: 20), text: 'Ruleta'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: cargando && estado == null
                          ? const Center(child: CircularProgressIndicator(color: Colors.white))
                          : estado == null
                              ? Center(
                                  child: BotonNoche(texto: 'Reintentar', icono: Icons.refresh, onTap: cargar),
                                )
                              : TabBarView(
                                  children: [
                                    buildTabEquipo(),
                                    buildTabEstancia(),
                                    buildTabTienda(),
                                    buildTabRuleta(),
                                  ],
                                ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget chipRecurso({Widget? imagen, IconData? icono, Color? color, required String texto, String? tooltip}) {
    final hijo = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1550).withOpacity(0.85),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: (color ?? Noche.lila).withOpacity(0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (imagen != null) SizedBox(width: 22, height: 22, child: imagen),
          if (icono != null) Icon(icono, size: 18, color: color ?? Noche.lila),
          const SizedBox(width: 6),
          Text(texto, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
        ],
      ),
    );

    return tooltip == null ? hijo : Tooltip(message: tooltip, child: hijo);
  }

  Widget buildRecursos() {
    final bonos = mapa('bonos');
    final detalle = bonos['detalle'];
    final extra = entero(bonos['extra_fijo']);

    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          chipRecurso(
            imagen: Image.asset(Juego.moneda),
            color: const Color(0xFFFACC15),
            texto: '${entero(estado?['monedas'])} monedas',
            tooltip: 'Ganas 1 moneda por cada misión o vida diaria completada, y 2 más con la meta de misiones (cada 15)',
          ),
          chipRecurso(
            icono: Icons.bolt_rounded,
            color: Noche.verde,
            texto: '${Juego.miles(entero(estado?['saldo_exp']))} XP para mascotas',
            tooltip: 'Tu XP total menos lo que ya invertiste en mascotas',
          ),
          chipRecurso(
            icono: Icons.trending_up_rounded,
            color: Noche.cian,
            texto: '+${entero(bonos['porcentaje_total'])}%${extra > 0 ? ' +$extra XP' : ''} por misión',
            tooltip: (detalle is List && detalle.isNotEmpty)
                ? detalle.join('\n')
                : 'Sube de nivel a tu equipo y equípales objetos',
          ),
          if (entero(estado?['multiplicadores']) > 0)
            chipRecurso(
              icono: Icons.close_rounded,
              color: const Color(0xFFF472B6),
              texto: 'x2 × ${entero(estado?['multiplicadores'])}',
              tooltip: 'Multiplicadores de la ruleta. Úsalos desde el menú ⋯ de una misión.',
            ),
          if (estado?['recuperacion_gratis'] == true)
            chipRecurso(
              icono: Icons.card_giftcard_rounded,
              color: const Color(0xFF38BDF8),
              texto: '1 recuperación gratis',
              tooltip: 'Puedes recuperar la XP de una mascota sin pagar monedas (solo una vez).',
            ),
        ],
      ),
    );
  }

  // ---------------- Equipo ----------------

  Widget buildTabEquipo() {
    final m = seleccionada;

    return LayoutBuilder(
      builder: (context, constraints) {
        final ancho = constraints.maxWidth;
        final escritorio = ancho >= 900;

        return RefreshIndicator(
          onRefresh: cargar,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 30),
            children: [
              buildEquipo(ancho),
              const SizedBox(height: 14),
              if (m != null)
                escritorio
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 5, child: buildEscenario(m, alto: 230)),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 6,
                            child: Column(
                              children: [
                                buildNivel(m),
                                const SizedBox(height: 14),
                                buildObjetosMascota(m),
                                const SizedBox(height: 14),
                                buildInvertir(m),
                              ],
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          buildEscenario(m, alto: 190),
                          const SizedBox(height: 14),
                          buildNivel(m),
                          const SizedBox(height: 14),
                          buildObjetosMascota(m),
                          const SizedBox(height: 14),
                          buildInvertir(m),
                        ],
                      ),
              const SizedBox(height: 14),
              buildCostos(),
            ],
          ),
        );
      },
    );
  }

  Widget buildEquipo(double ancho) {
    final columnas = ancho >= 620 ? 3 : 1;
    const espacio = 10.0;
    final anchoCelda = ((ancho - espacio * (columnas - 1)) / columnas).floorToDouble();

    return Wrap(
      spacing: espacio,
      runSpacing: espacio,
      children: [1, 2, 3].map((p) {
        final m = mascotaEnPosicion(p);
        return SizedBox(width: anchoCelda, child: buildCeldaEquipo(p, m, compacta: columnas == 1));
      }).toList(),
    );
  }

  Widget buildCeldaEquipo(int posicion, Map<String, dynamic>? m, {required bool compacta}) {
    final activa = m != null && entero(m['id']) == entero(seleccionada?['id']);
    final etiqueta = posicion == 1 ? 'Posición 1 · Líder' : 'Posición $posicion';
    final colorPos = posicion == 1 ? const Color(0xFFFACC15) : Noche.lila;

    Widget contenido;

    if (m == null) {
      contenido = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.add_circle_outline_rounded, color: Noche.lila.withOpacity(0.8), size: 34),
          const SizedBox(height: 6),
          const Text('Lugar libre', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
          const Text(
            'Trae una mascota desde la estancia',
            textAlign: TextAlign.center,
            style: TextStyle(color: Noche.textoSuave, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      );
    } else {
      final datos = Column(
        crossAxisAlignment: compacta ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${m['nombre']}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
          ),
          Text(
            '${Juego.nombreEspecie(m['especie']?.toString())} · Nv ${m['nivel']} · +${m['bono_porcentaje']}% XP',
            textAlign: compacta ? TextAlign.start : TextAlign.center,
            style: const TextStyle(color: Noche.textoSuave, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      );

      final mascotaWidget = MascotaAnimada(
        alto: compacta ? 80 : 110,
        especie: m['especie']?.toString() ?? 'lobo',
        objetos: objetosDe(m),
        dormida: m['estado'] == 'dormida',
      );

      contenido = compacta
          ? Row(
              children: [
                mascotaWidget,
                const SizedBox(width: 10),
                Expanded(child: datos),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [mascotaWidget, const SizedBox(height: 6), datos],
            );
    }

    return Builder(
      builder: (tabContext) => GestureDetector(
        onTap: m == null
            ? () => DefaultTabController.of(tabContext).animateTo(1)
            : () => setState(() => seleccionadaId = entero(m['id'])),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(12),
          constraints: BoxConstraints(minHeight: compacta ? 0 : 200),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                (posicion == 1 ? const Color(0xFFFACC15) : Noche.morado).withOpacity(activa ? 0.35 : 0.16),
                const Color(0xFF1C1650).withOpacity(0.9),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: activa ? Colors.white : colorPos.withOpacity(0.7),
              width: activa ? 2.2 : 1.3,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    posicion == 1 ? Icons.workspace_premium_rounded : Icons.pets,
                    size: 16,
                    color: colorPos,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    etiqueta,
                    style: TextStyle(color: colorPos, fontSize: 12, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Center(child: contenido),
            ],
          ),
        ),
      ),
    );
  }

  String textoEstado(String estado) {
    switch (estado) {
      case 'dormida':
        return 'Está dormida 💤';
      case 'aburrida':
        return 'Se siente aburrida, ¡juega con ella!';
      case 'tranquila':
        return 'Está tranquila';
      default:
        return '¡Está feliz!';
    }
  }

  Widget buildEscenario(Map<String, dynamic> m, {required double alto}) {
    final animo = entero(m['animo']);
    final estadoTexto = m['estado']?.toString() ?? 'feliz';
    final especie = m['especie']?.toString() ?? 'lobo';
    final posicion = m['posicion'] == null ? null : entero(m['posicion']);

    return PanelNoche(
      radio: 28,
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Container(
                width: alto * 1.1,
                height: alto * 0.16,
                margin: const EdgeInsets.only(bottom: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B3470),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(bottom: alto * 0.07, top: 30),
                child: MascotaAnimada(
                  // La key cambia con la mascota para que no se mezclen sus frases.
                  key: mascotaKey,
                  alto: alto,
                  especie: especie,
                  objetos: objetosDe(m),
                  mostrarSombra: false,
                  dormida: estadoTexto == 'dormida' || esHoraDeDormir(),
                  hablar: true,
                  frasesExtra: () => [
                    '¡Gracias por cuidarme! 💜',
                    'Cada nivel mío te da +1% de XP 🐾',
                    if (especie == 'tortuga') '¿Ya giraste la ruleta hoy? 🎡',
                    if (animo < 50) 'Me siento un poco aburrida... ¿jugamos?',
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  '${m['nombre']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
                ),
              ),
              IconButton(
                tooltip: 'Cambiar nombre',
                onPressed: () => cambiarNombre(m),
                icon: const Icon(Icons.edit_rounded, color: Noche.lila, size: 20),
              ),
            ],
          ),
          Text(
            textoEstado(estadoTexto),
            style: const TextStyle(color: Noche.textoSuave, fontWeight: FontWeight.w700),
          ),
          if (m['habilidad'] != null) ...[
            const SizedBox(height: 6),
            Text(
              '${m['habilidad']}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.favorite_rounded, color: Color(0xFFFB7185), size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: animo / 100,
                    minHeight: 10,
                    backgroundColor: Colors.white.withOpacity(0.12),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFFB7185)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text('$animo%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
            ],
          ),
          if (mensaje != null) ...[
            const SizedBox(height: 8),
            Text(
              mensaje!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFFDE68A), fontWeight: FontWeight.w800),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              botonAccion(m, 'acariciar', 'Acariciar', Icons.back_hand_rounded, const Color(0xFFF472B6)),
              botonAccion(m, 'jugar', 'Jugar', Icons.sports_baseball_rounded, const Color(0xFF38BDF8)),
              botonAccion(m, 'premio', 'Premio', Icons.cookie_rounded, const Color(0xFFF59E0B)),
              botonAccion(m, 'explorar', 'Explorar', Icons.forest_rounded, const Color(0xFF34D399)),
            ],
          ),
          const SizedBox(height: 14),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Lugar en tu equipo',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in [1, 2, 3])
                  ChoiceChip(
                    label: Text(p == 1 ? '1 · Líder' : 'Posición $p'),
                    selected: posicion == p,
                    onSelected: accionEnCurso == null && posicion != p ? (_) => cambiarPosicion(m, p) : null,
                  ),
                ChoiceChip(
                  avatar: const Icon(Icons.cottage_rounded, size: 16),
                  label: const Text('Estancia'),
                  selected: posicion == null,
                  onSelected: accionEnCurso == null && posicion != null ? (_) => cambiarPosicion(m, null) : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget botonAccion(Map<String, dynamic> m, String id, String texto, IconData icono, Color color) {
    final cargandoEste = accionEnCurso == id;

    return SizedBox(
      width: 118,
      child: FilledButton.icon(
        onPressed: accionEnCurso == null ? () => interactuar(m, id) : null,
        style: FilledButton.styleFrom(
          backgroundColor: color.withOpacity(0.9),
          disabledBackgroundColor: color.withOpacity(0.4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        icon: cargandoEste
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Icon(icono, color: Colors.white, size: 18),
        label: Text(texto, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
      ),
    );
  }

  Widget buildNivel(Map<String, dynamic> m) {
    final nivel = entero(m['nivel']);
    final progreso = entero(m['exp_progreso']);
    final costo = entero(m['costo_siguiente_nivel']);
    final falta = entero(m['falta_siguiente_nivel']);
    final enEquipo = m['posicion'] != null;

    return PanelNoche(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.star_rounded, color: Color(0xFFFACC15), size: 28),
              const SizedBox(width: 6),
              Text(
                'Nivel $nivel',
                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Noche.verde.withOpacity(enEquipo ? 0.18 : 0.06),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Noche.verde.withOpacity(enEquipo ? 0.7 : 0.3)),
                ),
                child: Text(
                  '+$nivel% XP',
                  style: TextStyle(
                    color: enEquipo ? Noche.verde : Noche.textoTenue,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          BarraGradiente(valor: costo == 0 ? 0.0 : progreso / costo, alto: 14),
          const SizedBox(height: 8),
          Text(
            '${Juego.miles(progreso)} / ${Juego.miles(costo)} XP · faltan ${Juego.miles(falta)} para el nivel ${nivel + 1}',
            style: const TextStyle(color: Noche.textoSuave, fontSize: 13, fontWeight: FontWeight.w700),
          ),
          if (!enEquipo) ...[
            const SizedBox(height: 6),
            const Text(
              'Está en la estancia: su bono no cuenta hasta que la pongas en tu equipo.',
              style: TextStyle(color: Color(0xFFFDA4AF), fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ],
        ],
      ),
    );
  }

  Widget buildObjetosMascota(Map<String, dynamic> m) {
    final puestos = objetosDe(m);
    final maxApi = entero(estado?['max_objetos_por_mascota']);
    final maximo = maxApi <= 0 ? 2 : maxApi;
    final comprados = objetos.where((o) => o['comprado'] == true).toList();
    final disponibles = comprados.where((o) => !puestos.contains('${o['id']}')).toList();

    String? duenoDe(Map<String, dynamic> o) {
      final id = o['mascota_id'];
      if (id == null) return null;
      for (final x in mascotas) {
        if (entero(x['id']) == entero(id)) return '${x['nombre']}';
      }
      return null;
    }

    return PanelNoche(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.backpack_rounded, color: Color(0xFFFACC15)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Objetos (${puestos.length}/$maximo)',
                  style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(maximo, (i) {
              final item = i < puestos.length ? puestos[i] : null;

              return Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: i < maximo - 1 ? 10 : 0),
                  height: 96,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(item == null ? 0.04 : 0.10),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: item == null ? Noche.borde.withOpacity(0.5) : const Color(0xFFFACC15),
                      width: item == null ? 1 : 1.6,
                    ),
                  ),
                  child: item == null
                      ? const Center(
                          child: Text(
                            'Espacio libre',
                            style: TextStyle(color: Noche.textoTenue, fontWeight: FontWeight.w800),
                          ),
                        )
                      : Stack(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
                              child: Center(child: Image.asset(Juego.imagenObjeto(item))),
                            ),
                            Positioned(
                              left: 4,
                              right: 4,
                              bottom: 6,
                              child: Text(
                                Juego.nombreObjeto(item),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800),
                              ),
                            ),
                            Positioned(
                              top: 0,
                              right: 0,
                              child: IconButton(
                                tooltip: 'Quitar',
                                visualDensity: VisualDensity.compact,
                                onPressed: accionEnCurso == null ? () => desequipar(m, item) : null,
                                icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 18),
                              ),
                            ),
                          ],
                        ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          if (comprados.isEmpty)
            const Text(
              'Aún no tienes objetos. Cómpralos en la Tienda con las monedas que ganas al completar misiones.',
              style: TextStyle(color: Noche.textoSuave, fontSize: 12.5, fontWeight: FontWeight.w700),
            )
          else if (disponibles.isNotEmpty) ...[
            const Text(
              'Toca un objeto para ponérselo:',
              style: TextStyle(color: Noche.textoSuave, fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: disponibles.map((o) {
                final dueno = duenoDe(o);

                return ActionChip(
                  avatar: Image.asset(Juego.imagenObjeto('${o['id']}')),
                  label: Text(dueno == null ? '${o['nombre']}' : '${o['nombre']} (lo trae $dueno)'),
                  onPressed: accionEnCurso == null
                      ? () {
                          if (puestos.length >= maximo) {
                            avisar('${m['nombre']} ya tiene $maximo objetos. Quítale uno primero.', error: true);
                            return;
                          }
                          equipar(m, '${o['id']}');
                        }
                      : null,
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 10),
          const Text(
            'Pañuelo y collar solo funcionan en la mascota de la posición 1. La pelota funciona en cualquier mascota del equipo.',
            style: TextStyle(color: Noche.textoTenue, fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget buildInvertir(Map<String, dynamic> m) {
    final saldo = entero(estado?['saldo_exp']);
    final falta = entero(m['falta_siguiente_nivel']);
    final alcanza = saldo >= falta && falta > 0;
    final gratis = estado?['recuperacion_gratis'] == true;
    final costoRecuperar = entero(estado?['costo_recuperar']);
    final invertida = entero(m['exp_invertida_total']);

    final bordeCampo = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Noche.borde.withOpacity(0.6)),
    );

    return PanelNoche(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.bolt_rounded, color: Color(0xFFFACC15)),
              SizedBox(width: 6),
              Text(
                'Dale tu experiencia',
                style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Disponible: ${Juego.miles(saldo)} XP',
            style: const TextStyle(color: Noche.verde, fontSize: 20, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: BotonNoche(
              texto: alcanza
                  ? 'Subir al nivel ${entero(m['nivel']) + 1} (${Juego.miles(falta)} XP)'
                  : 'Te faltan ${Juego.miles(falta - saldo)} XP para subirla',
              icono: Icons.arrow_upward_rounded,
              expandido: true,
              onTap: alcanza && accionEnCurso == null ? () => invertir(m, subirNivel: true) : null,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: cantidadController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                  decoration: InputDecoration(
                    hintText: 'Otra cantidad de XP',
                    hintStyle: const TextStyle(color: Noche.textoTenue),
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFF1B1550).withOpacity(0.7),
                    border: bordeCampo,
                    enabledBorder: bordeCampo,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: accionEnCurso == null
                    ? () => invertir(m, cantidad: int.tryParse(cantidadController.text.trim()))
                    : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Noche.lila),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Invertir', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: Colors.white.withOpacity(0.12)),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.replay_rounded, color: Color(0xFF38BDF8)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Recuperar XP',
                      style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
                    ),
                    Text(
                      invertida > 0
                          ? 'Te regresa ${Juego.miles(invertida)} XP invertida y la mascota vuelve a nivel 0.'
                          : 'Esta mascota no tiene XP invertida.',
                      style: const TextStyle(color: Noche.textoSuave, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: invertida > 0 && accionEnCurso == null ? () => recuperar(m) : null,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0284C7),
                  disabledBackgroundColor: Colors.white.withOpacity(0.12),
                  shape: const StadiumBorder(),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!gratis) ...[
                      SizedBox(width: 18, height: 18, child: Image.asset(Juego.moneda)),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      gratis ? 'Gratis (1 vez)' : '$costoRecuperar',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildCostos() {
    int costo(int nivel) => 7500 + 2500 * (nivel ~/ 20);

    return PanelNoche(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Costo por nivel (todas las mascotas)',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          const Text(
            'Cada 20 niveles el costo sube 2,500 XP. Cada nivel de una mascota en tu equipo te da +1% de XP.',
            style: TextStyle(color: Noche.textoTenue, fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          for (final desde in [0, 20, 40, 60])
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Niveles $desde a ${desde + 19}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Text(
                    '${Juego.miles(costo(desde))} XP c/u',
                    style: const TextStyle(color: Color(0xFFFDE68A), fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ---------------- Estancia ----------------

  Widget buildTabEstancia() {
    final enEstancia = mascotas.where((m) => m['posicion'] == null).toList();

    return RefreshIndicator(
      onRefresh: cargar,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(Juego.estancia, fit: BoxFit.cover),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black.withOpacity(0.45)],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 8,
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        ...enEstancia.map((m) {
                          return GestureDetector(
                            onTap: () => elegirLugar(m),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                MascotaAnimada(
                                  alto: 90,
                                  especie: m['especie']?.toString() ?? 'lobo',
                                  objetos: objetosDe(m),
                                  dormida: m['estado'] == 'dormida',
                                ),
                                etiquetaEstancia('${m['nombre']} · Nv ${m['nivel']}'),
                              ],
                            ),
                          );
                        }),
                        ...bloqueadas.map((b) {
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  ColorFiltered(
                                    colorFilter: const ColorFilter.mode(Color(0xFF1E1B4B), BlendMode.srcATop),
                                    child: Image.asset(Juego.imagenMascota(b['especie']?.toString()), height: 80),
                                  ),
                                  const Icon(Icons.lock_rounded, color: Colors.white, size: 28),
                                ],
                              ),
                              etiquetaEstancia(
                                'Llega en ${Juego.cuentaRegresiva(segundosRestantes(b['segundos_restantes']))}',
                              ),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const TarjetaInfoNoche(
            icono: Icons.cottage_rounded,
            color: Color(0xFF16A34A),
            titulo: 'La estancia',
            texto: 'Aquí descansan las mascotas que no van contigo. No dan bono hasta que las pongas en tu equipo '
                '(máximo 3). Toca una para llevarla.',
          ),
          const SizedBox(height: 14),
          if (enEstancia.isEmpty && bloqueadas.isEmpty)
            const Center(
              child: Text(
                'Todas tus mascotas están en tu equipo.',
                style: TextStyle(color: Noche.textoSuave, fontWeight: FontWeight.w800),
              ),
            ),
          ...enEstancia.map((m) => buildTarjetaEstancia(m)),
          ...bloqueadas.map((b) => buildTarjetaBloqueada(b)),
        ],
      ),
    );
  }

  Widget etiquetaEstancia(String texto) {
    return Container(
      margin: const EdgeInsets.only(top: 2),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.55),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget buildTarjetaEstancia(Map<String, dynamic> m) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PanelNoche(
        child: Row(
          children: [
            MascotaAnimada(
              alto: 70,
              especie: m['especie']?.toString() ?? 'lobo',
              objetos: objetosDe(m),
              dormida: m['estado'] == 'dormida',
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${m['nombre']}',
                    style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                  Text(
                    '${Juego.nombreEspecie(m['especie']?.toString())} · Nivel ${m['nivel']}',
                    style: const TextStyle(color: Noche.textoSuave, fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            BotonNoche(
              texto: 'Llevar',
              icono: Icons.group_add_rounded,
              onTap: accionEnCurso == null ? () => elegirLugar(m) : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget buildTarjetaBloqueada(Map<String, dynamic> b) {
    final segundos = segundosRestantes(b['segundos_restantes']);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PanelNoche(
        borde: const Color(0xFF16A34A),
        child: Row(
          children: [
            ColorFiltered(
              colorFilter: const ColorFilter.mode(Color(0xAA1E1B4B), BlendMode.srcATop),
              child: Image.asset(Juego.imagenMascota(b['especie']?.toString()), height: 80),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${b['nombre']} · bloqueada',
                    style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${b['habilidad'] ?? ''}',
                    style: const TextStyle(color: Noche.textoSuave, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, color: Color(0xFFFACC15), size: 18),
                      const SizedBox(width: 6),
                      Text(
                        segundos > 0 ? Juego.cuentaRegresiva(segundos) : '¡Ya llegó! Recarga',
                        style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (segundos == 0)
              BotonRedondoNoche(icono: Icons.refresh, tooltip: 'Recargar', onTap: cargar),
          ],
        ),
      ),
    );
  }

  Future<void> elegirLugar(Map<String, dynamic> m) async {
    final posicion = await showDialog<int>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('¿Dónde va ${m['nombre']}?', style: const TextStyle(fontWeight: FontWeight.w900)),
        children: [1, 2, 3].map((p) {
          final ocupada = mascotaEnPosicion(p);

          return SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, p),
            child: ListTile(
              leading: Icon(p == 1 ? Icons.workspace_premium_rounded : Icons.pets),
              title: Text(p == 1 ? 'Posición 1 (líder)' : 'Posición $p'),
              subtitle: Text(ocupada == null ? 'Libre' : 'Cambia de lugar con ${ocupada['nombre']}'),
            ),
          );
        }).toList(),
      ),
    );

    if (posicion == null || !mounted) return;

    await cambiarPosicion(m, posicion);
    if (mounted) setState(() => seleccionadaId = entero(m['id']));
  }

  // ---------------- Tienda ----------------

  Widget buildTabTienda() {
    final tienda = mapa('tienda');
    final abierta = tienda['abierta'] == true;
    final monedas = entero(estado?['monedas']);
    final segundos = segundosRestantes(tienda['segundos_restantes']);

    return RefreshIndicator(
      onRefresh: cargar,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          PanelNoche(
            borde: const Color(0xFFFACC15),
            child: Row(
              children: [
                SizedBox(width: 64, height: 64, child: Image.asset(Juego.moneda)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$monedas monedas',
                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
                      ),
                      const Text(
                        'Ganas 1 moneda por misión o vida diaria, y +2 cada 15 misiones (meta de misiones).',
                        style: TextStyle(color: Noche.textoSuave, fontWeight: FontWeight.w700),
                      ),
                      if (!abierta) ...[
                        const SizedBox(height: 6),
                        Text(
                          segundos > 0 ? 'La tienda abre en ${Juego.cuentaRegresiva(segundos)}' : '¡Ya abrió! Recarga',
                          style: const TextStyle(color: Color(0xFFFDE68A), fontWeight: FontWeight.w900),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!abierta && segundos == 0)
                  BotonRedondoNoche(icono: Icons.refresh, tooltip: 'Recargar', onTap: cargar),
              ],
            ),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final columnas = constraints.maxWidth >= 820 ? 3 : (constraints.maxWidth >= 520 ? 2 : 1);
              const espacio = 12.0;
              final ancho = ((constraints.maxWidth - espacio * (columnas - 1)) / columnas).floorToDouble();

              return Wrap(
                spacing: espacio,
                runSpacing: espacio,
                children: objetos.map((o) {
                  return SizedBox(width: ancho, child: buildArticulo(o, abierta, monedas));
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget buildArticulo(Map<String, dynamic> o, bool abierta, int monedas) {
    final comprado = o['comprado'] == true;
    final precio = entero(o['precio']);
    String? dueno;

    for (final m in mascotas) {
      if (o['mascota_id'] != null && entero(m['id']) == entero(o['mascota_id'])) dueno = '${m['nombre']}';
    }

    String textoBoton;
    VoidCallback? accion;

    if (comprado) {
      textoBoton = dueno == null ? 'Comprado' : 'Lo trae $dueno';
    } else if (!abierta) {
      textoBoton = 'Abre el 20 de diciembre';
    } else if (monedas < precio) {
      textoBoton = 'Te faltan ${precio - monedas} monedas';
    } else {
      textoBoton = 'Comprar';
      accion = accionEnCurso == null ? () => comprar(o) : null;
    }

    return PanelNoche(
      child: Column(
        children: [
          SizedBox(height: 120, child: Image.asset(Juego.imagenObjeto('${o['id']}'))),
          const SizedBox(height: 10),
          Text(
            '${o['nombre']}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            '${o['descripcion']}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Noche.textoSuave, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.3),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(width: 24, height: 24, child: Image.asset(Juego.moneda)),
              const SizedBox(width: 6),
              Text(
                '$precio',
                style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 18, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: BotonNoche(
              texto: textoBoton,
              icono: comprado ? Icons.check_circle_rounded : Icons.shopping_bag_rounded,
              color: comprado ? const Color(0xFF16A34A) : null,
              expandido: true,
              onTap: accion,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- Ruleta ----------------

  Widget buildTabRuleta() {
    final ruleta = mapa('ruleta');
    final premios = lista(ruleta['premios']);
    final disponible = ruleta['disponible'] == true;
    final restantes = entero(ruleta['giros_restantes']);
    final segundos = segundosRestantes(ruleta['segundos_para_desbloqueo']);
    final tortugas = mascotas.where((m) => m['especie'] == 'tortuga').toList();
    final tortuga = tortugas.isEmpty ? null : tortugas.first;
    final nivel = entero(ruleta['nivel_tortuga']);

    String textoBoton;
    if (!disponible) {
      textoBoton = 'Bloqueada';
    } else if (restantes > 0) {
      textoBoton = 'Girar ($restantes ${restantes == 1 ? 'giro' : 'giros'} hoy)';
    } else {
      textoBoton = 'Vuelve mañana';
    }

    return RefreshIndicator(
      onRefresh: cargar,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          PanelNoche(
            borde: const Color(0xFF16A34A),
            child: Row(
              children: [
                MascotaAnimada(
                  alto: 90,
                  especie: 'tortuga',
                  expresion: disponible ? null : ExpresionMascota.dormida,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ruleta de la tortuga',
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
                      ),
                      Text(
                        disponible
                            ? 'Nivel de la tortuga: $nivel · ${entero(ruleta['giros_por_dia'])} giro(s) al día'
                            : (ruleta['motivo']?.toString() ?? 'No disponible'),
                        style: const TextStyle(color: Noche.textoSuave, fontWeight: FontWeight.w700),
                      ),
                      if (segundos > 0)
                        Text(
                          'Faltan ${Juego.cuentaRegresiva(segundos)}',
                          style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 16, fontWeight: FontWeight.w900),
                        ),
                      if (!disponible && tortuga != null && tortuga['posicion'] == null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: BotonNoche(
                            texto: 'Llevar a la tortuga al equipo',
                            icono: Icons.group_add_rounded,
                            onTap: accionEnCurso == null ? () => elegirLugar(tortuga) : null,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (premios.isNotEmpty)
            LayoutBuilder(
              builder: (context, constraints) {
                final tamano = constraints.maxWidth < 340 ? constraints.maxWidth - 20 : 300.0;

                return Center(
                  child: RuletaMascota(
                    premios: premios,
                    tamano: tamano,
                    puedeGirar: disponible && restantes > 0 && accionEnCurso == null,
                    textoBoton: textoBoton,
                    onGirar: girarRuleta,
                    onTermino: alTerminarRuleta,
                  ),
                );
              },
            ),
          const SizedBox(height: 18),
          PanelNoche(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Probabilidades a tu nivel',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Mejoran al subir de nivel a la tortuga. El x2 aparece desde el nivel 5 y al nivel 50 tienes 2 giros diarios.',
                  style: TextStyle(color: Noche.textoTenue, fontSize: 12, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                ...premios.map((p) {
                  final prob = (p['probabilidad'] is num) ? (p['probabilidad'] as num).toDouble() : 0.0;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 110,
                          child: Text(
                            '${p['nombre']}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                          ),
                        ),
                        Expanded(child: BarraGradiente(valor: prob / 100, alto: 10)),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 64,
                          child: Text(
                            '${prob.toStringAsFixed(prob < 1 ? 2 : 1)}%',
                            textAlign: TextAlign.right,
                            style: const TextStyle(color: Color(0xFFFDE68A), fontWeight: FontWeight.w900),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 6),
                Text(
                  'Multiplicadores x2 guardados: ${entero(estado?['multiplicadores'])}',
                  style: const TextStyle(color: Noche.textoSuave, fontSize: 12.5, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
