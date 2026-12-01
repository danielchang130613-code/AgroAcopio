import 'package:flutter/material.dart';
import 'package:pocketbase/pocketbase.dart';
import '../theme/app_theme.dart';
import '../utils/calculos.dart';

/// ============================================================================
/// PESTAÑA 3: PRECIOS — dashboard con tarjetas
/// ============================================================================
class PreciosTab extends StatelessWidget {
  final List<RecordModel> productos;
  const PreciosTab({super.key, required this.productos});

  @override
  Widget build(BuildContext context) {
    final colorSec = Theme.of(context).brightness == Brightness.dark
        ? AppTheme.darkTextSecondary
        : AppTheme.lightTextSecondary;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        PanelMate(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                titulo: 'Factores de pago',
                subtitulo: 'Según clasificación de calidad',
              ),
              const SizedBox(height: 14),
              Row(
                children: const [
                  Expanded(
                    child: _FactorChip(calidad: 'A', porcentaje: '100 %'),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: _FactorChip(calidad: 'B', porcentaje: '70 %'),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: _FactorChip(calidad: 'C', porcentaje: '40 %'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'El precio vigente se congela en tu lote en el momento en que es aceptado.',
                style: TextStyle(fontSize: 11.5, color: colorSec),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SectionHeader(
          titulo: 'Catálogo vigente',
          subtitulo: 'Precios por kilo del centro',
        ),
        const SizedBox(height: 8),
        ...productos.map((prod) {
          final base = prod.getDoubleValue('precioKilo');
          final vida = prod.getIntValue('vidaUtilDias');
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PanelMate(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppTheme.accentGold.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(Icons.eco_outlined,
                            color: AppTheme.accentGold, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          prod.getStringValue('nombre'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        '${CalculosCentro.formatearMoneda(base)} / kg',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.accentGold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Vida útil de referencia en almacén: $vida días',
                    style: TextStyle(fontSize: 11.5, color: colorSec),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _MiniChip(
                          label: 'A (100%)',
                          valor: CalculosCentro.formatearMoneda(base),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _MiniChip(
                          label: 'B (70%)',
                          valor:
                              CalculosCentro.formatearMoneda(base * 0.7),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _MiniChip(
                          label: 'C (40%)',
                          valor:
                              CalculosCentro.formatearMoneda(base * 0.4),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _FactorChip extends StatelessWidget {
  final String calidad;
  final String porcentaje;
  const _FactorChip({required this.calidad, required this.porcentaje});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: AppTheme.accentGold.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.accentGold.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            'CALIDAD $calidad',
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: AppTheme.accentGold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            porcentaje,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String label;
  final String valor;
  const _MiniChip({required this.label, required this.valor});

  @override
  Widget build(BuildContext context) {
    final esOscuro = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: esOscuro ? AppTheme.darkMuted : AppTheme.lightMuted,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: esOscuro
                  ? AppTheme.darkTextSecondary
                  : AppTheme.lightTextSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            valor,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}