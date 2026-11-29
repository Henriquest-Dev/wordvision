// Modo Pausa da internet (4.17): aparece quando o limite diário de pacotes
// já foi atingido. Obriga a escolher o motivo, mostra o custo traduzido e
// só ativa "Comprar mesmo assim" depois da contagem.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';

class PausaScreen extends StatefulWidget {
  final BotaoRapido? botao;
  final int valor;
  const PausaScreen({super.key, this.botao, required this.valor});

  @override
  State<PausaScreen> createState() => _PausaScreenState();
}

class _PausaScreenState extends State<PausaScreen> {
  String? motivo;
  late int restante;
  Timer? _timer;
  bool desistiu = false;

  @override
  void initState() {
    super.initState();
    restante = context.read<AppState>().config.pausaSegundos;
    if (restante > 0) {
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        setState(() => restante--);
        if (restante <= 0) t.cancel();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _desistir() async {
    final s = context.read<AppState>();
    HapticFeedback.mediumImpact();
    await s.desistirPacote(widget.valor, motivo);
    setState(() => desistiu = true);
    if (mounted) lancarConfetes(context, quantidade: 120);
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _comprar() async {
    final s = context.read<AppState>();
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final id = await s.comprarPacoteAposPausa(widget.botao, widget.valor, motivo!);
    HapticFeedback.mediumImpact();
    nav.pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Registado: Internet ${mt(widget.valor, forcar: true)}'),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(label: 'DESFAZER', onPressed: () => s.apagarGasto(id)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final transp = s.catTransporte?.limiteDiario ?? s.config.transporteDia;
    final diasTransp = transp > 0 ? widget.valor / transp : 0.0;
    final meta = s.metas.where((m) => !m.concluida && m.valorAlvo > 0).firstOrNull;
    final pctMeta = meta == null ? null : (widget.valor * 100 / meta.valorAlvo);

    if (desistiu) {
      return Scaffold(
        backgroundColor: Cores.roxo,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.2, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.elasticOut,
                builder: (_, v, child) => Transform.scale(scale: v, child: child),
                child: const Text('🎉', style: TextStyle(fontSize: 84)),
              ),
              const SizedBox(height: 16),
              Text(
                'Poupaste ${mt(widget.valor, forcar: true)}!',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Total poupado com o Modo Pausa: ${mt(s.poupadoPausa, forcar: true)}',
                style: const TextStyle(color: Colors.white70, fontSize: 15),
              ),
            ],
          ),
        ),
      );
    }

    final podeComprar = restante <= 0 && motivo != null;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(PhosphorIconsBold.x),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Modo Pausa'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Cartao(
              gradiente: const LinearGradient(
                colors: [Cores.roxoProfundo, Cores.roxo],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              padding: const EdgeInsets.all(22),
              child: Row(
                children: [
                  Pulsar(
                    escala: 1.07,
                    periodo: const Duration(milliseconds: 4000), // ritmo de respiração
                    child: SizedBox(
                      width: 78,
                      height: 78,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: s.config.pausaSegundos == 0
                                  ? 1
                                  : 1 - restante / s.config.pausaSegundos,
                              strokeWidth: 6,
                              color: Colors.white,
                              backgroundColor: Colors.white24,
                            ),
                          ),
                          AnimatedSwitcher(
                            duration: Mov.rapido,
                            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                            child: Text(
                              restante > 0 ? '$restante' : '🧘',
                              key: ValueKey(restante),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Respira um momento',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Já compraste ${plural(s.netHojePacotes, 'pacote', 'pacotes')} hoje.',
                          style: const TextStyle(color: Colors.white70, fontSize: 14.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Este pacote é para quê?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _opcao('trabalho', 'Trabalho', PhosphorIconsBold.briefcase)),
                const SizedBox(width: 12),
                Expanded(child: _opcao('lazer', 'Lazer', PhosphorIconsBold.gameController)),
              ],
            ),
            const SizedBox(height: 20),
            Cartao(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Este pacote de ${mt(widget.valor, forcar: true)} =',
                    style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  _equivale(
                    PhosphorIconsBold.bus,
                    '${decimal(diasTransp)} ${diasTransp == 1 ? 'dia' : 'dias'} de transporte',
                  ),
                  if (meta != null)
                    _equivale(
                      PhosphorIconsBold.flag,
                      '${decimal(pctMeta!)}% da tua meta ${meta.nome}',
                    ),
                  const Divider(height: 26),
                  Row(
                    children: [
                      Expanded(child: _total('Internet hoje', s.netHojeValor)),
                      Expanded(child: _total('Internet este mês', s.netMesValor)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(58)),
              onPressed: _desistir,
              icon: const Icon(PhosphorIconsBold.piggyBank),
              label: Text('Desistir e poupar ${mt(widget.valor, forcar: true)}'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              onPressed: podeComprar ? _comprar : null,
              child: Text(
                restante > 0
                    ? 'Comprar mesmo assim ($restante s)'
                    : motivo == null
                    ? 'Escolhe o motivo para comprar'
                    : 'Comprar mesmo assim',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _opcao(String v, String rotulo, IconData icon) {
    final cs = Theme.of(context).colorScheme;
    final sel = motivo == v;
    return Pressionavel(
      onTap: () => setState(() => motivo = v),
      child: AnimatedContainer(
        duration: Mov.medio,
        curve: Curves.easeOutBack,
        decoration: BoxDecoration(
          color: sel ? cs.primary : cs.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: sel ? cs.primary : cs.primary.withValues(alpha: 0.12),
            width: 2,
          ),
        ),
        child: SizedBox(
          height: 96,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: sel ? 1.2 : 1,
                duration: Mov.medio,
                curve: Curves.easeOutBack,
                child: Text(v == 'trabalho' ? '💼' : '🎮', style: const TextStyle(fontSize: 30)),
              ),
              const SizedBox(height: 6),
              Text(
                rotulo,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: sel ? cs.onPrimary : cs.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _equivale(IconData i, String t) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        IconeCirculo(i, Cores.roxo, tamanho: 34),
        const SizedBox(width: 12),
        Expanded(
          child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );

  Widget _total(String r, int v) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(r, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5)),
        const SizedBox(height: 2),
        Text(mt(v), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      ],
    );
  }
}
