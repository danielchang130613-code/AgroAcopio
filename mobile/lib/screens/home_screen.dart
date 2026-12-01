import 'dart:async';
import 'package:flutter/material.dart';
import 'package:pocketbase/pocketbase.dart';
import '../services/cache_service.dart';
import '../services/pb_service.dart';
import '../theme/app_theme.dart';
import '../utils/calculos.dart';
import 'anunciar_lote_screen.dart';
import 'mi_cuenta_tab.dart';
import 'mis_lotes_tab.dart';
import 'precios_tab.dart';

/// ============================================================================
/// PANTALLA PRINCIPAL — estilo dashboard con sidebar oscura
/// ============================================================================
class HomeScreen extends StatefulWidget {
  final PbService pbService;
  final SnapshotProductorOffline snapshotInicial;
  final bool enLineaInicial;
  final bool esModoOscuro;
  final VoidCallback onAlternarTema;
  final Future<void> Function() onCambiarProductor;

  const HomeScreen({
    super.key,
    required this.pbService,
    required this.snapshotInicial,
    required this.enLineaInicial,
    required this.esModoOscuro,
    required this.onAlternarTema,
    required this.onCambiarProductor,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late SnapshotProductorOffline _datos;
  late bool _enLinea;
  bool _sincronizando = false;
  bool _peticionEnCurso = false;
  int _indiceTab = 0;

  void Function()? _quitarOyente;
  Timer? _vigilanteConexion;

  @override
  void initState() {
    super.initState();
    _datos = widget.snapshotInicial;
    _enLinea = widget.enLineaInicial;
    _configurarTiempoReal();
    _vigilanteConexion = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _verificarConexion(),
    );
  }

  @override
  void dispose() {
    _vigilanteConexion?.cancel();
    _quitarOyente?.call();
    super.dispose();
  }

  Future<void> _configurarTiempoReal() async {
    final quitar = await widget.pbService.agregarOyenteTiempoReal(() {
      if (mounted) _sincronizarConServidor(silencioso: true);
    });
    if (!mounted) {
      quitar();
      return;
    }
    _quitarOyente = quitar;
  }

  Future<void> _verificarConexion() async {
    if (!mounted || _peticionEnCurso) return;
    if (!_enLinea) {
      await _sincronizarConServidor(silencioso: true);
      return;
    }
    final disponible = await widget.pbService.servidorDisponible();
    if (!mounted) return;
    if (!disponible) setState(() => _enLinea = false);
  }

  Future<void> _sincronizarConServidor({bool silencioso = false}) async {
    if (_peticionEnCurso) return;
    _peticionEnCurso = true;
    if (!silencioso) setState(() => _sincronizando = true);

    final codigo = _datos.productor.getStringValue('codigo');
    try {
      final fresco = await widget.pbService.sincronizarDatosProductor(codigo);
      final estabaOffline = !_enLinea;
      if (!mounted) return;
      setState(() {
        _datos = fresco;
        _enLinea = true;
        _sincronizando = false;
      });
      if (estabaOffline) {
        await widget.pbService.reconectarTiempoReal();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enLinea = false;
        _sincronizando = false;
      });
    } finally {
      _peticionEnCurso = false;
    }
  }

