// Estrutura principal, como no modelo roxo: barra inferior branca com ícones
// de linha (o ativo fica cheio) e o botão roxo "+" encaixado ao centro.
import 'dart:async';

import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/phosphor.dart';
import '../widgets/acoes_rapidas.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';
import '../widgets/registo.dart';
import 'carteira_screen.dart';
import 'inicio_screen.dart';
import 'perfil_screen.dart';
import 'relatorios_screen.dart';

class HomeShell extends StatefulWidget {
  /// Ouvir toques no widget do ecrã inicial (desligado nos testes).
  final bool ouvirWidget;
  const HomeShell({super.key, this.ouvirWidget = true});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int aba = 0;
  bool _menuAberto = false;
  StreamSubscription<Uri?>? _widgetSub;

  @override
  void initState() {
    super.initState();
    if (!widget.ouvirWidget) return;
    HomeWidget.initiallyLaunchedFromHomeWidget().then(_abrirDoWidget).catchError((_) {});
    _widgetSub = HomeWidget.widgetClicked.listen(_abrirDoWidget, onError: (_) {});
  }

  @override
  void dispose() {
    _widgetSub?.cancel();
    super.dispose();
  }

  /// Botões de internet do widget abrem o app (motivo e Modo Pausa).
  Future<void> _abrirDoWidget(Uri? uri) async {
    if (uri == null || !mounted) return;
    final s = context.read<AppState>();
    await s.carregar();
    if (!mounted || uri.host != 'internet') return;
    final id = int.tryParse(uri.queryParameters['botao'] ?? '');
    final b = s.botoes.where((x) => x.id == id).firstOrNull;
    setState(() => aba = 0);
    if (b != null) await registarRapido(context, b);
  }

  Future<void> _menu() async {
    setState(() => _menuAberto = true);
    await abrirMenuRegistar(context);
    if (mounted) setState(() => _menuAberto = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (s.novasConquistas.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) celebrarConquistas(context);
      });
    }
    if (s.avisoArranque != null) {
      final aviso = s.avisoArranque!;
      s.avisoArranque = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) snack(context, aviso, segundos: 6);
      });
    }
    final paginas = [
      InicioScreen(irPara: (i) => setState(() => aba = i)),
      const CarteiraScreen(),
      const RelatoriosScreen(),
      const PerfilScreen(),
    ];
    return Scaffold(
      extendBody: true,
      body: AnimatedSwitcher(
        duration: Mov.medio,
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: transicaoSeparador,
        child: KeyedSubtree(key: ValueKey(aba), child: paginas[aba]),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: _BotaoCentral(onTap: _menu, aberto: _menuAberto),
      bottomNavigationBar: _BarraNavegacao(atual: aba, onTap: (i) => setState(() => aba = i)),
    );
  }
}

/// Botão roxo "+" (vira "×" enquanto o menu está aberto).
class _BotaoCentral extends StatelessWidget {
  final VoidCallback onTap;
  final bool aberto;
  const _BotaoCentral({required this.onTap, required this.aberto});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Registar',
      button: true,
      child: Pressionavel(
        escala: 0.92,
        onTap: onTap,
        child: Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Cores.roxo,
            boxShadow: [
              BoxShadow(
                color: Cores.roxo.withValues(alpha: 0.32),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: AnimatedRotation(
            turns: aberto ? 0.125 : 0,
            duration: Mov.medio,
            curve: Curves.easeOutCubic,
            child: const Icon(PhosphorIconsRegular.plus, color: Colors.white, size: 28),
          ),
        ),
      ),
    );
  }
}

class _BarraNavegacao extends StatelessWidget {
  final int atual;
  final ValueChanged<int> onTap;
  const _BarraNavegacao({required this.atual, required this.onTap});

  static const _itens = [
    (PhosphorIconsFill.house, PhosphorIconsRegular.house, 'Início'),
    (PhosphorIconsFill.wallet, PhosphorIconsRegular.wallet, 'Carteira'),
    (PhosphorIconsFill.chartBar, PhosphorIconsRegular.chartBar, 'Relatórios'),
    (PhosphorIconsFill.userCircle, PhosphorIconsRegular.userCircle, 'Perfil'),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ativo = eEscuro(context) ? cs.primary : Cores.roxoProfundo;
    Widget item(int i) {
      final sel = i == atual;
      return Expanded(
        child: Semantics(
          label: _itens[i].$3,
          selected: sel,
          button: true,
          child: Tooltip(
            message: _itens[i].$3,
            child: Pressionavel(
              escala: 0.88,
              onTap: () => onTap(i),
              child: SizedBox(
                height: 64,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: Mov.rapido,
                    child: Icon(
                      sel ? _itens[i].$1 : _itens[i].$2,
                      key: ValueKey(sel),
                      size: 27,
                      color: sel ? ativo : cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: eEscuro(context) ? 0.4 : 0.06),
            blurRadius: 20,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        child: BottomAppBar(
          height: 74,
          color: cs.surface,
          surfaceTintColor: Colors.transparent,
          shape: const CircularNotchedRectangle(),
          notchMargin: 7,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(children: [item(0), item(1), const SizedBox(width: 76), item(2), item(3)]),
        ),
      ),
    );
  }
}
