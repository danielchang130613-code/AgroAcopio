import 'package:flutter/material.dart';
import 'package:pocketbase/pocketbase.dart';
import '../services/pb_service.dart';
import '../theme/app_theme.dart';
import '../utils/calculos.dart';

/// ============================================================================
/// DETALLE Y LÍNEA DE TIEMPO DE UN LOTE — estilo dashboard
/// ============================================================================
class DetalleLoteScreen extends StatefulWidget {
  final PbService pbService;
  final String loteId;
  final RecordModel Function() obtenerLoteActual;
  final RecordModel? Function() obtenerProducto;
  final List<RecordModel> Function() obtenerEventos;
  final bool enLinea;
  final Future<void> Function() onCambioRealizado;

  const DetalleLoteScreen({
    super.key,
    required this.pbService,
    required this.loteId,
    required this.obtenerLoteActual,
    required this.obtenerProducto,
    required this.obtenerEventos,
    required this.enLinea,
    required this.onCambioRealizado,
  });

  @override
  State<DetalleLoteScreen> createState() => _DetalleLoteScreenState();
}

class _DetalleLoteScreenState extends State<DetalleLoteScreen> {
  RecordModel? _loteEnVivo;
  List<RecordModel>? _eventosEnVivo;
  bool _cancelando = false;
  String? _mensajeError;
  void Function()? _quitarOyente;

  @override
  void initState() {
    super.initState();
    if (widget.enLinea) _refrescarDetalleEnVivo();
    _registrarOyente();
  }

  Future<void> _registrarOyente() async {
    final quitar = await widget.pbService.agregarOyenteTiempoReal(() {
      if (mounted) _refrescarDetalleEnVivo();
    });
    if (!mounted) {
      quitar();
      return;
    }
    _quitarOyente = quitar;
  }

  @override
  void dispose() {
    _quitarOyente?.call();
    super.dispose();
  }

  Future<void> _refrescarDetalleEnVivo() async {
    try {
      final (loteFresco, eventosFrescos) =
          await widget.pbService.obtenerDetalleLoteEnVivo(widget.loteId);
      if (!mounted) return;
      setState(() {
        _loteEnVivo = loteFresco;
        _eventosEnVivo = eventosFrescos;
      });
    } catch (_) {}
  }

