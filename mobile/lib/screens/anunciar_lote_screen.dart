import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pocketbase/pocketbase.dart';
import '../services/pb_service.dart';
import '../theme/app_theme.dart';
import '../utils/calculos.dart';

/// ============================================================================
/// PANTALLA PARA ANUNCIAR UNA NUEVA ENTREGA — estilo dashboard
/// ============================================================================
class AnunciarLoteScreen extends StatefulWidget {
  final PbService pbService;
  final String productorId;
  final List<RecordModel> productos;

  const AnunciarLoteScreen({
    super.key,
    required this.pbService,
    required this.productorId,
    required this.productos,
  });

  @override
  State<AnunciarLoteScreen> createState() => _AnunciarLoteScreenState();
}

class _AnunciarLoteScreenState extends State<AnunciarLoteScreen> {
  final TextEditingController _cantidadCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  String? _productoId;
  late DateTime _fechaPrevista;
  final List<XFile> _fotos = [];
  final List<Uint8List> _miniaturas = [];
  bool _enviando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final ahora = DateTime.now();
    _fechaPrevista = DateTime(ahora.year, ahora.month, ahora.day);
    if (widget.productos.isNotEmpty) {
      _productoId = widget.productos.first.id;
    }
  }

  @override
  void dispose() {
    _cantidadCtrl.dispose();
    super.dispose();
  }

  String _fechaPrevistaISO() {
    final y = _fechaPrevista.year.toString().padLeft(4, '0');
    final m = _fechaPrevista.month.toString().padLeft(2, '0');
    final d = _fechaPrevista.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _seleccionarFecha() async {
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final elegida = await showDatePicker(
      context: context,
      initialDate: _fechaPrevista.isBefore(hoy) ? hoy : _fechaPrevista,
      firstDate: hoy,
      lastDate: hoy.add(const Duration(days: 180)),
    );
    if (elegida != null) setState(() => _fechaPrevista = elegida);
  }

  Future<void> _agregarFoto(ImageSource origen) async {
    if (_fotos.length >= 3) return;
    try {
      final archivo = await _picker.pickImage(
        source: origen,
        maxWidth: 1280,
        imageQuality: 82,
      );
      if (archivo == null) return;
      final bytes = await archivo.readAsBytes();
      if (!mounted) return;
      setState(() {
        _fotos.add(archivo);
        _miniaturas.add(bytes);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo obtener la imagen: $e');
    }
  }

  void _quitarFoto(int idx) {
    setState(() {
      _fotos.removeAt(idx);
      _miniaturas.removeAt(idx);
    });
  }

  Future<void> _enviarAnuncio() async {
    if (_productoId == null || _productoId!.isEmpty) {
      setState(() => _error = 'Selecciona un producto.');
      return;
    }
    final cant =
        double.tryParse(_cantidadCtrl.text.trim().replaceAll(',', '.'));
    if (cant == null || cant <= 0) {
      setState(() => _error = 'Ingresa una cantidad estimada mayor que cero.');
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      final loteCreado = await widget.pbService.anunciarEntrega(
        productorId: widget.productorId,
        productoId: _productoId!,
        cantidadEstimada: cant,
        fechaPrevistaISO: _fechaPrevistaISO(),
        fotosSeleccionadas: _fotos,
      );
      if (!mounted) return;
      Navigator.of(context).pop(loteCreado);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = PbService.formatearError(err);
        _enviando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Anunciar entrega')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: PanelMate(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader(
                titulo: 'Nueva entrega',
                subtitulo: 'Completa los datos y adjunta fotos',
              ),
              const SizedBox(height: 18),
              const Text(
                'Producto a entregar *',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _productoId,
                items: widget.productos
                    .map(
                      (pr) => DropdownMenuItem<String>(
                        value: pr.id,
                        child: Text(
                          '${pr.getStringValue('nombre')} (${CalculosCentro.formatearMoneda(pr.getDoubleValue('precioKilo'))}/kg)',
                          style: const TextStyle(fontSize: 13.5),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _productoId = val),
              ),
              const SizedBox(height: 14),
              const Text(
                'Cantidad estimada (kg) *',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _cantidadCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  hintText: 'Ej. 95',
                  suffixText: 'kg',
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Fecha prevista de llegada *',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: _seleccionarFecha,
                icon: const Icon(Icons.calendar_today_outlined, size: 17),
                label: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    CalculosCentro.formatearFecha(_fechaPrevistaISO()),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Fotografías (${_fotos.length}/3)',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  PillChip(
                    label: 'GALERÍA',
                    icono: Icons.photo_library_outlined,
                    onTap: _fotos.length >= 3
                        ? null
                        : () => _agregarFoto(ImageSource.gallery),
                  ),
                  const SizedBox(width: 8),
                  PillChip(
                    label: 'CÁMARA',
                    icono: Icons.photo_camera_outlined,
                    onTap: _fotos.length >= 3
                        ? null
                        : () => _agregarFoto(ImageSource.camera),
                  ),
                ],
              ),
              if (_miniaturas.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(_miniaturas.length, (i) {
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(
                            _miniaturas[i],
                            width: 86,
                            height: 70,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          right: 2,
                          top: 2,
                          child: InkWell(
                            onTap: () => _quitarFoto(i),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close,
                                  size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppTheme.accentRose.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.accentRose),
                  ),
                  child: Text(
                    _error!,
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
                onPressed: _enviando ? null : _enviarAnuncio,
                icon: _enviando
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_outlined, size: 17),
                label: Text(
                  _enviando
                      ? 'ENVIANDO...'
                      : 'CONFIRMAR Y OBTENER CÓDIGO',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}