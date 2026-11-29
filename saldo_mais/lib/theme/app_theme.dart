// Tema visual do Saldo+, baseado no modelo roxo escolhido:
// fundo claro e limpo, cartões cinza muito claros, cartão de saldo em lilás
// suave, roxo apenas como cor de destaque, tipografia Inter e ícones de linha.
import 'package:material_ui/material_ui.dart';

/// Paleta.
class Cores {
  Cores._();

  // Marca
  static const roxo = Color(0xFF6B3DF5);
  static const roxoEscuro = Color(0xFF4A22C9);
  static const roxoProfundo = Color(0xFF1E1340);
  static const lilas = Color(0xFFF1ECFF);
  static const lilasMedio = Color(0xFFE2D9FF);
  static const lilasForte = Color(0xFFB9A6FF);
  static const pessego = Color(0xFFFFF4EE);

  // Texto e superfícies (claro)
  static const tinta = Color(0xFF15141A);
  static const muted = Color(0xFF8B8A96);
  static const fundo = Color(0xFFFFFFFF);
  static const cinza = Color(0xFFF5F5F8); // cartões e linhas
  static const cinzaMedio = Color(0xFFEDEDF2);
  static const linha = Color(0xFFEBEBF0);

  // Estado (tons sóbrios)
  static const verde = Color(0xFF16A34A);
  static const amarelo = Color(0xFFE6A100);
  static const vermelho = Color(0xFFE5484D);
  static const dourado = Color(0xFFC9A227);

  // Escuro
  static const fundoEscuro = Color(0xFF0F0E14);
  static const superficieEscura = Color(0xFF17161F);
  static const cartaoEscuro = Color(0xFF201E2B);

  // Compatibilidade com código antigo.
  static const fundoClaro = fundo;
  static const textoClaro = tinta;
  static const mutedClaro = muted;

  /// Cores para gráficos e categorias: variações de roxo + neutros.
  static const paleta = <Color>[
    Color(0xFF6B3DF5),
    Color(0xFF9C7BFF),
    Color(0xFF3B1FA3),
    Color(0xFFC9B8FF),
    Color(0xFF241A4D),
    Color(0xFF7E6BB3),
    Color(0xFFB0A8C9),
    Color(0xFF4F4A63),
    Color(0xFF16A34A),
    Color(0xFFE6A100),
    Color(0xFFE5484D),
    Color(0xFF2563EB),
  ];

  /// Gradiente do cartão de saldo (lilás → pêssego muito claro).
  static const gradienteSaldo = LinearGradient(
    colors: [Color(0xFFFFF6F1), Color(0xFFEDE6FF), Color(0xFFD9CCFF)],
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    stops: [0, 0.55, 1],
  );

  /// Gradiente dos cartões de atividade/estatística.
  static const gradienteLilas = LinearGradient(
    colors: [Color(0xFFEDE7FF), Color(0xFFDCD1FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Raios e espaçamentos.
const double kRaio = 22;
const double kGutter = 20;

class AppTheme {
  AppTheme._();

  static ThemeData claro() => _base(Brightness.light);
  static ThemeData escuro() => _base(Brightness.dark);

  static ThemeData _base(Brightness b) {
    final escuro = b == Brightness.dark;
    final texto = escuro ? const Color(0xFFF2F1F7) : Cores.tinta;
    final muted = escuro ? const Color(0xFF9D9BAA) : Cores.muted;
    final scheme = ColorScheme.fromSeed(seedColor: Cores.roxo, brightness: b).copyWith(
      primary: escuro ? const Color(0xFF9C7BFF) : Cores.roxo,
      onPrimary: Colors.white,
      secondary: Cores.roxoEscuro,
      surface: escuro ? Cores.superficieEscura : Colors.white,
      onSurface: texto,
      onSurfaceVariant: muted,
      surfaceContainerHighest: escuro ? Cores.cartaoEscuro : Cores.cinza,
      surfaceContainerHigh: escuro ? Cores.cartaoEscuro : Cores.cinza,
      surfaceContainer: escuro ? Cores.cartaoEscuro : Cores.cinza,
      outlineVariant: escuro ? const Color(0xFF2C2A38) : Cores.linha,
      error: Cores.vermelho,
    );

    TextStyle t(double s, FontWeight w, [Color? c]) =>
        TextStyle(fontFamily: 'Inter', fontSize: s, fontWeight: w, color: c ?? texto, height: 1.25);

    final textTheme = TextTheme(
      displaySmall: t(30, FontWeight.w700),
      headlineMedium: t(26, FontWeight.w700),
      headlineSmall: t(22, FontWeight.w700),
      titleLarge: t(19, FontWeight.w700),
      titleMedium: t(16, FontWeight.w600),
      titleSmall: t(14, FontWeight.w600),
      bodyLarge: t(16, FontWeight.w400),
      bodyMedium: t(14.5, FontWeight.w400),
      bodySmall: t(12.5, FontWeight.w400, muted),
      labelLarge: t(15, FontWeight.w600),
      labelMedium: t(13, FontWeight.w500),
      labelSmall: t(11.5, FontWeight.w500, muted),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      fontFamily: 'Inter',
      textTheme: textTheme,
      scaffoldBackgroundColor: escuro ? Cores.fundoEscuro : Cores.fundo,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: escuro ? Cores.fundoEscuro : Cores.fundo,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: texto,
        titleTextStyle: t(18, FontWeight.w700),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRaio)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: t(16, FontWeight.w600),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          side: BorderSide(color: scheme.outlineVariant, width: 1.4),
          foregroundColor: texto,
          textStyle: t(16, FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 44),
          foregroundColor: scheme.primary,
          textStyle: t(14, FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: escuro ? Cores.cartaoEscuro : Cores.cinza,
        labelStyle: t(14.5, FontWeight.w400, muted),
        floatingLabelStyle: t(13, FontWeight.w600, scheme.primary),
        hintStyle: t(14.5, FontWeight.w400, muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: scheme.surface,
        selectedColor: scheme.primary,
        labelStyle: t(13.5, FontWeight.w500),
        secondaryLabelStyle: t(13.5, FontWeight.w600, Colors.white),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1C1B22),
        contentTextStyle: t(14.5, FontWeight.w500, Colors.white),
        actionTextColor: const Color(0xFFB9A6FF),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: scheme.outlineVariant,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: t(19, FontWeight.w700),
        contentTextStyle: t(14.5, FontWeight.w400, muted),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? scheme.primary : scheme.outlineVariant,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        thumbColor: scheme.primary,
        inactiveTrackColor: escuro ? Cores.cartaoEscuro : Cores.lilasMedio,
        trackHeight: 6,
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: t(15, FontWeight.w600),
        subtitleTextStyle: t(12.5, FontWeight.w400, muted),
        iconColor: texto,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1, thickness: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
      ),
    );
  }
}

/// Cor de estado a partir de uma fração gasto/limite.
Color corEstado(double fracao) {
  if (fracao > 1.0) return Cores.vermelho;
  if (fracao > 0.8) return Cores.amarelo;
  return Cores.verde;
}
