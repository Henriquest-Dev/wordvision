// Estrutura principal: barra de navegação inferior com o botão "+" central
// encaixado (inspirada no modelo roxo escolhido).
import 'dart:async';

import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import 'package:provider/provider.dart';

import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/animacoes.dart';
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

  bool _menuAberto = false;

  Future<void> _menuMais() async {
    final s = context.read<AppState>();
    final opcoes = <(String, String, String, Future<void> Function())>[
      (
        '✍️',
        'Gasto manual',
        'Valor, categoria e descrição',
        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GastoFormScreen())),
      ),
      (
        '📶',
        'Pacote de internet',
        'Com motivo e Modo Pausa',
        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InternetScreen())),
      ),
      ('💰', 'Recebi salário', 'Separa fixas e reserva', () => abrirSalario(context)),
      (
        '🪙',
        'Recebi dinheiro extra',
        'Reserva, meta ou mês',
        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExtraScreen())),
      ),
      (
        '🎯',
        'Depositar numa meta',
        'Aproxima-te do teu objetivo',
        () async {
          final ativas = s.metas.where((m) => !m.concluida).toList();
          if (ativas.isEmpty) {
            _abrirOrcamento(1);
            snack(context, 'Cria primeiro uma meta 🎯');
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
                      leading: Text(ativas[i].emoji, style: const TextStyle(fontSize: 26)),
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
    setState(() => _menuAberto = true);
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
                padding: EdgeInsets.fromLTRB(8, 0, 8, 10),
                child: Text(
                  'O que queres registar?',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                ),
              ),
              for (var i = 0; i < opcoes.length; i++)
                Surgir(
                  indice: i,
                  deslocamento: 26,
                  child: Pressionavel(
                    escala: 0.97,
                    onTap: () => Navigator.pop(c, i),
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: Theme.of(c).colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          EmojiAvatar(opcoes[i].$1, Cores.roxo, tamanho: 46),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  opcoes[i].$2,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15.5,
                                  ),
                                ),
                                Text(
                                  opcoes[i].$3,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Theme.of(c).colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(PhosphorIconsBold.caretRight, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (mounted) setState(() => _menuAberto = false);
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
    // Aviso único de arranque (dados recuperados ou reparados).
    if (s.avisoArranque != null) {
      final aviso = s.avisoArranque!;
      s.avisoArranque = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) snack(context, '🛡️ $aviso', segundos: 6);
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
        duration: Mov.medio,
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: transicaoSeparador,
        child: KeyedSubtree(key: ValueKey(aba), child: paginas[aba]),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: _BotaoCentral(onTap: _menuMais, aberto: _menuAberto),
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
/// Roda 45° (vira "×") enquanto o menu está aberto e pulsa um halo suave.
class _BotaoCentral extends StatelessWidget {
  final VoidCallback onTap;
  final bool aberto;
  const _BotaoCentral({required this.onTap, required this.aberto});

  @override
  Widget build(BuildContext context) {
    return Pressionavel(
      escala: 0.9,
      onTap: onTap,
      child: SizedBox(
        width: 70,
        height: 70,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Pulsar(
              ativo: !aberto,
              escala: 1.14,
              periodo: const Duration(milliseconds: 2200),
              child: Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Cores.roxo.withValues(alpha: 0.18),
                ),
              ),
            ),
            Container(
              width: 62,
              height: 62,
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
              child: AnimatedRotation(
                turns: aberto ? 0.125 : 0,
                duration: Mov.medio,
                curve: Curves.easeOutBack,
                child: const Icon(PhosphorIconsBold.plus, color: Colors.white, size: 30),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Barra inferior branca com recorte para o botão central.
/// O separador ativo tem uma pílula que desliza até ele e o ícone salta.
class _BarraNavegacao extends StatelessWidget {
  final int atual;
  final ValueChanged<int> onTap;
  const _BarraNavegacao({required this.atual, required this.onTap});

  static const _itens = [
    (PhosphorIconsFill.house, PhosphorIconsBold.house, 'Hoje'),
    (PhosphorIconsFill.wallet, PhosphorIconsBold.wallet, 'Orçamento'),
    (PhosphorIconsFill.chartBar, PhosphorIconsBold.chartBar, 'Resumo'),
    (PhosphorIconsFill.userCircle, PhosphorIconsBold.userCircle, 'Mais'),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget item(int i) {
      final sel = i == atual;
      return Expanded(
        child: Semantics(
          label: _itens[i].$3,
          selected: sel,
          button: true,
          child: Pressionavel(
            escala: 0.85,
            onTap: () => onTap(i),
            child: SizedBox(
              height: 64,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: Mov.medio,
                    curve: Curves.easeOutBack,
                    padding: EdgeInsets.symmetric(horizontal: sel ? 16 : 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: sel ? cs.primary.withValues(alpha: 0.14) : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Saltitar(
                      gatilho: sel,
                      amplitude: 0.22,
                      child: Icon(
                        sel ? _itens[i].$1 : _itens[i].$2,
                        size: 25,
                        color: sel ? cs.primary : cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  AnimatedDefaultTextStyle(
                    duration: Mov.medio,
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 11,
                      fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
                      color: sel ? cs.primary : cs.onSurfaceVariant,
                    ),
                    child: Text(_itens[i].$3),
                  ),
                ],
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
            color: Colors.black.withValues(alpha: eEscuro(context) ? 0.4 : 0.07),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: BottomAppBar(
          height: 78,
          color: cs.surface,
          surfaceTintColor: Colors.transparent,
          shape: const CircularNotchedRectangle(),
          notchMargin: 8,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(children: [item(0), item(1), const SizedBox(width: 80), item(2), item(3)]),
        ),
      ),
    );
  }
}
