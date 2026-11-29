// Tema visual do Saldo+.
// Inspirado nos modelos escolhidos: roxo vibrante como cor da marca,
// cartões brancos muito arredondados, fundo lilás muito claro e
// barra de navegação inferior com botão central em destaque.
import 'package:material_ui/material_ui.dart';

/// Paleta fixa da marca e cores de estado.
class Cores {
  Cores._();

  // Marca
  static const roxo = Color(0xFF6C3DF4);
  static const roxoEscuro = Color(0xFF2A1A66);
  static const roxoProfundo = Color(0xFF1B1140);
  static const lilas = Color(0xFFEEE9FF);
  static const lilasMedio = Color(0xFFD8CCFF);
  static const lilasForte = Color(0xFFB7A3FF);

  // Estado (definidas no enunciado)
  static const verde = Color(0xFF2E7D32);
  static const amarelo = Color(0xFFF9A825);
  static const vermelho = Color(0xFFC62828);
  static const dourado = Color(0xFFC9A227);

  // Neutros (modo claro)
  static const fundoClaro = Color(0xFFF5F3FB);
  static const textoClaro = Color(0xFF17142B);
  static const mutedClaro = Color(0xFF8A86A0);

  // Neutros (modo escuro)
  static const fundoEscuro = Color(0xFF110E1C);
  static const superficieEscura = Color(0xFF1C1830);
  static const cartaoEscuro = Color(0xFF262040);

  /// Cores sugeridas para categorias e botões rápidos.
  static const paleta = <Color>[
    Color(0xFF6C3DF4),
    Color(0xFF8E6CF7),
    Color(0xFF2A1A66),
    Color(0xFF2E7D32),
    Color(0xFF00897B),
    Color(0xFF1E88E5),
    Color(0xFFF9A825),
    Color(0xFFEF6C00),
    Color(0xFFC62828),
    Color(0xFFD81B60),
    Color(0xFF6D4C41),
    Color(0xFF546E7A),
  ];
}

/// Raio padrão dos cartões (os modelos usam cantos bem arredondados).
const double kRaio = 24;

class AppTheme {
  AppTheme._();

  static ThemeData claro() => _base(Brightness.light);
  static ThemeData escuro() => _base(Brightness.dark);

  static ThemeData _base(Brightness b) {
    final escuro = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: Cores.roxo, brightness: b).copyWith(
      primary: escuro ? Cores.lilasForte : Cores.roxo,
      onPrimary: escuro ? Cores.roxoProfundo : Colors.white,
      surface: escuro ? Cores.superficieEscura : Colors.white,
      onSurface: escuro ? const Color(0xFFF0EDFA) : Cores.textoClaro,
      onSurfaceVariant: escuro ? const Color(0xFFA9A3C2) : Cores.mutedClaro,
      surfaceContainerHighest: escuro ? Cores.cartaoEscuro : Cores.lilas,
      surfaceContainerHigh: escuro ? Cores.cartaoEscuro : const Color(0xFFF1EEF9),
      error: Cores.vermelho,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      scaffoldBackgroundColor: escuro ? Cores.fundoEscuro : Cores.fundoClaro,
      fontFamily: 'Roboto',
      // Emojis coloridos em qualquer texto (no Android o sistema já os fornece).
      fontFamilyFallback: const ['NotoColorEmoji'],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: scheme.onSurface,
        titleTextStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRaio)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: escuro ? Cores.cartaoEscuro : const Color(0xFFF3F0FB),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide.none,
        backgroundColor: escuro ? Cores.cartaoEscuro : Colors.white,
        selectedColor: escuro ? Cores.lilasForte : Cores.roxo,
        labelStyle: TextStyle(
          fontFamily: 'Roboto',
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: 'Roboto',
          color: escuro ? Cores.roxoProfundo : Colors.white,
          fontWeight: FontWeight.w600,
        ),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Cores.roxoProfundo,
        contentTextStyle: const TextStyle(fontFamily: 'Roboto', color: Colors.white, fontSize: 15),
        actionTextColor: Cores.lilasForte,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        thumbColor: scheme.primary,
        inactiveTrackColor: escuro ? Cores.cartaoEscuro : Cores.lilasMedio,
      ),
      dividerTheme: DividerThemeData(
        color: escuro ? Colors.white10 : const Color(0xFFECE8F6),
        space: 1,
      ),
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
