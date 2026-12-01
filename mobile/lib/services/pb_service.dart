import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:pocketbase/pocketbase.dart';
import 'cache_service.dart';

/// ============================================================================
/// SERVICIO DE COMUNICACIÓN CON POCKETBASE (SDK OFICIAL DART)
/// Archivo: mobile\lib\services\pb_service.dart
/// ============================================================================
///
/// EXPLICACIÓN PARA PROGRAMADORES JAVA:
/// - Equivalente a un repositorio/cliente REST asíncrono (como Retrofit o
///   HttpClient con CompletableFuture<T> en Java).
/// - En Dart, "Future<T>" equivale a "CompletableFuture<T>" y "async / await"
///   espera la respuesta de red sin congelar el hilo gráfico (UI Thread).
class PbService {
  PocketBase _pb;

  PbService(String baseUrl) : _pb = PocketBase(baseUrl);

  String get baseUrl => _pb.baseURL;

  void actualizarUrl(String nuevaUrl) {
    // El cliente anterior se descarta: hay que volver a suscribirse con el nuevo
    _suscrito = false;
    var limpia = nuevaUrl.trim();
    if (limpia.endsWith('/')) {
      limpia = limpia.substring(0, limpia.length - 1);
    }
    _pb = PocketBase(limpia);
  }

  /// Construye la URL pública de una foto adjunta a un lote.
  String obtenerUrlFoto(RecordModel lote, String nombreArchivo) {
    return _pb.files.getURL(lote, nombreArchivo).toString();
  }

  /// Busca un productor por su código único asignado por el centro (ej. PROD-0001).
  Future<RecordModel> buscarProductorPorCodigo(String codigo) async {
    final limpio = codigo.trim().toUpperCase();
    // _pb.filter escapa los valores (equivalente a un PreparedStatement en Java)
    return _pb
        .collection('productores')
        .getFirstListItem(_pb.filter('codigo = {:codigo}', {'codigo': limpio}));
  }

  /// Descarga del servidor todos los datos pertinentes a este productor y
  /// actualiza automáticamente la caché local para soporte sin conexión.
  Future<SnapshotProductorOffline> sincronizarDatosProductor(
    String codigoProductor,
  ) async {
    final productor = await buscarProductorPorCodigo(codigoProductor);
    final prodId = productor.id;

    // Consultar en paralelo (equivalente a CompletableFuture.allOf en Java)
    final resultados = await Future.wait([
      _pb.collection('productos').getFullList(sort: 'nombre'),
      _pb.collection('lotes').getFullList(
            filter: _pb.filter('productor = {:id}', {'id': prodId}),
            sort: '-codigo',
          ),
      _pb.collection('pagos').getFullList(
            filter: _pb.filter('productor = {:id}', {'id': prodId}),
            sort: '-fecha',
          ),
      _pb.collection('eventos').getFullList(
            filter: _pb.filter('lote.productor = {:id}', {'id': prodId}),
            sort: 'fecha',
          ),
    ]);

    final productos = resultados[0];
    final lotes = resultados[1];
    final pagos = resultados[2];
    final eventos = resultados[3];

    await CacheService.guardarSnapshotProductor(
      codigoProductor: productor.getStringValue('codigo'),
      productor: productor,
      productos: productos,
      lotes: lotes,
      eventos: eventos,
      pagos: pagos,
    );

    return SnapshotProductorOffline(
      fechaSincronizacion: DateTime.now().toIso8601String(),
      productor: productor,
      productos: productos,
      lotes: lotes,
      eventos: eventos,
      pagos: pagos,
    );
  }

  /// Anuncia una nueva entrega (producto, cantidad estimada, fecha prevista y hasta 3 fotos).
  /// Devuelve el registro creado con el código LOTE-XXXX generado por el servidor.
  Future<RecordModel> anunciarEntrega({
    required String productorId,
    required String productoId,
    required double cantidadEstimada,
    required String fechaPrevistaISO,
    required List<XFile> fotosSeleccionadas,
  }) async {
    final archivosMultipart = <http.MultipartFile>[];
    for (final foto in fotosSeleccionadas.take(3)) {
      final bytes = await foto.readAsBytes();
      archivosMultipart.add(
        http.MultipartFile.fromBytes(
          'fotos',
          bytes,
          filename: foto.name.isNotEmpty ? foto.name : 'cosecha.jpg',
        ),
      );
    }

    return _pb.collection('lotes').create(
      body: <String, dynamic>{
        'productor': productorId,
        'producto': productoId,
        'estado': 'anunciado',
        'cantidadEstimada': cantidadEstimada,
        'fechaPrevista': '$fechaPrevistaISO 12:00:00.000Z',
      },
      files: archivosMultipart,
    );
  }

