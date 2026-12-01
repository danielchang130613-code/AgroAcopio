import 'package:flutter/material.dart';
import '../services/cache_service.dart';
import '../services/pb_service.dart';
import '../theme/app_theme.dart';

/// ============================================================================
/// PANTALLA DE ACCESO POR CÓDIGO DE PRODUCTOR — estilo dashboard
/// ============================================================================
class AccesoScreen extends StatefulWidget {
  final PbService pbService;
  final bool esModoOscuro;
  final VoidCallback onAlternarTema;
  final void Function(SnapshotProductorOffline datos, bool enLinea)
      onIngresoExitoso;

  const AccesoScreen({
    super.key,
    required this.pbService,
    required this.esModoOscuro,
    required this.onAlternarTema,
    required this.onIngresoExitoso,
  });

  @override
  State<AccesoScreen> createState() => _AccesoScreenState();
}

class _AccesoScreenState extends State<AccesoScreen> {
  final TextEditingController _codigoCtrl = TextEditingController();
  final TextEditingController _urlCtrl = TextEditingController();

  bool _mostrarConfigServidor = false;
  bool _cargando = false;
  String? _mensajeError;

  @override
  void initState() {
    super.initState();
    _urlCtrl.text = widget.pbService.baseUrl;
  }

  @override
  void dispose() {
    _codigoCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _ingresar() async {
    final codigo = _codigoCtrl.text.trim().toUpperCase();
    final nuevaUrl = _urlCtrl.text.trim();

    if (codigo.isEmpty) {
      setState(() => _mensajeError =
          'Ingresa tu código de productor (ejemplo: PROD-0001).');
      return;
    }
    if (nuevaUrl.isEmpty ||
        (!nuevaUrl.startsWith('http://') && !nuevaUrl.startsWith('https://'))) {
      setState(() => _mensajeError =
          'La URL del servidor debe comenzar con http:// o https://');
      return;
    }

    setState(() {
      _cargando = true;
      _mensajeError = null;
    });

    await CacheService.guardarUrlServidor(nuevaUrl);
    widget.pbService.actualizarUrl(nuevaUrl);

    try {
      final datos = await widget.pbService.sincronizarDatosProductor(codigo);
      await CacheService.guardarCodigoProductor(codigo);
      if (!mounted) return;
      widget.onIngresoExitoso(datos, true);
    } catch (err) {
      final cache = await CacheService.leerSnapshotProductor(codigo);
      if (cache != null) {
        await CacheService.guardarCodigoProductor(codigo);
        if (!mounted) return;
        widget.onIngresoExitoso(cache, false);
        return;
      }
      if (!mounted) return;
      setState(() {
        _mensajeError = PbService.formatearError(err);
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textoSec = Theme.of(context).brightness == Brightness.dark
        ? AppTheme.darkTextSecondary
        : AppTheme.lightTextSecondary;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: LayoutBuilder(builder: (context, c) {
          final esAncho = c.maxWidth >= 720;

          return Row(
            children: [
              // -------- Panel lateral oscuro tipo sidebar --------
              if (esAncho)
                Container(
                  width: 320,
                  color: AppTheme.sidebarBg,
                  padding: const EdgeInsets.all(26),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.agriculture_outlined,
                              color: AppTheme.accentGold, size: 30),
                          SizedBox(width: 10),
                          Text(
                            'AgroAcopio',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Panel del productor',
                        style: TextStyle(
                          color: AppTheme.sidebarTextMuted,
                          fontSize: 12,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.sidebarBgDeep,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.sidebarDivider),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.badge_outlined,
                                color: AppTheme.accentGold, size: 26),
                            const SizedBox(height: 10),
                            const Text(
                              'Identifícate con tu código',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'El código te lo entrega el centro de acopio en recepción.',
                              style: TextStyle(
                                color: AppTheme.sidebarTextMuted,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        '© AgroAcopio · Centro de acopio',
                        style: TextStyle(
                          color: AppTheme.sidebarTextMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),

              // -------- Contenido principal (tarjeta blanca) --------
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          if (!esAncho) ...[
                            const Icon(Icons.agriculture_outlined,
                                color: AppTheme.accentGold, size: 24),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'AgroAcopio',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ] else
                            const Spacer(),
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
                        ],
                      ),
                      const SizedBox(height: 8),

                      PanelMate(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SectionHeader(
                              titulo: 'Identificación del productor',
                              subtitulo:
                                  'Ingresa el código asignado por el centro de acopio.',
                            ),
                            const SizedBox(height: 18),
                            TextField(
                              controller: _codigoCtrl,
                              textCapitalization:
                                  TextCapitalization.characters,
                              decoration: const InputDecoration(
                                labelText: 'Código de productor',
                                hintText: 'Ej. PROD-0001',
                                prefixIcon:
                                    Icon(Icons.badge_outlined, size: 20),
                              ),
                              onSubmitted: (_) => _ingresar(),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final cod in [
                                  'PROD-0001',
                                  'PROD-0002',
                                  'PROD-0004',
                                  'PROD-0005',
                                ])
                                  PillChip(
                                    label: cod,
                                    activo: _codigoCtrl.text.toUpperCase() ==
                                        cod,
                                    onTap: () => setState(
                                        () => _codigoCtrl.text = cod),
                                  ),
                              ],
                            ),
                            if (_mensajeError != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? const Color(0xFF3B282C)
                                      : const Color(0xFFF1E2E5),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: AppTheme.accentRose),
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
                            const SizedBox(height: 18),
                            ElevatedButton.icon(
                              onPressed: _cargando ? null : _ingresar,
                              icon: _cargando
                                  ? const SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.login, size: 18),
                              label: Text(
                                _cargando ? 'CONECTANDO...' : 'ENTRAR',
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      PanelMate(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            InkWell(
                              onTap: () => setState(() => _mostrarConfigServidor =
                                  !_mostrarConfigServidor),
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 4),
                                child: Row(
                                  children: [
                                    const Icon(Icons.dns_outlined, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Servidor PocketBase: ${_urlCtrl.text}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Icon(
                                      _mostrarConfigServidor
                                          ? Icons.expand_less
                                          : Icons.expand_more,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (_mostrarConfigServidor) ...[
                              const SizedBox(height: 10),
                              TextField(
                                controller: _urlCtrl,
                                keyboardType: TextInputType.url,
                                decoration: const InputDecoration(
                                  labelText:
                                      'URL de PocketBase en tu PC Windows',
                                  hintText: 'http://192.168.1.45:8090',
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  PillChip(
                                    label: 'USB (adb reverse)',
                                    onTap: () => setState(() =>
                                        _urlCtrl.text =
                                            'http://127.0.0.1:8090'),
                                  ),
                                  PillChip(
                                    label: 'Emulador Android',
                                    onTap: () => setState(() =>
                                        _urlCtrl.text =
                                            'http://10.0.2.2:8090'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'En celular físico por Wi-Fi usa la IPv4 de tu PC Windows (ipconfig) e inicia pocketbase.exe serve --http=0.0.0.0:8090.',
                                style: TextStyle(
                                    fontSize: 11.5, color: textoSec),
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),
                      Text(
                        'Nota: Los productores no se registran desde la aplicación. Solicita tu alta y código en recepción del centro AgroAcopio.',
                        style: TextStyle(fontSize: 11.5, color: textoSec),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}