  Future<void> _confirmarCancelacion(RecordModel lote) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar anuncio'),
        content: Text(
          '¿Estás seguro de cancelar el anuncio del lote ${lote.getStringValue('codigo')}? Esta acción es definitiva.',
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('NO, CONSERVAR'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentRose,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('SÍ, CANCELAR'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    setState(() {
      _cancelando = true;
      _mensajeError = null;
    });
    try {
      await widget.pbService.cancelarAnuncioLote(lote.id);
      await _refrescarDetalleEnVivo();
      await widget.onCambioRealizado();
      if (!mounted) return;
      setState(() => _cancelando = false);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _cancelando = false;
        _mensajeError = PbService.formatearError(err);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lote = _loteEnVivo ?? widget.obtenerLoteActual();
    final producto = widget.obtenerProducto();
    final eventos = List<RecordModel>.from(
      _eventosEnVivo ?? widget.obtenerEventos(),
    )..sort((a, b) =>
        a.getStringValue('fecha').compareTo(b.getStringValue('fecha')));

    final estado = lote.getStringValue('estado');
    final pesoBruto = lote.getDoubleValue('pesoBruto');
    final pesoRecipiente = lote.getDoubleValue('pesoRecipiente');
    final pesoNeto = CalculosCentro.calcularPesoNeto(lote);
    final valor = CalculosCentro.calcularValorLote(lote);
    final calidad = lote.getStringValue('calidad');
    final fotos = lote.getListValue<String>('fotos');

    final mapaProd = producto != null
        ? <String, RecordModel>{producto.id: producto}
        : <String, RecordModel>{};
    final vencimientoISO =
        CalculosCentro.calcularVencimientoISO(lote, mapaProd);

    final colorSec = Theme.of(context).brightness == Brightness.dark
        ? AppTheme.darkTextSecondary
        : AppTheme.lightTextSecondary;

    return Scaffold(
      appBar: AppBar(
        title: Text('Detalle ${lote.getStringValue('codigo')}'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PanelMate(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        producto?.getStringValue('nombre') ?? 'Producto',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    EtapaBadge(estado: estado),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Código: ${lote.getStringValue('codigo')} · Entrega prevista: ${CalculosCentro.formatearFecha(lote.getStringValue('fechaPrevista'))}',
                  style: TextStyle(fontSize: 12, color: colorSec),
                ),
                if (vencimientoISO.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Recepción: ${CalculosCentro.formatearFecha(lote.getStringValue('fechaRecepcion'), conHora: true)} · Vencimiento: ${CalculosCentro.formatearFecha(vencimientoISO)}',
                    style: TextStyle(fontSize: 12, color: colorSec),
                  ),
                ],
              ],
            ),
          ),
          if (estado == 'rechazado') ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF3B282C)
                    : const Color(0xFFF1E2E5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.accentRose),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 16, color: AppTheme.accentRose),
                      SizedBox(width: 6),
                      Text(
                        'MOTIVO DE RECHAZO',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: AppTheme.accentRose,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    lote.getStringValue('motivoRechazo'),
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          PanelMate(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader(titulo: 'Pesaje y liquidación'),
                const SizedBox(height: 12),
                _FilaDato(
                  etiqueta: 'Cantidad estimada anunciada',
                  valor: CalculosCentro.formatearKilos(
                      lote.getDoubleValue('cantidadEstimada')),
                ),
                if (pesoBruto > 0) ...[
                  _FilaDato(
                    etiqueta: 'Peso bruto',
                    valor: CalculosCentro.formatearKilos(pesoBruto),
                  ),
                  _FilaDato(
                    etiqueta: 'Tara del recipiente',
                    valor: CalculosCentro.formatearKilos(pesoRecipiente),
                  ),
                  _FilaDato(
                    etiqueta: 'Peso neto calculado',
                    valor: CalculosCentro.formatearKilos(pesoNeto),
                    destacar: true,
                  ),
                ],
                if (estado == 'aceptado') ...[
                  const Divider(height: 20),
                  _FilaDato(
                    etiqueta: 'Calidad asignada',
                    valor:
                        'Calidad $calidad (${(CalculosCentro.factorCalidad(calidad) * 100).round()}%)',
                  ),
                  _FilaDato(
                    etiqueta: 'Precio por kilo congelado',
                    valor:
                        '${CalculosCentro.formatearMoneda(lote.getDoubleValue('precioKilo'))} / kg',
                  ),
                  _FilaDato(
                    etiqueta: 'Valor acreditado',
                    valor: CalculosCentro.formatearMoneda(valor),
                    destacar: true,
                  ),
                ],
              ],
            ),
          ),
          if (fotos.isNotEmpty) ...[
            const SizedBox(height: 10),
            PanelMate(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    titulo: 'Fotografías adjuntas',
                    subtitulo: '${fotos.length} imágenes',
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 90,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: fotos.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final url =
                            widget.pbService.obtenerUrlFoto(lote, fotos[idx]);
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            url,
                            width: 116,
                            height: 90,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 116,
                              height: 90,
                              color: AppTheme.lightMuted,
                              alignment: Alignment.center,
                              padding: const EdgeInsets.all(6),
                              child: const Text(
                                'Imagen no disponible sin red',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 10.5),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          PanelMate(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(titulo: 'Línea de tiempo'),
                const SizedBox(height: 12),
                if (eventos.isEmpty)
                  Text('Sin eventos registrados.',
                      style: TextStyle(fontSize: 12.5, color: colorSec))
                else
                  ...List.generate(eventos.length, (i) {
                    final ev = eventos[i];
                    final de = ev.getStringValue('de');
                    final a = ev.getStringValue('a');
                    final esUltimo = i == eventos.length - 1;
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Column(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                margin: const EdgeInsets.only(top: 4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: esUltimo
                                      ? AppTheme.accentGold
                                      : AppTheme.accentSage,
                                ),
                              ),
                              if (!esUltimo)
                                Expanded(
                                  child: Container(
                                    width: 1.5,
                                    color: Theme.of(context).dividerColor,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                  bottom: esUltimo ? 2 : 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    de.isEmpty
                                        ? 'Anuncio registrado (${EtapaBadge.textoEtapa(a)})'
                                        : '${EtapaBadge.textoEtapa(de)} → ${EtapaBadge.textoEtapa(a)}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    CalculosCentro.formatearFecha(
                                      ev.getStringValue('fecha'),
                                      conHora: true,
                                    ),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: colorSec,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
          if (_mensajeError != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AppTheme.accentRose.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.accentRose),
              ),
              child: Text(
                _mensajeError!,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.accentRose,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (estado == 'anunciado') ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.accentRose,
                side: const BorderSide(color: AppTheme.accentRose),
              ),
              onPressed: (widget.enLinea && !_cancelando)
                  ? () => _confirmarCancelacion(lote)
                  : null,
              icon: const Icon(Icons.cancel_outlined, size: 18),
              label: Text(
                !widget.enLinea
                    ? 'CANCELAR (REQUIERE CONEXIÓN)'
                    : _cancelando
                        ? 'CANCELANDO...'
                        : 'CANCELAR ANUNCIO',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilaDato extends StatelessWidget {
  final String etiqueta;
  final String valor;
  final bool destacar;
  const _FilaDato({
    required this.etiqueta,
    required this.valor,
    this.destacar = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorSec = Theme.of(context).brightness == Brightness.dark
        ? AppTheme.darkTextSecondary
        : AppTheme.lightTextSecondary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              etiqueta,
              style: TextStyle(fontSize: 12.5, color: colorSec),
            ),
          ),
          Text(
            valor,
            style: TextStyle(
              fontSize: destacar ? 14 : 12.5,
              fontWeight: destacar ? FontWeight.w800 : FontWeight.w600,
              color: destacar ? AppTheme.accentGold : null,
            ),
          ),
        ],
      ),
    );
  }
}