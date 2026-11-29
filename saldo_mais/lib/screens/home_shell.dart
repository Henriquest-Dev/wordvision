// Estrutura principal: barra de navegação inferior com o botão "+" central
// encaixado (inspirada no modelo roxo escolhido).
import 'dart:async';

import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/comuns.dart';
import '../widgets/registo.dart';
import 'entradas_screen.dart';
import 'gasto_form_screen.dart';
import 'hoje_screen.dart';
import 'internet_screen.dart';
import 'mais_screen.dart';
import 'metas_screen.dart';
import 'orcamento_screen.dart';
import 'resumo_screen.dart';

class HomeShell extends StatefulWidget {
  /// Ouvir toques no widget do ecrã inicial (desligado nos testes).
  final bool ouvirWidget;
  const HomeShell({super.key, this.ouvirWidget = true});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int aba = 0;
  int sepOrcamento = 0;
  StreamSubscription<Uri?>? _widgetSub;

  @override
  void initState() {
    super.initState();
    if (!widget.ouvirWidget) return;
    // Toques no widget do ecrã inicial que precisam do app (botões de internet).
    HomeWidget.initiallyLaunchedFromHomeWidget().then(_abrirDoWidget).catchError((_) {});
    _widgetSub = HomeWidget.widgetClicked.listen(_abrirDoWidget, onError: (_) {});
  }

  @override
  void dispose() {
    _widgetSub?.cancel();
    super.dispose();
  }

  Future<void> _abrirDoWidget(Uri? uri) async {
    if (uri == null || !mounted) return;
    final s = context.read<AppState>();
    await s.carregar();
    if (!mounted) return;
    if (uri.host == 'internet') {
      final id = int.tryParse(uri.queryParameters['botao'] ?? '');
      final b = s.botoes.where((x) => x.id == id).firstOrNull;
      setState(() => aba = 0);
      if (b != null) await registarRapido(context, b);
    }
  }

  void _abrirOrcamento(int sep) => setState(() {
    aba = 1;
    sepOrcamento = sep;
  });

  Future<void> _menuMais() async {
    final s = context.read<AppState>();
    final opcoes = [
      (
        Icons.edit_note_rounded,
        'Gasto manual',
        'Valor, categoria e descrição',
        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GastoFormScreen())),
      ),
      (
        Icons.wifi_rounded,
        'Pacote de internet',
        'Com motivo e Modo Pausa',
        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InternetScreen())),
      ),
      (
        Icons.payments_rounded,
        'Recebi salário',
        'Separa fixas e reserva',
        () => abrirSalario(context),
      ),
      (
        Icons.add_card_rounded,
        'Recebi dinheiro extra',
        'Reserva, meta ou mês',
        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExtraScreen())),
      ),
      (
        Icons.flag_rounded,
        'Depositar numa meta',
        null,
        () async {
          final ativas = s.metas.where((m) => !m.concluida).toList();
          if (ativas.isEmpty) {
            _abrirOrcamento(1);
            snack(context, 'Cria primeiro uma meta.');
            return;
          }
          if (ativas.length == 1) return depositarMeta(context, ativas.first);
          final m = await showModalBottomSheet<int>(
            context: context,
            builder: (c) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < ativas.length; i++)
                    ListTile(
                      leading: const Icon(Icons.flag_rounded),
                      title: Text(ativas[i].nome),
                      onTap: () => Navigator.pop(c, i),
                    ),
                ],
              ),
            ),
          );
          if (m != null && mounted) await depositarMeta(context, ativas[m]);
        },
      ),
    ];
    final escolha = await showModalBottomSheet<int>(
      context: context,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Text(
                  'O que queres registar?',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              for (var i = 0; i < opcoes.length; i++)
                ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  leading: IconeCirculo(opcoes[i].$1, Cores.roxo, tamanho: 42),
                  title: Text(opcoes[i].$2, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: opcoes[i].$3 == null ? null : Text(opcoes[i].$3!),
                  onTap: () => Navigator.pop(c, i),
                ),
            ],
          ),
        ),
      ),
    );
    if (escolha != null && mounted) await opcoes[escolha].$4();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    // Celebrar conquistas desbloqueadas em qualquer ação.
    if (s.novasConquistas.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) celebrarConquistas(context);
      });
    }
    final paginas = [
      const HojeScreen(),
      OrcamentoScreen(key: ValueKey('orc$sepOrcamento'), separadorInicial: sepOrcamento),
      const ResumoScreen(),
      MaisScreen(abrirOrcamento: _abrirOrcamento),
    ];
    return Scaffold(
      extendBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: KeyedSubtree(key: ValueKey(aba), child: paginas[aba]),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: _BotaoCentral(onTap: _menuMais),
      bottomNavigationBar: _BarraNavegacao(
        atual: aba,
        onTap: (i) => setState(() {
          aba = i;
          if (i == 1) sepOrcamento = 0;
        }),
      ),
    );
  }
}

/// Botão "+" redondo em roxo, encaixado no centro da barra.
class _BotaoCentral extends StatelessWidget {
  final VoidCallback onTap;
  const _BotaoCentral({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 66,
      height: 66,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFF8A63FF), Cores.roxo],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Cores.roxo.withValues(alpha: 0.45),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 34),
        ),
      ),
    );
  }
}

/// Barra inferior branca com recorte para o botão central.
class _BarraNavegacao extends StatelessWidget {
  final int atual;
  final ValueChanged<int> onTap;
  const _BarraNavegacao({required this.atual, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final itens = [
      (Icons.home_rounded, Icons.home_outlined, 'Hoje'),
      (Icons.account_balance_wallet_rounded, Icons.account_balance_wallet_outlined, 'Orçamento'),
      (Icons.insert_chart_rounded, Icons.insert_chart_outlined_rounded, 'Resumo'),
      (Icons.person_rounded, Icons.person_outline_rounded, 'Mais'),
    ];
    Widget item(int i) {
      final sel = i == atual;
      return Expanded(
        child: InkResponse(
          onTap: () => onTap(i),
          radius: 36,
          child: Semantics(
            label: itens[i].$3,
            selected: sel,
            button: true,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  sel ? itens[i].$1 : itens[i].$2,
                  size: 27,
                  color: sel ? cs.primary : cs.onSurfaceVariant,
                ),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: sel ? 18 : 0,
                  height: 4,
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: eEscuro(context) ? 0.4 : 0.07),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: BottomAppBar(
          height: 74,
          color: cs.surface,
          surfaceTintColor: Colors.transparent,
          shape: const CircularNotchedRectangle(),
          notchMargin: 9,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(children: [item(0), item(1), const SizedBox(width: 84), item(2), item(3)]),
        ),
      ),
    );
  }
}
