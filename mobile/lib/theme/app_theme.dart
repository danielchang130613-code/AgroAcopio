import 'package:flutter/material.dart';

/// ============================================================================
/// TEMA VISUAL "DASHBOARD DORADO" — AGROACOPIO MOBILE
/// Paleta inspirada en dashboards modernos: panel lateral oscuro + tarjetas
/// blancas flotantes + acento dorado.
/// ============================================================================
class AppTheme {
  // ---- Paleta clara (dashboard) --------------------------------------------
  static const Color lightBgMain      = Color(0xFFEDF1F2); // fondo gris azulado
  static const Color lightSurface     = Color(0xFFFFFFFF); // tarjetas
  static const Color lightMuted       = Color(0xFFF4F6F7);
  static const Color lightBorder      = Color(0xFFE3E8EA);
  static const Color lightTextPrimary = Color(0xFF2F3E46);
  static const Color lightTextSecondary = Color(0xFF7A8A90);

  // ---- Panel lateral oscuro (sidebar) --------------------------------------
  static const Color sidebarBg        = Color(0xFF2F3E46);
  static const Color sidebarBgDeep    = Color(0xFF26333A);
  static const Color sidebarText      = Color(0xFFD9E0E2);
  static const Color sidebarTextMuted = Color(0xFF9DA9AE);
  static const Color sidebarDivider   = Color(0xFF3C4C53);

  // ---- Paleta oscura (modo noche) ------------------------------------------
  static const Color darkBgMain      = Color(0xFF1B2225);
  static const Color darkSurface     = Color(0xFF232C30);
  static const Color darkMuted       = Color(0xFF2E383D);
  static const Color darkBorder      = Color(0xFF3A474D);
  static const Color darkTextPrimary = Color(0xFFEDF1F2);
  static const Color darkTextSecondary = Color(0xFF9DA9AE);

  // ---- Acentos --------------------------------------------------------------
  static const Color accentGold      = Color(0xFFD9A21B); // dorado principal
  static const Color accentGoldSoft  = Color(0xFFF2E3BC); // dorado pastel
  static const Color accentSage      = Color(0xFF8B9D83);
  static const Color accentRose      = Color(0xFFB5838D);
  static const Color accentSlate     = Color(0xFF7D8CA3);
  static const Color accentTeal      = Color(0xFF4E7C80);