  /// Cancela un anuncio mientras el lote permanezca en estado 'anunciado'.
  Future<RecordModel> cancelarAnuncioLote(String loteId) {
    return _pb.collection('lotes').update(
      loteId,
      body: <String, dynamic>{
        'estado': 'cancelado',
      },
    );
  }

  /// Consulta en vivo un lote específico y su línea de tiempo de eventos.
  Future<(RecordModel, List<RecordModel>)> obtenerDetalleLoteEnVivo(
    String loteId,
  ) async {
    final lote = await _pb.collection('lotes').getOne(loteId);
    final eventos = await _pb.collection('eventos').getFullList(
          filter: _pb.filter('lote = {:id}', {'id': loteId}),
          sort: 'fecha',
        );
    return (lote, eventos);
  }

  // ==========================================================================
  // TIEMPO REAL (SSE del SDK de PocketBase) con varios "oyentes"
  // ==========================================================================
  // EXPLICACIÓN PARA PROGRAMADORES JAVA:
  // Es el patrón Observer: hay UNA sola suscripción por colección contra el
  // servidor y una lista de oyentes (como List<Runnable> listeners). Cada
  // pantalla (Inicio, Detalle de lote) se agrega como oyente al abrirse y se
  // quita al cerrarse, sin pisar las suscripciones de las demás pantallas.
  static const List<String> _coleccionesTiempoReal = [
    'lotes',
    'eventos',
    'pagos',
    'productos',
  ];
  final List<void Function()> _oyentes = [];
  bool _suscrito = false;

  /// Agrega un oyente y devuelve la función para quitarlo (llámala en dispose()).
  Future<void Function()> agregarOyenteTiempoReal(void Function() oyente) async {
    _oyentes.add(oyente);
    await _asegurarSuscripciones();
    return () => _oyentes.remove(oyente);
  }

  // Si dos pantallas piden suscribirse al mismo tiempo, ambas esperan la misma
  // operación (similar a compartir un CompletableFuture en Java).
  Future<void>? _suscripcionEnCurso;

  Future<void> _asegurarSuscripciones() {
    if (_suscrito) return Future.value();
    return _suscripcionEnCurso ??=
        _suscribir().whenComplete(() => _suscripcionEnCurso = null);
  }

  Future<void> _suscribir() async {
    try {
      for (final coleccion in _coleccionesTiempoReal) {
        await _pb.collection(coleccion).subscribe('*', (_) {
          // Copia de la lista para poder quitar oyentes mientras se notifica
          for (final oyente in List.of(_oyentes)) {
            oyente();
          }
        });
      }
      _suscrito = true;
    } catch (_) {
      // Sin red en este instante: el modo offline mantiene la app operativa y
      // reconectarTiempoReal() lo reintenta cuando vuelve la conexión.
      await _cancelarSuscripciones();
    }
  }

  /// Vuelve a abrir las suscripciones (por ejemplo al recuperar la conexión),
  /// conservando los oyentes registrados.
  Future<void> reconectarTiempoReal() async {
    await _cancelarSuscripciones();
    await _asegurarSuscripciones();
  }

  Future<void> _cancelarSuscripciones() async {
    _suscrito = false;
    for (final coleccion in _coleccionesTiempoReal) {
      try {
        await _pb.collection(coleccion).unsubscribe('*');
      } catch (_) {}
    }
  }

  /// Detiene todo el tiempo real y olvida los oyentes (al cerrar sesión).
  Future<void> detenerSuscripcionesTiempoReal() async {
    _oyentes.clear();
    await _cancelarSuscripciones();
  }

  /// Comprueba rápidamente si el servidor responde (GET /api/health).
  Future<bool> servidorDisponible() async {
    try {
      await _pb.health.check().timeout(const Duration(seconds: 5));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Extrae un mensaje claro en español a partir de errores del SDK o de red.
  static String formatearError(Object error) {
    if (error is ClientException) {
      if (error.statusCode == 404) {
        return 'No se encontró ningún productor con ese código. Verifica el código entregado por el centro.';
      }
      final msg = error.response['message']?.toString() ?? '';
      if (msg.isNotEmpty) {
        return msg;
      }
      if (error.statusCode == 0) {
        return 'No fue posible conectar con el servidor PocketBase. Revisa la URL o tu conexión Wi-Fi/USB.';
      }
    }
    return error.toString();
  }
}
