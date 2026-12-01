import 'package:flutter/material.dart';
import 'package:pocketbase/pocketbase.dart';
import '../theme/app_theme.dart';
import '../utils/calculos.dart';

/// ============================================================================
/// PESTAÑA 2: CUENTA DEL PRODUCTOR — tarjetas dashboard
/// ============================================================================
class MiCuentaTab extends StatelessWidget {
  final List<RecordModel> lotes;
  final List<RecordModel> pagos;
  final Map<String, RecordModel> mapaProductos;

  const MiCuentaTab({
    super.key,
    required this.lotes,
    required this.pagos,
    required this.mapaProductos,
  });

  @override
  Widget build(BuildContext context) {
    final cuenta = CalculosCentro.calcularCuenta(lotes, pagos);
    final lotesAceptados = lotes
        .where((l) => l.getStringValue('estado') == 'aceptado')
        .toList();

    final colorSec = Theme.of(context).brightness == Brightness.dark
        ? AppTheme.darkTextSecondary
        : AppTheme.lightTextSecondary;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader(
                  titulo: 'Mi cuenta',
                  subtitulo: 'Resumen de acreditaciones y pagos',
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _ResumenCifra(
                        titulo: 'ACREDITADO',
                        monto:
                            CalculosCentro.formatearMoneda(cuenta.acreditado),
                        icono: Icons.trending_up,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ResumenCifra(
                        titulo: 'PAGADO',
                        monto: CalculosCentro.formatearMoneda(cuenta.pagado),
                        icono: Icons.payments_outlined,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ResumenCifra(
                        titulo: 'SALDO',
                        monto: CalculosCentro.formatearMoneda(cuenta.saldo),
                        resaltar: cuenta.saldo > 0,
                        icono: Icons.account_balance_wallet_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SectionHeader(
                  titulo: 'Historial de pagos',
                  subtitulo: '${pagos.length} pagos recibidos',
                ),
                const SizedBox(height: 8),
                if (pagos.isEmpty)
                  PanelMate(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'Aún no se registran pagos emitidos a tu cuenta.',
                      style: TextStyle(fontSize: 12.5, color: colorSec),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (pagos.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final pago = pagos[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: PanelMate(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppTheme.accentSage.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.payments_outlined,
                              size: 18,
                              color: AppTheme.accentSage,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Pago liquidado por el centro',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  CalculosCentro.formatearFecha(
                                    pago.getStringValue('fecha'),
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
                          Text(
                            CalculosCentro.formatearMoneda(
                                pago.getDoubleValue('monto')),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.accentGold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                childCount: pagos.length,
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(
                  titulo: 'Lotes aceptados',
                  subtitulo: '${lotesAceptados.length} lotes que acreditan saldo',
                ),
                const SizedBox(height: 8),
                if (lotesAceptados.isEmpty)
                  PanelMate(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'Todavía no tienes lotes aceptados.',
                      style: TextStyle(fontSize: 12.5, color: colorSec),
                    ),
                  )
                else
                  ...lotesAceptados.map((l) {
                    final prod = mapaProductos[l.getStringValue('producto')];
                    final neto = CalculosCentro.calcularPesoNeto(l);
                    final valor = CalculosCentro.calcularValorLote(l);
                    final cal = l.getStringValue('calidad');
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: PanelMate(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${l.getStringValue('codigo')} · ${prod?.getStringValue('nombre') ?? ''}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    '${CalculosCentro.formatearKilos(neto)} × ${CalculosCentro.formatearMoneda(l.getDoubleValue('precioKilo'))} × Cal. $cal',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: colorSec,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              CalculosCentro.formatearMoneda(valor),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ResumenCifra extends StatelessWidget {
  final String titulo;
  final String monto;
  final bool resaltar;
  final IconData icono;

  const _ResumenCifra({
    required this.titulo,
    required this.monto,
    required this.icono,
    this.resaltar = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorSec = Theme.of(context).brightness == Brightness.dark
        ? AppTheme.darkTextSecondary
        : AppTheme.lightTextSecondary;

    return PanelMate(
      padding: const EdgeInsets.all(12),
      borderColor: resaltar ? AppTheme.accentGold : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icono, size: 15, color: colorSec),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  titulo,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: colorSec,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              monto,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: resaltar ? AppTheme.accentGold : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}