  static ThemeData construirTemaClaro() {
    const scheme = ColorScheme.light(
      primary: accentGold,
      onPrimary: Colors.white,
      secondary: sidebarBg,
      onSecondary: Colors.white,
      error: accentRose,
      onError: Colors.white,
      surface: lightSurface,
      onSurface: lightTextPrimary,
      outline: lightBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: lightBgMain,
      visualDensity: VisualDensity.compact,
      fontFamily: 'Roboto',
      dividerColor: lightBorder,
      appBarTheme: const AppBarTheme(
        backgroundColor: sidebarBg,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 52,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          fontFamily: 'Roboto',
          letterSpacing: 0.3,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightMuted,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: accentGold, width: 1.4),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentGold,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: lightTextPrimary,
          side: const BorderSide(color: lightBorder),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentGold,
          textStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  static ThemeData construirTemaOscuro() {
    const scheme = ColorScheme.dark(
      primary: accentGold,
      onPrimary: Colors.black,
      secondary: sidebarBg,
      onSecondary: Colors.white,
      error: Color(0xFFC896A0),
      onError: Colors.black,
      surface: darkSurface,
      onSurface: darkTextPrimary,
      outline: darkBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: darkBgMain,
      visualDensity: VisualDensity.compact,
      fontFamily: 'Roboto',
      dividerColor: darkBorder,
      appBarTheme: const AppBarTheme(
        backgroundColor: sidebarBgDeep,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 52,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          fontFamily: 'Roboto',
          letterSpacing: 0.3,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkMuted,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: accentGold, width: 1.4),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentGold,
          foregroundColor: Colors.black,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: darkTextPrimary,
          side: const BorderSide(color: darkBorder),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentGold,
          textStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// ============================================================================
/// Tarjeta blanca flotante con sombra suave — base del dashboard.
/// ============================================================================
class PanelMate extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;
  final bool elevated;

  const PanelMate({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = 14,
    this.elevated = true,
  });

  @override
  Widget build(BuildContext context) {
    final esOscuro = Theme.of(context).brightness == Brightness.dark;
    final bg = backgroundColor ??
        (esOscuro ? AppTheme.darkSurface : AppTheme.lightSurface);
    final borde = borderColor ??
        (esOscuro ? AppTheme.darkBorder : AppTheme.lightBorder);

    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borde, width: 1),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: esOscuro
                      ? Colors.black.withOpacity(0.35)
                      : const Color(0xFF2F3E46).withOpacity(0.06),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}

/// ============================================================================
/// Pill / chip de filtro redondeado con estado activo en dorado.
/// ============================================================================
class PillChip extends StatelessWidget {
  final String label;
  final bool activo;
  final IconData? icono;
  final VoidCallback? onTap;

  const PillChip({
    super.key,
    required this.label,
    this.activo = false,
    this.icono,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final esOscuro = Theme.of(context).brightness == Brightness.dark;

    final bg = activo
        ? AppTheme.accentGold
        : (esOscuro ? AppTheme.darkMuted : AppTheme.lightMuted);
    final fg = activo
        ? (esOscuro ? Colors.black : Colors.white)
        : (esOscuro ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: activo
                ? AppTheme.accentGold
                : (esOscuro ? AppTheme.darkBorder : AppTheme.lightBorder),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icono != null) ...[
              Icon(icono, size: 14, color: fg),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ============================================================================
/// Etiqueta compacta para etapa de lote (mismos tonos pastel).
/// ============================================================================
class EtapaBadge extends StatelessWidget {
  final String estado;
  const EtapaBadge({super.key, required this.estado});

  static String textoEtapa(String estado) {
    switch (estado) {
      case 'anunciado':  return 'Anunciado';
      case 'recibido':   return 'Recibido';
      case 'en_control': return 'En control';
      case 'aceptado':   return 'Aceptado';
      case 'rechazado':  return 'Rechazado';
      case 'cancelado':  return 'Cancelado';
      default:           return estado;
    }
  }

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;

    Color fondo;
    Color texto;
    Color borde;

    switch (estado) {
      case 'anunciado':
        fondo = oscuro ? const Color(0xFF3A3630) : const Color(0xFFF6EFDD);
        texto = oscuro ? const Color(0xFFE7D8B4) : const Color(0xFF7A5D14);
        borde = oscuro ? const Color(0xFFB8985A) : const Color(0xFFD9A21B);
        break;
      case 'recibido':
        fondo = oscuro ? const Color(0xFF2A323A) : const Color(0xFFE4EAF0);
        texto = oscuro ? const Color(0xFFC6D3E3) : const Color(0xFF3A4B62);
        borde = oscuro ? const Color(0xFF93A3BC) : const Color(0xFF7D8CA3);
        break;
      case 'en_control':
        fondo = oscuro ? const Color(0xFF3B3023) : const Color(0xFFF2E6D5);
        texto = oscuro ? const Color(0xFFEBD0AE) : const Color(0xFF664B29);
        borde = oscuro ? const Color(0xFFCFA878) : const Color(0xFFBA9364);
        break;
      case 'aceptado':
        fondo = oscuro ? const Color(0xFF293327) : const Color(0xFFE3EBE0);
        texto = oscuro ? const Color(0xFFC5D7BE) : const Color(0xFF394A33);
        borde = oscuro ? const Color(0xFF98AC90) : const Color(0xFF8B9D83);
        break;
      case 'rechazado':
        fondo = oscuro ? const Color(0xFF3B282C) : const Color(0xFFF1E2E5);
        texto = oscuro ? const Color(0xFFE8C2C9) : const Color(0xFF6B3C46);
        borde = oscuro ? const Color(0xFFC896A0) : const Color(0xFFB5838D);
        break;
      default:
        fondo = oscuro ? const Color(0xFF32302D) : const Color(0xFFE7E4E0);
        texto = oscuro ? const Color(0xFFCFCAC4) : const Color(0xFF4F4B47);
        borde = oscuro ? const Color(0xFFA39D96) : const Color(0xFF96908A);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borde, width: 0.9),
      ),
      child: Text(
        textoEtapa(estado),
        style: TextStyle(
          color: texto,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

/// ============================================================================
/// Encabezado tipo "dashboard" con título pequeño en mayúsculas y subtítulo.
/// ============================================================================
class SectionHeader extends StatelessWidget {
  final String titulo;
  final String? subtitulo;
  final Widget? trailing;

  const SectionHeader({
    super.key,
    required this.titulo,
    this.subtitulo,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colorSec = Theme.of(context).brightness == Brightness.dark
        ? AppTheme.darkTextSecondary
        : AppTheme.lightTextSecondary;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo.toUpperCase(),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: colorSec,
                  letterSpacing: 1.2,
                ),
              ),
              if (subtitulo != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitulo!,
                  style: TextStyle(fontSize: 11.5, color: colorSec),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}