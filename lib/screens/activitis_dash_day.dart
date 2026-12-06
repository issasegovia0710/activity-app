import 'package:flutter/material.dart';
import '../config/app_themes.dart';
import '../config/night_theme.dart';
import '../widgets/noche_fondo.dart';
import '../widgets/noche_widgets.dart';
import '../services/api_service.dart';

const List<Map<String, dynamic>> prioridadesDay = [
  {
    'id': 1,
    'nombre': 'baja',
    'etiqueta': 'Baja',
  },
  {
    'id': 2,
    'nombre': 'media',
    'etiqueta': 'Media',
  },
  {
    'id': 3,
    'nombre': 'alta',
    'etiqueta': 'Alta',
  },
];

const List<Map<String, dynamic>> sugerenciasMisionesDay = [
  {
    'nombre': 'Tender cama',
    'descripcion': 'Dejar la cama ordenada al iniciar el día.',
    'icono': Icons.bed_outlined,
  },
  {
    'nombre': 'Lavarte los dientes',
    'descripcion': 'Rutina de higiene personal.',
    'icono': Icons.clean_hands_outlined,
  },
  {
    'nombre': 'Lavar trastes',
    'descripcion': 'Limpiar los trastes pendientes.',
    'icono': Icons.local_dining_outlined,
  },
  {
    'nombre': 'Trapear',
    'descripcion': 'Limpiar el piso con trapeador.',
    'icono': Icons.cleaning_services_outlined,
  },
  {
    'nombre': 'Barrer',
    'descripcion': 'Barrer el área asignada.',
    'icono': Icons.house_outlined,
  },
  {
    'nombre': 'Sacar basura',
    'descripcion': 'Retirar la basura del lugar.',
    'icono': Icons.delete_outline,
  },
];

const List<String> diasOrdenDay = [
  'L',
  'M',
  'MI',
  'J',
  'V',
  'S',
  'D',
];

class ActivitisDashDayScreen extends StatefulWidget {
  const ActivitisDashDayScreen({super.key});

  @override
  State<ActivitisDashDayScreen> createState() => _ActivitisDashDayScreenState();
}

