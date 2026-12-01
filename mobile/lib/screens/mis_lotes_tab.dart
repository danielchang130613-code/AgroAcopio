import 'package:flutter/material.dart';
import 'package:pocketbase/pocketbase.dart';
import '../services/pb_service.dart';
import '../theme/app_theme.dart';
import '../utils/calculos.dart';
import 'detalle_lote_screen.dart';

/// ============================================================================
/// PESTAÑA 1: LISTA DE LOTES — estilo dashboard con tarjetas y pills
/// ============================================================================
class MisLotesTab extends StatefulWidget {
  final PbService pbService;
  final List<RecordModel> lotes;
  final Map<String, RecordModel> mapaProductos;
  final Map<String, List<RecordModel>> eventosPorLote;
  final bool enLinea;
  final VoidCallback onAnunciarEntrega;
  final Future<void> Function() onCambioRealizado;

  const MisLotesTab({
    super.key,
    required this.pbService,
    required this.lotes,
    required this.mapaProductos,
    required this.eventosPorLote,
    required this.enLinea,
    required this.onAnunciarEntrega,
    required this.onCambioRealizado,
  });

  @override
  State<MisLotesTab> createState() => _MisLotesTabState();
}

class _MisLotesTabState extends State<MisLotesTab> {
  String _etapaFiltro = 'todos';

  static const List<MapEntry<String, String>> _filtros = [
    MapEntry('todos', 'TODOS'),
    MapEntry('anunciado', 'ANUNCIADO'),
    MapEntry('recibido', 'RECIBIDO'),
    MapEntry('en_control', 'EN CONTROL'),
    MapEntry('aceptado', 'ACEPTADO'),
    MapEntry('rechazado', 'RECHAZADO'),
    MapEntry('cancelado', 'CANCELADO'),
  ];

  @override
  Widget build(BuildContext context) {
    final lotesFiltrados = _etapaFiltro == 'todos'
        ? widget.lotes
        : widget.lotes
            .where((l) => l.getStringValue('estado') == _etapaFiltro)
            .toList();

    final colorSec = Theme.of(context).brightness == Brightness.dark
        ? AppTheme.darkTextSecondary
        : AppTheme.lightTextSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: SectionHeader(
                  titulo: 'Mis entregas',
                  subtitulo:
                      '${lotesFiltrados.length} de ${widget.lotes.length} registros',
                ),
              ),
              ElevatedButton.icon(
                onPressed: widget.enLinea ? widget.onAnunciarEntrega : null,
                icon: const Icon(Icons.add, size: 16),
                label: Text(
                  widget.enLinea ? 'ANUNCIAR ENTREGA' : 'SIN CONEXIÓN',
                ),
              ),
            ],
          ),
        ),

        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _filtros.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final item = _filtros[index];
              return PillChip(
                label: item.value,
                activo: _etapaFiltro == item.key,
                onTap: () => setState(() => _etapaFiltro = item.key),
              );
            },
          ),
        ),

        const SizedBox(height: 10),

        Expanded(
          child: lotesFiltrados.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      widget.lotes.isEmpty
                          ? 'Aún no tienes lotes registrados en el centro.'
                          : 'No tienes lotes en la etapa seleccionada.',
                      style: TextStyle(fontSize: 13, color: colorSec),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                  itemCount: lotesFiltrados.length,
                  itemBuilder: (context, index) {
                    final lote = lotesFiltrados[index];
                    final prod = widget.mapaProductos[
                        lote.getStringValue('producto')];
                    final estado = lote.getStringValue('estado');
                    final pesoNeto = CalculosCentro.calcularPesoNeto(lote);
                    final valor = CalculosCentro.calcularValorLote(lote);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => DetalleLoteScreen(
                                pbService: widget.pbService,
                                loteId: lote.id,
                                obtenerLoteActual: () =>
                                    widget.lotes.firstWhere(
                                        (x) => x.id == lote.id,
                                        orElse: () => lote),
                                obtenerProducto: () => widget.mapaProductos[
                                    lote.getStringValue('producto')],
                                obtenerEventos: () =>
                                    widget.eventosPorLote[lote.id] ??
                                    const <RecordModel>[],
                                enLinea: widget.enLinea,
                                onCambioRealizado:
                                    widget.onCambioRealizado,
                              ),
                            ),
                          );
                        },
                        child: PanelMate(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: AppTheme.accentGold
                                          .withOpacity(0.15),
                                      borderRadius:
                                          BorderRadius.circular(10),
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.inventory_2_outlined,
                                      color: AppTheme.accentGold,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          lote.getStringValue('codigo'),
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          prod?.getStringValue('nombre') ??
                                              'Producto',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: colorSec,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  EtapaBadge(estado: estado),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      pesoNeto > 0
                                          ? 'Peso neto: ${CalculosCentro.formatearKilos(pesoNeto)}'
                                          : 'Estimado: ${CalculosCentro.formatearKilos(lote.getDoubleValue('cantidadEstimada'))}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: colorSec,
                                      ),
                                    ),
                                  ),
                                  if (estado == 'aceptado')
                                    Text(
                                      'Cal. ${lote.getStringValue('calidad')} · ${CalculosCentro.formatearMoneda(valor)}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.accentGold,
                                      ),
                                    )
                                  else
                                    Text(
                                      'Prev.: ${CalculosCentro.formatearFecha(lote.getStringValue('fechaPrevista'))}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: colorSec,
                                      ),
                                    ),
                                ],
                              ),
                              if (estado == 'rechazado' &&
                                  lote
                                      .getStringValue('motivoRechazo')
                                      .isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppTheme.accentRose
                                        .withOpacity(0.12),
                                    borderRadius:
                                        BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Motivo: ${lote.getStringValue('motivoRechazo')}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppTheme.accentRose,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}