// Teste de fumo da interface: desenha os ecrãs principais com dados de
// exemplo e falha se houver erros de layout (overflow, exceções).
// Com a variável de ambiente CAPTURAS=<pasta>, guarda capturas PNG.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:saldo_mais/database/db.dart';
import 'package:saldo_mais/database/repo.dart';
import 'package:saldo_mais/screens/conquistas_screen.dart';
import 'package:saldo_mais/screens/home_shell.dart';
import 'package:saldo_mais/screens/internet_screen.dart';
import 'package:saldo_mais/screens/onboarding_screen.dart';
import 'package:saldo_mais/screens/pausa_screen.dart';
import 'package:saldo_mais/services/app_state.dart';
import 'package:saldo_mais/services/dados_teste.dart';
import 'package:saldo_mais/theme/app_theme.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _pasta = Platform.environment['CAPTURAS'];
final _chave = GlobalKey();

Future<void> _carregarFontes() async {
  Future<void> fonte(String familia, List<String> ficheiros) async {
    final l = FontLoader(familia);
    for (final f in ficheiros) {
      if (File(f).existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
      }
    }
    await l.load();
  }

  const roboto = '/opt/flutter/bin/cache/artifacts/material_fonts';
  await fonte('Roboto', [
    for (final p in ['Regular', 'Medium', 'Bold', 'Black']) '$roboto/Roboto-$p.ttf',
  ]);
  await fonte('MaterialIcons', ['$roboto/MaterialIcons-Regular.otf']);
  await fonte('PhosphorBold', ['assets/fonts/Phosphor-Bold.ttf']);
  await fonte('PhosphorFill', ['assets/fonts/Phosphor-Fill.ttf']);
  // No telemóvel os emojis vêm do sistema; aqui carregamos a Noto Color Emoji.
  await fonte('NotoColorEmoji', ['/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf']);
}

Future<void> _capturar(WidgetTester tester, String nome) async {
  // Deixa terminar as animações de entrada antes da captura.
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  if (_pasta == null) return;
  await tester.runAsync(() async {
    final b = _chave.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_pasta!).createSync(recursive: true);
    File('${_pasta!}/$nome.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Widget _app(AppState s, Widget home, {bool escuro = false}) => ChangeNotifierProvider.value(
  value: s,
  child: RepaintBoundary(
    key: _chave,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: escuro ? AppTheme.escuro() : AppTheme.claro(),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('pt', 'PT')],
      locale: const Locale('pt', 'PT'),
      home: home,
    ),
  ),
);

/// Deixa terminar as consultas reais à base de dados (FutureBuilders).
Future<void> _esperar(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  sqfliteFfiInit();
  late AppState s;

  testWidgets('ecrãs principais desenham sem erros', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // Sombras reais (por defeito os testes desenham-nas sólidas).
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    await tester.runAsync(() async {
      await _carregarFontes();
      final db = await abrirBaseDados(fabrica: databaseFactoryFfi, caminho: inMemoryDatabasePath);
      s = AppState(Repo(db), relogio: () => DateTime(2026, 11, 26, 13, 40));
      await s.carregar();
      await carregarDadosTeste(s);
      s.consumirConquistas();
    });

    // Ecrã Hoje.
    await tester.pumpWidget(_app(s, const HomeShell(ouvirWidget: false)));
    await _esperar(tester);
    await _capturar(tester, '1_hoje');
    expect(find.text('Podes gastar hoje'), findsOneWidget);

    // Hoje (parte de baixo).
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
    await tester.pump();
    await _capturar(tester, '2_hoje_baixo');

    // Orçamento › Categorias.
    await tester.tap(find.text('Orçamento').last);
    await _esperar(tester);
    await _capturar(tester, '3_orcamento');

    // Orçamento › Metas.
    await tester.tap(find.text('Metas'));
    await _esperar(tester);
    await _capturar(tester, '4_metas');

    // Orçamento › Reserva.
    await tester.tap(find.text('Reserva'));
    await _esperar(tester);
    await _capturar(tester, '5_reserva');

    // Resumo.
    await tester.tap(find.text('Resumo').last);
    await _esperar(tester);
    await _capturar(tester, '6_resumo');

    // Mais.
    await tester.tap(find.text('Mais').last);
    await _esperar(tester);
    await _capturar(tester, '7_mais');

    // Internet.
    await tester.pumpWidget(_app(s, const InternetScreen()));
    await _esperar(tester);
    await _capturar(tester, '8_internet');

    // Modo Pausa.
    await tester.pumpWidget(_app(s, const PausaScreen(valor: 25)));
    await tester.pump(const Duration(seconds: 3));
    await _capturar(tester, '9_pausa');

    // Conquistas.
    await tester.pumpWidget(_app(s, const ConquistasScreen()));
    await _esperar(tester);
    await _capturar(tester, '10_conquistas');

    // Modo escuro (árvore nova, para não animar a troca de tema).
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(s, const HomeShell(ouvirWidget: false), escuro: true));
    await _esperar(tester);
    await _capturar(tester, '11_hoje_escuro');

    // Configuração inicial.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(s, OnboardingScreen(aoTerminar: () {})));
    await tester.pump();
    await _capturar(tester, '12_onboarding');

    // Limpa os temporizadores pendentes (contagem do Modo Pausa, etc.).
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  });
}