class _ActivitisDashDayScreenState extends State<ActivitisDashDayScreen>
    with TickerProviderStateMixin {
  ActivityTheme tema = AppThemes.lunar;

  final TextEditingController nombreController = TextEditingController();
  final TextEditingController descripcionController = TextEditingController();

  List<Map<String, dynamic>> misiones = [];

  Set<String> diasSeleccionados = {
    'L',
    'M',
    'MI',
    'J',
    'V',
  };

  String prioridad = 'media';
  TimeOfDay horaSeleccionada = const TimeOfDay(hour: 8, minute: 0);
  bool activa = true;
  bool argsCargados = false;

  bool mostrarPanelAgregar = false;
  bool cargandoMisiones = false;
  bool guardandoMision = false;
  int? idAccionando;

  late AnimationController introController;
  late AnimationController floatController;

  late Animation<double> fadeAnimation;
  late Animation<double> slideAnimation;
  late Animation<double> floatAnimation;

  @override
  void initState() {
    super.initState();

    introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );

    floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    fadeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(
      CurvedAnimation(
        parent: introController,
        curve: Curves.easeOut,
      ),
    );

    slideAnimation = Tween<double>(
      begin: 34,
      end: 0,
    ).animate(
      CurvedAnimation(
        parent: introController,
        curve: Curves.easeOutBack,
      ),
    );

    floatAnimation = Tween<double>(
      begin: 0,
      end: -8,
    ).animate(
      CurvedAnimation(
        parent: floatController,
        curve: Curves.easeInOut,
      ),
    );

    introController.forward();

    cargarMisionesDiarias();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (argsCargados) return;
    argsCargados = true;

    final argsRaw = ModalRoute.of(context)?.settings.arguments;

    if (argsRaw is Map) {
      final args = Map<String, dynamic>.from(argsRaw);
      final temaDirecto = args['tema'];

      if (temaDirecto is ActivityTheme) {
        tema = AppThemes.lunar;
      } else {
        tema = AppThemes.lunar;
      }
    }
  }

  @override
  void dispose() {
    introController.dispose();
    floatController.dispose();
    nombreController.dispose();
    descripcionController.dispose();
    super.dispose();
  }

  int toInt(dynamic value, int fallback) {
    if (value == null) return fallback;

    if (value is int) return value;

    if (value is double) return value.round();

    return int.tryParse(value.toString()) ?? fallback;
  }

  bool boolDesdeValor(dynamic value, bool fallback) {
    if (value == null) return fallback;

    if (value is bool) return value;

    if (value is int) return value == 1;

    if (value is double) return value.round() == 1;

    final texto = value.toString().trim().toLowerCase();

    if (texto == '1' ||
        texto == 'true' ||
        texto == 'si' ||
        texto == 'sí' ||
        texto == 'activo' ||
        texto == 'activa') {
      return true;
    }

    if (texto == '0' ||
        texto == 'false' ||
        texto == 'no' ||
        texto == 'inactivo' ||
        texto == 'inactiva' ||
        texto == 'pausado' ||
        texto == 'pausada') {
      return false;
    }

    return fallback;
  }

  List<String> ordenarDiasSeleccionados(Set<String> dias) {
    return diasOrdenDay.where((dia) => dias.contains(dia)).toList();
  }

  Set<String> obtenerDiasComoSet(dynamic value) {
    if (value is List) {
      return value
          .map((item) => item.toString().trim().toUpperCase())
          .where((dia) => diasOrdenDay.contains(dia))
          .toSet();
    }

    if (value is String) {
      return value
          .replaceAll('[', '')
          .replaceAll(']', '')
          .replaceAll('"', '')
          .split(',')
          .map((item) => item.trim().toUpperCase())
          .where((dia) => diasOrdenDay.contains(dia))
          .toSet();
    }

    return {};
  }

  Map<String, dynamic> normalizarMision(Map<String, dynamic> item) {
    final dias = obtenerDiasComoSet(item['dias']);

    return {
      'id': item['id'],
      'nombre': item['nombre'] ?? item['name'] ?? 'Misión',
      'descripcion': item['descripcion'] ?? item['description'],
      'dias': diasOrdenDay.where((dia) => dias.contains(dia)).toList(),
      'hora': item['hora'] ?? item['scheduled_time'] ?? '08:00',
      'prioridad': item['prioridad'] ?? item['priority'] ?? 'media',
      'valor_exp': toInt(item['valor_exp'] ?? item['exp_value'], 15),
      'activa': boolDesdeValor(item['activa'] ?? item['is_active'], true),
      'created_at': item['created_at'],
      'updated_at': item['updated_at'],
    };
  }

  Color mezclarConTema(
    Color color,
    double opacity, {
    Color? base,
  }) {
    return Color.alphaBlend(
      color.withOpacity(opacity),
      base ?? tema.tarjeta,
    );
  }

  Color colorPrioridad(String valor) {
    if (valor == 'baja') return tema.exito;
    if (valor == 'media') return tema.aviso;
    if (valor == 'alta') return tema.peligro;

    return tema.textoSuave;
  }

  int expPorPrioridad(String valor) {
    if (valor == 'baja') return 5;
    if (valor == 'media') return 15;
    if (valor == 'alta') return 25;

    return 15;
  }

  String etiquetaDias(Set<String> dias) {
    if (dias.length == 7) {
      return 'Todos los días';
    }

    if (dias.contains('L') &&
        dias.contains('M') &&
        dias.contains('MI') &&
        dias.contains('J') &&
        dias.contains('V') &&
        dias.length == 5) {
      return 'Lunes a viernes';
    }

    if (dias.contains('S') && dias.contains('D') && dias.length == 2) {
      return 'Sábado y domingo';
    }

    return diasOrdenDay.where((dia) => dias.contains(dia)).join(', ');
  }

  String horaTexto(TimeOfDay hora) {
    final h = hora.hour.toString().padLeft(2, '0');
    final m = hora.minute.toString().padLeft(2, '0');

    return '$h:$m';
  }

  void aplicarSugerencia(Map<String, dynamic> sugerencia) {
    nombreController.text = sugerencia['nombre']?.toString() ?? '';
    descripcionController.text = sugerencia['descripcion']?.toString() ?? '';

    setState(() {});
  }

  Future<void> cargarMisionesDiarias() async {
    try {
      if (!mounted) return;

      setState(() {
        cargandoMisiones = true;
      });

      final response = await ApiService.get('/actividades/diarias');

      List<dynamic> raw = [];

      if (response is Map<String, dynamic>) {
        raw = response['actividades'] is List ? response['actividades'] : [];
      }

      final lista = raw
          .whereType<Map>()
          .map((item) => normalizarMision(Map<String, dynamic>.from(item)))
          .toList();

      if (!mounted) return;

      setState(() {
        misiones = lista;
      });
    } catch (error) {
      if (!mounted) return;

      mostrarMensaje(
        titulo: 'Error',
        mensaje: limpiarError(
          error,
          'No se pudieron cargar las misiones diarias.',
        ),
      );
    } finally {
      if (!mounted) return;

      setState(() {
        cargandoMisiones = false;
      });
    }
  }

  Future<void> seleccionarHora() async {
    final nuevaHora = await showTimePicker(
      context: context,
      initialTime: horaSeleccionada,
      barrierDismissible: false,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: tema.primario,
              onPrimary: Colors.white,
              surface: tema.tarjeta,
              onSurface: tema.texto,
            ),
            dialogBackgroundColor: tema.tarjeta,
          ),
          child: child!,
        );
      },
    );

    if (nuevaHora == null) return;

    setState(() {
      horaSeleccionada = nuevaHora;
    });
  }

  void alternarDia(String dia) {
    setState(() {
      if (diasSeleccionados.contains(dia)) {
        diasSeleccionados.remove(dia);
      } else {
        diasSeleccionados.add(dia);
      }
    });
  }

  void seleccionarTodosLosDias() {
    setState(() {
      diasSeleccionados = {
        'L',
        'M',
        'MI',
        'J',
        'V',
        'S',
        'D',
      };
    });
  }

  void seleccionarLunesAViernes() {
    setState(() {
      diasSeleccionados = {
        'L',
        'M',
        'MI',
        'J',
        'V',
      };
    });
  }

  void seleccionarFinSemana() {
    setState(() {
      diasSeleccionados = {
        'S',
        'D',
      };
    });
  }

  void limpiarFormulario() {
    nombreController.clear();
    descripcionController.clear();

    setState(() {
      diasSeleccionados = {
        'L',
        'M',
        'MI',
        'J',
        'V',
      };
      prioridad = 'media';
      horaSeleccionada = const TimeOfDay(hour: 8, minute: 0);
      activa = true;
    });
  }

  void abrirPanelAgregar() {
    setState(() {
      mostrarPanelAgregar = true;
    });
  }

  void cerrarPanelAgregar() {
    limpiarFormulario();

    setState(() {
      mostrarPanelAgregar = false;
    });
  }

  Future<void> guardarMision() async {
    final nombre = nombreController.text.trim();
    final descripcion = descripcionController.text.trim();

    if (nombre.isEmpty) {
      mostrarMensaje(
        titulo: 'Falta nombre',
        mensaje: 'Escribe el nombre de la misión diaria.',
      );
      return;
    }

    if (diasSeleccionados.isEmpty) {
      mostrarMensaje(
        titulo: 'Faltan días',
        mensaje: 'Selecciona al menos un día para repetir la misión.',
      );
      return;
    }

    try {
      setState(() {
        guardandoMision = true;
      });

      final body = {
        'nombre': nombre,
        'descripcion': descripcion.isEmpty ? null : descripcion,
        'dias': ordenarDiasSeleccionados(diasSeleccionados),
        'hora': horaTexto(horaSeleccionada),
        'prioridad': prioridad,
        'valor_exp': expPorPrioridad(prioridad),
        'activa': activa,
      };

      final response = await ApiService.post('/actividades/diarias', body);

      Map<String, dynamic>? actividadCreada;

      if (response is Map<String, dynamic> && response['actividad'] is Map) {
        actividadCreada = normalizarMision(
          Map<String, dynamic>.from(response['actividad']),
        );
      }

      if (!mounted) return;

      setState(() {
        if (actividadCreada != null) {
          misiones.insert(0, actividadCreada);
        }
      });

      limpiarFormulario();

      setState(() {
        mostrarPanelAgregar = false;
      });

      await cargarMisionesDiarias();

      if (!mounted) return;

      mostrarMensaje(
        titulo: 'Misión agregada',
        mensaje: 'La misión diaria se guardó correctamente.',
      );
    } catch (error) {
      if (!mounted) return;

      mostrarMensaje(
        titulo: 'Error',
        mensaje: limpiarError(
          error,
          'No se pudo guardar la misión diaria.',
        ),
      );
    } finally {
      if (!mounted) return;

      setState(() {
        guardandoMision = false;
      });
    }
  }

  Future<void> eliminarMision(Map<String, dynamic> mision) async {
    final id = mision['id'];

    if (id == null) return;

    try {
      setState(() {
        idAccionando = toInt(id, 0);
      });

      await ApiService.delete('/actividades/diarias/$id');

      if (!mounted) return;

      setState(() {
        misiones.removeWhere((item) => item['id'].toString() == id.toString());
      });

      mostrarMensaje(
        titulo: 'Misión eliminada',
        mensaje: 'La misión diaria se eliminó correctamente.',
      );
    } catch (error) {
      if (!mounted) return;

      mostrarMensaje(
        titulo: 'Error',
        mensaje: limpiarError(
          error,
          'No se pudo eliminar la misión diaria.',
        ),
      );
    } finally {
      if (!mounted) return;

      setState(() {
        idAccionando = null;
      });
    }
  }

  Future<void> alternarActiva(Map<String, dynamic> mision) async {
    final id = mision['id'];

    if (id == null) return;

    final activaActual = mision['activa'] == true;
    final activaNueva = !activaActual;

    try {
      setState(() {
        idAccionando = toInt(id, 0);
      });

      final response = await ApiService.put(
        '/actividades/diarias/$id/estado',
        {
          'activa': activaNueva,
        },
      );

      Map<String, dynamic>? actividadActualizada;

      if (response is Map<String, dynamic> && response['actividad'] is Map) {
        actividadActualizada = normalizarMision(
          Map<String, dynamic>.from(response['actividad']),
        );
      }

      if (!mounted) return;

      setState(() {
        final index = misiones.indexWhere(
          (item) => item['id'].toString() == id.toString(),
        );

        if (index == -1) return;

        misiones[index] = actividadActualizada ??
            {
              ...misiones[index],
              'activa': activaNueva,
            };
      });
    } catch (error) {
      if (!mounted) return;

      mostrarMensaje(
        titulo: 'Error',
        mensaje: limpiarError(
          error,
          'No se pudo cambiar el estado de la misión diaria.',
        ),
      );
    } finally {
      if (!mounted) return;

      setState(() {
        idAccionando = null;
      });
    }
  }

  String limpiarError(Object error, String fallback) {
    String mensaje = error.toString();

    if (mensaje.startsWith('Exception: ')) {
      mensaje = mensaje.replaceFirst('Exception: ', '');
    }

    if (mensaje.trim().isEmpty) {
      return fallback;
    }

    return mensaje;
  }

  void mostrarMensaje({
    required String titulo,
    required String mensaje,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: tema.tarjeta,
          title: Text(
            titulo,
            style: TextStyle(
              color: tema.texto,
              fontWeight: FontWeight.w900,
            ),
          ),
          content: Text(
            mensaje,
            style: TextStyle(
              color: tema.textoSuave,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text(
                'Aceptar',
                style: TextStyle(
                  color: tema.primario,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> confirmarEliminar(Map<String, dynamic> mision) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: tema.tarjeta,
          title: Text(
            'Eliminar misión',
            style: TextStyle(
              color: tema.texto,
              fontWeight: FontWeight.w900,
            ),
          ),
          content: Text(
            '¿Seguro que quieres eliminar "${mision['nombre'] ?? 'esta misión'}"?',
            style: TextStyle(
              color: tema.textoSuave,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text(
                'Cancelar',
                style: TextStyle(
                  color: tema.textoSuave,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                eliminarMision(mision);
              },
              style: FilledButton.styleFrom(
                backgroundColor: tema.peligro,
              ),
              child: const Text(
                'Eliminar',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Noche.fondo,
      body: SafeArea(
        child: Stack(
          children: [
            buildBackground(size),
            AnimatedBuilder(
              animation: introController,
              builder: (context, child) {
                return Opacity(
                  opacity: fadeAnimation.value,
                  child: Transform.translate(
                    offset: Offset(0, slideAnimation.value),
                    child: child,
                  ),
                );
              },
              child: buildContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildBackground(Size size) {
    return const Positioned.fill(child: NocheFondo());
  }

  Widget buildContent() {
    return RefreshIndicator(
      onRefresh: cargarMisionesDiarias,
      color: tema.primario,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          buildHeader(),
          const SizedBox(height: 14),
          buildIntroCard(),
          const SizedBox(height: 14),
          buildActionsCard(),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOut,
            child: mostrarPanelAgregar
                ? Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: buildFormCard(),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: 14),
          buildMissionsList(),
        ],
      ),
    );
  }

  Widget buildHeader() {
    return EncabezadoNoche(
      titulo: 'Vida diaria',
      subtitulo: 'Rutinas repetibles de cada día',
      icono: Icons.event_available_rounded,
      acciones: [
        BotonRedondoNoche(
          icono: Icons.refresh,
          tooltip: 'Recargar',
          cargando: cargandoMisiones,
          onTap: cargarMisionesDiarias,
        ),
      ],
    );
  }

  Widget buildIntroCard() {
    return const TarjetaInfoNoche(
      icono: Icons.repeat_on_rounded,
      color: Color(0xFF0EA5E9),
      titulo: 'Sin castigo',
      texto: 'Estas misiones no penalizan. Si hoy toca y la cumples, ganas XP una vez. Si no la haces, mañana vuelves a intentar.',
    );
  }

  Widget buildActionsCard() {
    return PanelNoche(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              mostrarPanelAgregar
                  ? 'Llena los datos de tu nueva rutina.'
                  : 'Agrega, pausa o borra tus rutinas de vida diaria.',
              style: const TextStyle(
                color: Noche.textoSuave,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(width: 12),
          BotonNoche(
            texto: mostrarPanelAgregar ? 'Cerrar' : 'Agregar',
            icono: mostrarPanelAgregar ? Icons.close : Icons.add,
            color: mostrarPanelAgregar ? tema.peligro : Noche.moradoFuerte,
            onTap: guardandoMision
                ? null
                : () {
                    if (mostrarPanelAgregar) {
                      cerrarPanelAgregar();
                    } else {
                      abrirPanelAgregar();
                    }
                  },
          ),
        ],
      ),
    );
  }

  Widget buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tema.tarjeta,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: tema.borde,
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildSectionTitle(
            icon: Icons.add_task_outlined,
            title: 'Nueva misión',
            subtitle: 'Configura una tarea repetible.',
          ),
          const SizedBox(height: 14),
          buildSugerencias(),
          const SizedBox(height: 14),
          buildLabel('Nombre'),
          buildTextInput(
            controller: nombreController,
            icon: Icons.edit_outlined,
            hint: 'Ej. Tender cama',
          ),
          buildLabel('Descripción'),
          buildTextInput(
            controller: descripcionController,
            icon: Icons.description_outlined,
            hint: 'Detalles opcionales',
            multiline: true,
          ),
          buildLabel('Días de repetición'),
          buildDiasRapidos(),
          const SizedBox(height: 10),
          buildDiasSelector(),
          buildLabel('Hora sugerida'),
          buildHoraSelector(),
          buildLabel('Prioridad'),
          buildPrioridadRow(),
          const SizedBox(height: 14),
          buildActivaSwitch(),
          const SizedBox(height: 18),
          buildSaveButton(),
        ],
      ),
    );
  }

  Widget buildSectionTitle({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: tema.primario.withOpacity(0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            icon,
            color: tema.primario,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: tema.texto,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: tema.textoSuave,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget buildSugerencias() {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: sugerenciasMisionesDay.length,
        separatorBuilder: (context, index) {
          return const SizedBox(width: 8);
        },
        itemBuilder: (context, index) {
          final sugerencia = sugerenciasMisionesDay[index];

          return GestureDetector(
            onTap: () {
              aplicarSugerencia(sugerencia);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: tema.primario.withOpacity(0.10),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: tema.primario.withOpacity(0.22),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    sugerencia['icono'] as IconData,
                    color: tema.primario,
                    size: 17,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    sugerencia['nombre'].toString(),
                    style: TextStyle(
                      color: tema.primario,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 13, bottom: 7),
      child: Text(
        text,
        style: TextStyle(
          color: tema.texto,
          fontSize: 13,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget buildTextInput({
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    bool multiline = false,
  }) {
    return Container(
      constraints: BoxConstraints(
        minHeight: multiline ? 88 : 54,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: mezclarConTema(
          tema.primario,
          0.05,
          base: tema.tarjeta,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: tema.borde,
          width: 1.5,
        ),
      ),
      child: Row(
        crossAxisAlignment:
            multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: multiline ? 14 : 0),
            child: Icon(
              icon,
              color: tema.primario,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              minLines: multiline ? 3 : 1,
              maxLines: multiline ? 5 : 1,
              enabled: !guardandoMision,
              style: TextStyle(
                color: tema.texto,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hint,
                hintStyle: TextStyle(
                  color: tema.textoSuave,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildDiasRapidos() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        buildQuickDayButton(
          text: 'Todos',
          onTap: seleccionarTodosLosDias,
        ),
        buildQuickDayButton(
          text: 'L a V',
          onTap: seleccionarLunesAViernes,
        ),
        buildQuickDayButton(
          text: 'Fin de semana',
          onTap: seleccionarFinSemana,
        ),
      ],
    );
  }

  Widget buildQuickDayButton({
    required String text,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: guardandoMision ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: tema.secundario.withOpacity(0.10),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: tema.secundario.withOpacity(0.25),
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: tema.secundario,
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }

  Widget buildDiasSelector() {
    return Row(
      children: diasOrdenDay.map((dia) {
        final activo = diasSeleccionados.contains(dia);

        return Expanded(
          child: GestureDetector(
            onTap: guardandoMision
                ? null
                : () {
                    alternarDia(dia);
                  },
            child: Container(
              height: 42,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: activo ? tema.primario : tema.tarjeta,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: activo ? tema.primario : tema.borde,
                  width: 1.4,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                dia,
                style: TextStyle(
                  color: activo ? Colors.white : tema.textoSuave,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget buildHoraSelector() {
    return GestureDetector(
      onTap: guardandoMision ? null : seleccionarHora,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: tema.barraXp.withOpacity(0.08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: tema.barraXp.withOpacity(0.22),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: tema.barraXp.withOpacity(0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.schedule_outlined,
                color: tema.barraXp,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                horaTexto(horaSeleccionada),
                style: TextStyle(
                  color: tema.texto,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Text(
              'Cambiar',
              style: TextStyle(
                color: tema.barraXp,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildPrioridadRow() {
    return Row(
      children: prioridadesDay.map((item) {
        final nombre = item['nombre'].toString();
        final activo = prioridad == nombre;
        final color = colorPrioridad(nombre);

        return Expanded(
          child: GestureDetector(
            onTap: guardandoMision
                ? null
                : () {
                    setState(() {
                      prioridad = nombre;
                    });
                  },
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(
                color: activo ? color : tema.tarjeta,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: activo ? color : tema.borde,
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                item['etiqueta'].toString(),
                style: TextStyle(
                  color: activo ? Colors.white : tema.textoSuave,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget buildActivaSwitch() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: tema.exito.withOpacity(0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: tema.exito.withOpacity(0.18),
        ),
      ),
      child: Row(
        children: [
          Icon(
            activa ? Icons.toggle_on : Icons.toggle_off_outlined,
            color: activa ? tema.exito : tema.textoSuave,
            size: 32,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              activa ? 'Misión activa' : 'Misión pausada',
              style: TextStyle(
                color: tema.texto,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Switch(
            value: activa,
            activeColor: tema.exito,
            onChanged: guardandoMision
                ? null
                : (value) {
                    setState(() {
                      activa = value;
                    });
                  },
          ),
        ],
      ),
    );
  }

  Widget buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: guardandoMision ? null : guardarMision,
        icon: guardandoMision
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.save_outlined),
        label: Text(
          guardandoMision ? 'Guardando...' : 'Agregar misión diaria',
          style: const TextStyle(
            fontWeight: FontWeight.w900,
          ),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: tema.primario,
          disabledBackgroundColor: tema.textoSuave,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }

  Widget buildMissionsList() {
    final activas = misiones.where((m) => m['activa'] == true).length;

    return PanelNoche(
      radio: 26,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.event_note_rounded, color: Noche.rosa, size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Mis rutinas',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      cargandoMisiones
                          ? 'Consultando...'
                          : '${misiones.length} rutinas · $activas activas',
                      style: const TextStyle(
                        color: Noche.textoSuave,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (cargandoMisiones && misiones.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: Center(child: CircularProgressIndicator(color: Colors.white)),
            )
          else if (misiones.isEmpty)
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                children: [
                  Icon(Icons.nights_stay_rounded, color: Noche.lila, size: 38),
                  SizedBox(height: 8),
                  Text(
                    'Aún no tienes rutinas. Toca "Agregar" para crear la primera.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Noche.textoSuave,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final columnas = constraints.maxWidth >= 860 ? 2 : 1;
                const espacio = 12.0;
                final ancho = ((constraints.maxWidth - espacio * (columnas - 1)) / columnas)
                    .floorToDouble();

                return Wrap(
                  spacing: espacio,
                  runSpacing: espacio,
                  children: misiones.map((mision) {
                    return SizedBox(width: ancho, child: buildMissionCard(mision));
                  }).toList(),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget buildLoadingState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: tema.fondoSecundario.withOpacity(0.8),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: tema.borde,
        ),
      ),
      child: Column(
        children: [
          CircularProgressIndicator(
            color: tema.primario,
          ),
          const SizedBox(height: 12),
          Text(
            'Cargando misiones...',
            style: TextStyle(
              color: tema.texto,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: tema.fondoSecundario.withOpacity(0.8),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: tema.borde,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.inbox_outlined,
            color: tema.primario,
            size: 42,
          ),
          const SizedBox(height: 10),
          Text(
            'Sin misiones todavía',
            style: TextStyle(
              color: tema.texto,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Presiona Agregar para crear tu primera misión diaria.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: tema.textoSuave,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildMissionCard(Map<String, dynamic> mision) {
    final dias = obtenerDiasComoSet(mision['dias']);
    final prioridadTexto = mision['prioridad']?.toString() ?? 'media';
    final color = colorPrioridad(prioridadTexto);
    final estaActiva = mision['activa'] == true;
    final id = toInt(mision['id'], 0);
    final accionando = idAccionando == id;
    final descripcion = (mision['descripcion'] ?? '').toString().trim();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.22),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: estaActiva ? const Color(0xFFEFF8FF) : const Color(0xFFF1F0F7),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: estaActiva
                                ? const [Color(0xFF38BDF8), Color(0xFF0284C7)]
                                : const [Color(0xFFA1A1AA), Color(0xFF71717A)],
                          ),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: accionando
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : Icon(
                                estaActiva ? Icons.event_available_rounded : Icons.pause_rounded,
                                color: Colors.white,
                                size: 24,
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mision['nombre']?.toString() ?? 'Rutina',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Noche.tarjetaTexto,
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              descripcion.isEmpty ? 'Sin descripción' : descripcion,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Noche.tarjetaTextoSuave,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Tooltip(
                        message: estaActiva ? 'Pausar' : 'Activar',
                        child: Switch(
                          value: estaActiva,
                          activeColor: Colors.white,
                          activeTrackColor: const Color(0xFF0EA5E9),
                          onChanged: accionando ? null : (_) => alternarActiva(mision),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Eliminar',
                        onPressed: accionando ? null : () => confirmarEliminar(mision),
                        icon: Icon(Icons.delete_outline_rounded, color: tema.peligro),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      buildMissionBadge(
                        icon: Icons.calendar_month_outlined,
                        text: etiquetaDias(dias),
                        color: tema.primario,
                      ),
                      buildMissionBadge(
                        icon: Icons.schedule_outlined,
                        text: mision['hora']?.toString() ?? '08:00',
                        color: const Color(0xFFD97706),
                      ),
                      buildMissionBadge(
                        icon: Icons.priority_high,
                        text: prioridadTexto,
                        color: color,
                      ),
                      buildMissionBadge(
                        icon: Icons.bolt_rounded,
                        text: '${mision['valor_exp'] ?? 0} XP',
                        color: const Color(0xFFB45309),
                      ),
                      buildMissionBadge(
                        icon: estaActiva ? Icons.check_circle_outline : Icons.pause_circle_outline,
                        text: estaActiva ? 'Activa' : 'Pausada',
                        color: estaActiva ? tema.exito : tema.textoSuave,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 5,
                color: estaActiva ? const Color(0xFF0EA5E9) : const Color(0xFFA1A1AA),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildMissionBadge({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withOpacity(0.22),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: color,
            size: 14,
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}