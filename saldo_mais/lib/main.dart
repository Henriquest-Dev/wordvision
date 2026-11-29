// Saldo+ — gestão financeira pessoal, 100% offline.
// Ponto de entrada: abre a base de dados, prepara notificações e widget,
// e decide entre configuração inicial, bloqueio por PIN e ecrã principal.
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'database/repo.dart';
import 'screens/bloqueio_screen.dart';
import 'screens/home_shell.dart';
import 'screens/questionario_screen.dart';
import 'services/app_state.dart';
import 'services/integridade.dart';
import 'services/notificacoes.dart';
import 'services/widget_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 1. Abre a base de dados com recuperação automática em caso de corrupção.
  final (db, avisoRecuperacao) = await abrirBaseDadosSegura();
  // 2. Verifica e repara as tabelas antes de qualquer leitura.
  final relatorio = await verificarEReparar(db);
  final estado = AppState(Repo(db))
    ..avisoArranque =
        avisoRecuperacao ??
        (relatorio.tudoOk
            ? null
            : 'Verificámos os teus dados e reparámos ${relatorio.reparacoes} problema(s).')
    ..aoAtualizar = (s) async {
      Notificacoes.reagendarEmBreve(s);
      await WidgetService.atualizar(s);
      // 3. Cópia automática diária na memória do telemóvel.
      await CopiasLocais.guardar(s.repo);
    }
    ..aoAlertar = Notificacoes.alertar;

  await Notificacoes.iniciar();
  await WidgetService.iniciar();
  await estado.carregar();
  if (estado.config.bool_('esconder_ao_abrir')) estado.alternarEsconder();

  runApp(ChangeNotifierProvider.value(value: estado, child: const SaldoApp()));
}

class SaldoApp extends StatelessWidget {
  const SaldoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = context.select<AppState, String>((s) => s.config.tema);
    return MaterialApp(
      title: 'Saldo+',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.claro(),
      darkTheme: AppTheme.escuro(),
      themeMode: switch (tema) {
        'claro' => ThemeMode.light,
        'escuro' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      locale: const Locale('pt', 'PT'),
      supportedLocales: const [Locale('pt', 'PT'), Locale('pt')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const _Portao(),
    );
  }
}

/// Decide o que mostrar: configuração inicial, bloqueio ou o app.
class _Portao extends StatefulWidget {
  const _Portao();

  @override
  State<_Portao> createState() => _PortaoState();
}

class _PortaoState extends State<_Portao> with WidgetsBindingObserver {
  bool bloqueado = true;
  DateTime? _saiuEm;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    bloqueado = context.read<AppState>().config.temPin;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    final s = context.read<AppState>();
    if (estado == AppLifecycleState.paused) {
      _saiuEm = DateTime.now();
    } else if (estado == AppLifecycleState.resumed) {
      // Recarrega (pode ter mudado o dia, ou o widget registou gastos).
      s.carregar();
      final fora = _saiuEm == null ? Duration.zero : DateTime.now().difference(_saiuEm!);
      if (s.config.temPin && fora > const Duration(seconds: 30)) {
        setState(() => bloqueado = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (!s.config.onboardingFeito || !s.config.bool_('questionario_feito')) {
      return QuestionarioScreen(aoTerminar: () => setState(() => bloqueado = false));
    }
    if (bloqueado && s.config.temPin) {
      return BloqueioScreen(
        pinHash: s.config.pin,
        biometria: s.config.biometria,
        aoDesbloquear: () => setState(() => bloqueado = false),
      );
    }
    return const HomeShell();
  }
}