  Future<void> _abrirAnunciarEntrega() async {
    if (!_enLinea) return;
    final nuevoLote = await Navigator.of(context).push<RecordModel>(
      MaterialPageRoute(
        builder: (_) => AnunciarLoteScreen(
          pbService: widget.pbService,
          productorId: _datos.productor.id,
          productos: _datos.productos,
        ),
      ),
    );
    if (nuevoLote != null && mounted) {
      await _sincronizarConServidor();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Entrega anunciada'),
          content: Text(
            'Tu anuncio fue registrado correctamente.\n\nCódigo asignado por el servidor:\n${nuevoLote.getStringValue('codigo')}',
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('ENTENDIDO'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final mapaProductos = <String, RecordModel>{
      for (final p in _datos.productos) p.id: p,
    };
    final eventosPorLote = <String, List<RecordModel>>{};
    for (final ev in _datos.eventos) {
      eventosPorLote.putIfAbsent(ev.getStringValue('lote'), () => []).add(ev);
    }
    final codigoProd = _datos.productor.getStringValue('codigo');
    final nombreProd = _datos.productor.getStringValue('nombre');

    final tabs = [
      MisLotesTab(
        pbService: widget.pbService,
        lotes: _datos.lotes,
        mapaProductos: mapaProductos,
        eventosPorLote: eventosPorLote,
        enLinea: _enLinea,
        onAnunciarEntrega: _abrirAnunciarEntrega,
        onCambioRealizado: () =>
            _sincronizarConServidor(silencioso: false),
      ),
      MiCuentaTab(
        lotes: _datos.lotes,
        pagos: _datos.pagos,
        mapaProductos: mapaProductos,
      ),
      PreciosTab(productos: _datos.productos),
    ];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: LayoutBuilder(builder: (context, c) {
          final esAncho = c.maxWidth >= 760;

          return Row(
            children: [
              if (esAncho) _Sidebar(
                nombre: nombreProd,
                codigo: codigoProd,
                enLinea: _enLinea,
                indice: _indiceTab,
                onSeleccion: (i) => setState(() => _indiceTab = i),
                onAlternarTema: widget.onAlternarTema,
                esModoOscuro: widget.esModoOscuro,
                onCambiarProductor:
                    _enLinea ? widget.onCambiarProductor : null,
              ),
              Expanded(
                child: Column(
                  children: [
                    // Barra superior
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                      child: Row(
                        children: [
                          if (!esAncho)
                            const Padding(
                              padding: EdgeInsets.only(right: 8),
                              child: Icon(Icons.agriculture_outlined,
                                  color: AppTheme.accentGold, size: 24),
                            ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nombreProd.toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '$codigoProd · ${_enLinea ? "En línea · tiempo real" : "Modo sin conexión"}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: _enLinea
                                        ? AppTheme.lightTextSecondary
                                        : AppTheme.accentRose,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Sincronizar ahora',
                            onPressed: _sincronizando
                                ? null
                                : () => _sincronizarConServidor(
                                    silencioso: false),
                            icon: _sincronizando
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.sync, size: 20),
                          ),
                          if (!esAncho) ...[
                            IconButton(
                              tooltip: widget.esModoOscuro
                                  ? 'Modo claro'
                                  : 'Modo oscuro',
                              onPressed: widget.onAlternarTema,
                              icon: Icon(
                                widget.esModoOscuro
                                    ? Icons.light_mode_outlined
                                    : Icons.dark_mode_outlined,
                                size: 20,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Cambiar código de productor',
                              onPressed: _enLinea
                                  ? widget.onCambiarProductor
                                  : null,
                              icon: const Icon(Icons.logout, size: 20),
                            ),
                          ],
                        ],
                      ),
                    ),

                    if (!_enLinea)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness ==
                                  Brightness.dark
                              ? const Color(0xFF3B3023)
                              : const Color(0xFFF2E6D5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: const Color(0xFFBA9364)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.cloud_off_outlined,
                                size: 17, color: Color(0xFF8C6535)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Sin conexión: mostrando último dato guardado (${CalculosCentro.formatearFecha(_datos.fechaSincronizacion, conHora: true)}).',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? const Color(0xFFEBD0AE)
                                      : const Color(0xFF664B29),
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => _sincronizarConServidor(
                                  silencioso: false),
                              child: const Text('REINTENTAR'),
                            ),
                          ],
                        ),
                      ),

                    Expanded(
                      child: IndexedStack(
                        index: _indiceTab,
                        children: tabs,
                      ),
                    ),

                    if (!esAncho) _BottomNav(
                      indice: _indiceTab,
                      onSeleccion: (i) =>
                          setState(() => _indiceTab = i),
                    ),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
class _Sidebar extends StatelessWidget {
  final String nombre;
  final String codigo;
  final bool enLinea;
  final int indice;
  final ValueChanged<int> onSeleccion;
  final VoidCallback onAlternarTema;
  final bool esModoOscuro;
  final Future<void> Function()? onCambiarProductor;

  const _Sidebar({
    required this.nombre,
    required this.codigo,
    required this.enLinea,
    required this.indice,
    required this.onSeleccion,
    required this.onAlternarTema,
    required this.esModoOscuro,
    required this.onCambiarProductor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      color: AppTheme.sidebarBg,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.agriculture_outlined,
                  color: AppTheme.accentGold, size: 26),
              SizedBox(width: 8),
              Text(
                'AgroAcopio',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppTheme.sidebarBgDeep,
                child: Text(
                  nombre.isNotEmpty ? nombre[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: AppTheme.accentGold,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nombre,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      codigo,
                      style: const TextStyle(
                        color: AppTheme.sidebarTextMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          _SidebarItem(
            icono: Icons.inventory_2_outlined,
            label: 'MIS LOTES',
            activo: indice == 0,
            onTap: () => onSeleccion(0),
          ),
          _SidebarItem(
            icono: Icons.account_balance_wallet_outlined,
            label: 'MI CUENTA',
            activo: indice == 1,
            onTap: () => onSeleccion(1),
          ),
          _SidebarItem(
            icono: Icons.sell_outlined,
            label: 'PRECIOS',
            activo: indice == 2,
            onTap: () => onSeleccion(2),
          ),
          const Spacer(),
          const Divider(color: AppTheme.sidebarDivider, height: 20),
          _SidebarAction(
            icono: esModoOscuro
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
            label: esModoOscuro ? 'MODO CLARO' : 'MODO OSCURO',
            onTap: onAlternarTema,
          ),
          _SidebarAction(
            icono: Icons.logout,
            label: 'CAMBIAR PRODUCTOR',
            onTap: onCambiarProductor == null
                ? null
                : () => onCambiarProductor!(),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: enLinea
                      ? AppTheme.accentSage
                      : AppTheme.accentRose,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                enLinea ? 'Conectado' : 'Sin conexión',
                style: const TextStyle(
                  color: AppTheme.sidebarTextMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final IconData icono;
  final String label;
  final bool activo;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.icono,
    required this.label,
    required this.activo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: activo ? AppTheme.accentGold : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(
                  icono,
                  size: 18,
                  color: activo ? Colors.black : AppTheme.sidebarText,
                ),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: activo ? Colors.black : AppTheme.sidebarText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarAction extends StatelessWidget {
  final IconData icono;
  final String label;
  final VoidCallback? onTap;

  const _SidebarAction({
    required this.icono,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        child: Row(
          children: [
            Icon(icono, size: 16, color: AppTheme.sidebarTextMuted),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: onTap == null
                    ? AppTheme.sidebarTextMuted.withOpacity(0.5)
                    : AppTheme.sidebarText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int indice;
  final ValueChanged<int> onSeleccion;

  const _BottomNav({required this.indice, required this.onSeleccion});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
      child: Row(
        children: [
          for (final (i, item) in [
            (0, Icons.inventory_2_outlined, 'Mis Lotes'),
            (1, Icons.account_balance_wallet_outlined, 'Mi Cuenta'),
            (2, Icons.sell_outlined, 'Precios'),
          ].indexed)
            Expanded(
              child: GestureDetector(
                onTap: () => onSeleccion(item.$1),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: indice == item.$1
                        ? AppTheme.accentGold
                        : (Theme.of(context).brightness ==
                                Brightness.dark
                            ? AppTheme.darkMuted
                            : AppTheme.lightMuted),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.$2,
                        size: 18,
                        color: indice == item.$1
                            ? Colors.black
                            : (Theme.of(context).brightness ==
                                    Brightness.dark
                                ? AppTheme.darkTextPrimary
                                : AppTheme.lightTextPrimary),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.$3.toUpperCase(),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: indice == item.$1
                              ? Colors.black
                              : (Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? AppTheme.darkTextPrimary
                                  : AppTheme.lightTextPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}