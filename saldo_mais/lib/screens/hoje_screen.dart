// Ecrã "Hoje" (4.1): o ecrã principal do app.
// Microinterações: entrada em cascata, números que contam, cartão principal com
// fundo "aurora" animado e anel de progresso, emoji de humor que muda com o estado,
// botões rápidos que saltam e mostram "−25 MT" a flutuar.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../services/calculo.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';
import '../widgets/registo.dart';
import 'botoes_screen.dart';
import 'conquistas_screen.dart';
import 'entradas_screen.dart';
import 'fechar_mes_screen.dart';
import 'fixas_screen.dart';
import 'gasto_form_screen.dart';
import 'historico_screen.dart';
import 'internet_screen.dart';

class HojeScreen extends StatelessWidget {
  const HojeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    var i = 0; // índice de entrada em cascata
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: Cores.roxo,
        onRefresh: s.carregar,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 130),
          children: [
            Surgir(indice: i++, child: const _Cabecalho()),
            const SizedBox(height: 16),
            Surgir(indice: i++, child: const _CartaoHoje()),
            for (final a in _avisos(context, s)) Surgir(indice: i++, child: a),
            Surgir(
              indice: i++,
              child: SecaoTitulo(
                'Registo rápido',
                acao: 'Editar',
                onAcao: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BotoesScreen()),
                ),
              ),
            ),
            Surgir(indice: i++, child: const _GrelhaRapida()),
            const SizedBox(height: 20),
            Surgir(
              indice: i++,
              child: _Acoes(s: s),
            ),
            const SizedBox(height: 16),
            Surgir(indice: i++, child: const _MarcasDoDia()),
            const SizedBox(height: 8),
            Surgir(
              indice: i++,
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _CartaoInternet()),
                  SizedBox(width: 12),
                  Expanded(child: _CartaoPontuacao()),
                ],
              ),
            ),
            Surgir(
              indice: i++,
              child: SecaoTitulo(
                'Gastos de hoje',
                acao: 'Ver tudo',
                onAcao: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HistoricoScreen()),
                ),
              ),
            ),
            Surgir(indice: i++, child: const _ListaHoje()),
          ],
        ),
      ),
    );
  }

  List<Widget> _avisos(BuildContext context, AppState s) {
    final out = <Widget>[];
    void aviso(String emoji, Color c, String t, String? botao, VoidCallback? onTap) {
      out.add(
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Cartao(
            cor: c.withValues(alpha: eEscuro(context) ? 0.22 : 0.1),
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
            onTap: onTap,
            child: Row(
              children: [
                Pulsar(escala: 1.12, child: Text(emoji, style: const TextStyle(fontSize: 24))),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(t, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.3)),
                ),
                if (botao != null) TextButton(onPressed: onTap, child: Text(botao)),
              ],
            ),
          ),
        ),
      );
    }

    if (s.periodoTerminou) {
      aviso(
        '💰',
        Cores.verde,
        'Hoje é dia de salário! Fecha o mês e separa já a tua reserva.',
        'Começar',
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const FecharMesScreen(depoisSalario: true)),
        ),
      );
    } else if (!s.salarioRegistado && s.mes.saldoInicial == 0 && s.totalEntradas == 0) {
      aviso(
        '👋',
        Cores.roxo,
        'Ainda não registaste o salário deste mês.',
        'Registar',
        () => abrirSalario(context),
      );
    }
    if (s.limiteNetMes > 0 && s.netMesValor > s.limiteNetMes) {
      aviso(
        '📵',
        Cores.vermelho,
        'Passaste o limite de internet do mês: ${mt(s.netMesValor)} de ${mt(s.limiteNetMes)}.',
        null,
        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InternetScreen())),
      );
    }
    final porPagar = s.fixasMes.where((f) => !f.paga).toList();
    if (porPagar.isNotEmpty && s.salarioRegistado) {
      aviso(
        '🧾',
        Cores.amarelo,
        '${plural(porPagar.length, 'despesa fixa', 'despesas fixas')} por pagar (${mt(porPagar.fold(0, (a, f) => a + f.valor))}).',
        'Ver',
        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FixasScreen())),
      );
    }
    return out;
  }
}

// ───────────────────────── Cabeçalho ─────────────────────────

class _Cabecalho extends StatelessWidget {
  const _Cabecalho();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final dias = s.diasAteSalario;
    return Row(
      children: [
        // Avatar com anel em gradiente (estilo "stories").
        Container(
          padding: const EdgeInsets.all(2.5),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: SweepGradient(
              colors: [Cores.roxo, Color(0xFFFFD54F), Color(0xFFFF6B9D), Cores.roxo],
            ),
          ),
          child: Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).scaffoldBackgroundColor,
            ),
            child: Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [Cores.roxo, Cores.lilasForte]),
              ),
              child: Text(
                s.nome.isNotEmpty ? s.nome.characters.first.toUpperCase() : 'S',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      '${saudacao(s.agora)}, ${s.nome}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Acenar(child: Text('👋', style: TextStyle(fontSize: 19))),
                ],
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Text(
                    '${diasSemanaCurtos[s.agora.weekday - 1]}, ${dataCurta(s.agora)}',
                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5),
                  ),
                  const SizedBox(width: 6),
                  // Chip com a contagem para o salário.
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      dias <= 0
                          ? '💸 salário hoje'
                          : dias == 1
                          ? '💸 salário amanhã'
                          : '💸 salário em $dias d',
                      style: TextStyle(
                        color: cs.primary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        _BotaoCirculo(
          icon: s.esconder ? PhosphorIconsBold.eyeSlash : PhosphorIconsBold.eye,
          onTap: s.alternarEsconder,
          dica: s.esconder ? 'Mostrar valores' : 'Esconder valores',
        ),
        const SizedBox(width: 8),
        _BotaoCirculo(
          icon: PhosphorIconsBold.trophy,
          onTap: () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ConquistasScreen())),
          dica: 'Conquistas',
        ),
      ],
    );
  }
}

class _BotaoCirculo extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String dica;
  const _BotaoCirculo({required this.icon, required this.onTap, required this.dica});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: dica,
      child: Pressionavel(
        onTap: onTap,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(color: cs.surface, shape: BoxShape.circle),
          child: AnimatedSwitcher(
            duration: Mov.medio,
            transitionBuilder: (c, a) => RotationTransition(
              turns: Tween(begin: 0.75, end: 1.0).animate(a),
              child: ScaleTransition(scale: a, child: c),
            ),
            child: Icon(icon, key: ValueKey(icon), size: 21),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Cartão principal ─────────────────────────

/// Emoji de humor de acordo com o estado do dia.
String _humor(ResultadoDia d) {
  if (d.acimaDoOrcamento) return '🥶';
  if (d.fracao > 1) return '🔥';
  if (d.fracao > 0.8) return '😬';
  if (d.gastoHoje == 0) return '😎';
  return '🙂';
}

String _rotuloEstado(ResultadoDia d) {
  if (d.fracao > 1) return 'Passaste';
  if (d.fracao > 0.8) return 'Atenção';
  return 'Dentro do plano';
}

/// Cartão grande "Podes gastar hoje" (inspirado no cartão escuro do modelo 1),
/// com fundo "aurora" animado e anel de progresso do dia.
class _CartaoHoje extends StatelessWidget {
  const _CartaoHoje();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final d = s.dia;
    final cor = corEstado(d.fracao);
    return Pressionavel(
      escala: 0.985,
      vibrar: false,
      onLongPress: s.alternarEsconder,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Cores.roxo.withValues(alpha: 0.38),
              blurRadius: 30,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: _Aurora()),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 18, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Podes gastar hoje',
                        style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 8),
                      AnimatedContainer(
                        duration: Mov.medio,
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: cor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _rotuloEstado(d),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Saltitar(
                              gatilho: d.restante,
                              amplitude: 0.06,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: NumeroAnimado(
                                  d.restante,
                                  estilo: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 42,
                                    fontWeight: FontWeight.w900,
                                    height: 1.05,
                                    letterSpacing: -1,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            NumeroAnimado(
                              d.gastoHoje,
                              formato: (v) => 'Já gastaste ${mt(v)} de ${mt(d.limite)}',
                              estilo: const TextStyle(color: Colors.white, fontSize: 13.5),
                            ),
                          ],
                        ),
                      ),
                      _AnelDia(fracao: d.fracao, cor: cor, emoji: _humor(d)),
                    ],
                  ),
                  if (d.acimaDoOrcamento) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'Estás acima do orçamento. Tenta não gastar hoje.',
                      style: TextStyle(
                        color: Color(0xFFFFCDD2),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  // Rodapé em "vidro".
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                    ),
                    child: Row(
                      children: [
                        Expanded(child: _mini('💳 Saldo do mês', s.livre)),
                        Container(width: 1, height: 30, color: Colors.white24),
                        const SizedBox(width: 14),
                        Expanded(child: _mini('🐷 Reserva', s.saldoReserva)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mini(String r, int v) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(r, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      const SizedBox(height: 2),
      NumeroAnimado(
        v,
        estilo: const TextStyle(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.w800),
      ),
    ],
  );
}

/// Fundo "aurora": manchas de luz que se movem lentamente sobre o roxo.
class _Aurora extends StatefulWidget {
  const _Aurora();

  @override
  State<_Aurora> createState() => _AuroraState();
}

class _AuroraState extends State<_Aurora> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!semMovimento(context) && !_c.isAnimating) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final t = _c.value * 2 * math.pi;
        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Cores.roxoProfundo, Cores.roxoEscuro, Color(0xFF5B2FE0)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              _mancha(
                Alignment(0.9 + 0.25 * math.cos(t), -1.1 + 0.3 * math.sin(t)),
                const Color(0xFF8A63FF),
                240,
              ),
              _mancha(
                Alignment(-1.0 + 0.3 * math.sin(t * 0.8), 1.2 + 0.2 * math.cos(t)),
                const Color(0xFFFF6B9D),
                200,
              ),
              _mancha(
                Alignment(0.2 * math.cos(t * 1.3), 0.3 * math.sin(t * 1.1)),
                const Color(0xFF4FC3F7),
                160,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _mancha(Alignment a, Color c, double tam) => Align(
    alignment: a,
    child: Container(
      width: tam,
      height: tam,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [c.withValues(alpha: 0.38), c.withValues(alpha: 0)]),
      ),
    ),
  );
}

/// Anel de progresso do dia com o emoji de humor ao centro.
class _AnelDia extends StatelessWidget {
  final double fracao;
  final Color cor;
  final String emoji;
  const _AnelDia({required this.fracao, required this.cor, required this.emoji});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 84,
      height: 84,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: fracao.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 1100),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => CustomPaint(
          painter: _PintorAnel(v, cor),
          child: Center(
            child: AnimatedSwitcher(
              duration: Mov.medio,
              transitionBuilder: (c, a) => ScaleTransition(
                scale: CurvedAnimation(parent: a, curve: Curves.elasticOut),
                child: c,
              ),
              child: Column(
                key: ValueKey(emoji),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 26)),
                  Text(
                    '${(fracao * 100).clamp(0, 999).round()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PintorAnel extends CustomPainter {
  final double v;
  final Color cor;
  _PintorAnel(this.v, this.cor);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 5;
    final fundo = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8;
    canvas.drawCircle(c, r, fundo);
    final arco = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [Color.lerp(cor, Colors.white, 0.35)!, cor],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(Rect.fromCircle(center: c, radius: r))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 8;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * v,
      false,
      arco,
    );
  }

  @override
  bool shouldRepaint(_PintorAnel o) => o.v != v || o.cor != cor;
}

// ───────────────────────── Registo rápido ─────────────────────────

class _GrelhaRapida extends StatelessWidget {
  const _GrelhaRapida();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (s.botoes.isEmpty) {
      return const EstadoVazio('👆', 'Ainda não tens botões rápidos. Toca em "Editar" para criar.');
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: s.botoes.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.76,
      ),
      itemBuilder: (context, i) => Surgir(
        indice: i,
        child: _BotaoGrelha(b: s.botoes[i]),
      ),
    );
  }
}

class _BotaoGrelha extends StatefulWidget {
  final BotaoRapido b;
  const _BotaoGrelha({required this.b});

  @override
  State<_BotaoGrelha> createState() => _BotaoGrelhaState();
}

class _BotaoGrelhaState extends State<_BotaoGrelha> {
  int _toques = 0;

  Future<void> _tocar() async {
    final b = widget.b;
    final ok = await registarRapido(context, b);
    if (!mounted || !ok) return;
    setState(() => _toques++);
    mostrarFlutuante(context, '−${mt(b.valor, forcar: true)}', cor: Color(b.cor));
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.b;
    final cs = Theme.of(context).colorScheme;
    final nome = b.rotulo.replaceAll(RegExp(r'\s*\d+$'), '');
    return Pressionavel(
      escala: 0.9,
      onTap: _tocar,
      onLongPress: () => registarRapidoComValor(context, b),
      child: Saltitar(
        gatilho: _toques,
        amplitude: 0.1,
        child: Container(
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(22),
            boxShadow: eEscuro(context)
                ? null
                : [
                    BoxShadow(
                      color: Color(b.cor).withValues(alpha: 0.10),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              EmojiAvatar(b.emoji, Color(b.cor), tamanho: 44),
              const SizedBox(height: 7),
              Text(
                nome.isEmpty ? b.rotulo : nome,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              Text(
                mt(b.valor, forcar: true),
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: cs.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Ações ─────────────────────────

class _Acoes extends StatelessWidget {
  final AppState s;
  const _Acoes({required this.s});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        BotaoRedondo(
          icon: PhosphorIconsBold.money,
          rotulo: 'Salário',
          onTap: () => abrirSalario(context),
        ),
        BotaoRedondo(
          icon: PhosphorIconsBold.coins,
          rotulo: 'Extra',
          onTap: () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ExtraScreen())),
        ),
        BotaoRedondo(
          icon: PhosphorIconsBold.receipt,
          rotulo: 'Fixas',
          onTap: () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => const FixasScreen())),
        ),
        BotaoRedondo(
          icon: PhosphorIconsBold.wifiHigh,
          rotulo: 'Internet',
          destaque: true,
          onTap: () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => const InternetScreen())),
        ),
      ],
    );
  }
}

// ───────────────────────── Marcas do dia ─────────────────────────

class _MarcasDoDia extends StatelessWidget {
  const _MarcasDoDia();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    Widget chip(String emoji, String t, bool sel, String tipo) => Pressionavel(
      onTap: () => s.marcarHoje(tipo, !sel),
      child: AnimatedContainer(
        duration: Mov.medio,
        curve: Curves.easeOutBack,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: sel ? Cores.roxo : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: sel ? Cores.roxo : Cores.roxo.withValues(alpha: 0.15)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: Mov.medio,
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Text(
                sel ? '✅' : emoji,
                key: ValueKey(sel),
                style: const TextStyle(fontSize: 15),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              t,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: sel ? Colors.white : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (s.hojeEDiaDeAulas) ...[
          chip('🍱', 'Não comi fora', s.hojeSemComida, TipoDia.semComidaFora),
          chip('🏖️', 'Sem aulas hoje', s.hojeSemAulas, TipoDia.semAulas),
        ],
        if (s.gastosHoje.isEmpty) chip('🙌', 'Hoje não gastei', s.hojeSemGastos, TipoDia.semGastos),
      ],
    );
  }
}

// ───────────────────────── Internet e pontuação ─────────────────────────

class _CartaoInternet extends StatelessWidget {
  const _CartaoInternet();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final limPac = s.config.internetDiaPacotes;
    final passou = s.netHojePacotes > limPac;
    final total = math.max(limPac, s.netHojePacotes);
    return Cartao(
      gradiente: LinearGradient(
        colors: passou
            ? const [Color(0xFFE53935), Cores.vermelho]
            : const [Color(0xFF8A63FF), Cores.roxo],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      padding: const EdgeInsets.all(16),
      onTap: () =>
          Navigator.push(context, MaterialPageRoute(builder: (_) => const InternetScreen())),
      child: SizedBox(
        height: 138,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Pulsar(
                  ativo: passou,
                  escala: 1.15,
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: Text(passou ? '📵' : '📶', style: const TextStyle(fontSize: 20)),
                  ),
                ),
                const Spacer(),
                const Icon(PhosphorIconsBold.arrowUpRight, color: Colors.white70, size: 20),
              ],
            ),
            const Spacer(),
            const Text(
              'Internet hoje',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 6),
            // Um ponto por pacote: cheio = comprado.
            Row(
              children: [
                for (var i = 0; i < total && i < 6; i++)
                  AnimatedContainer(
                    duration: Duration(milliseconds: 300 + 80 * i),
                    curve: Curves.easeOutBack,
                    margin: const EdgeInsets.only(right: 5),
                    width: i < s.netHojePacotes ? 18 : 12,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i < s.netHojePacotes ? Colors.white : Colors.white30,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                const Spacer(),
                NumeroAnimado(
                  s.netHojeValor,
                  estilo: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              passou ? 'Acima do limite!' : 'Mês: ${mt(s.netMesValor)}',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

String emojiNivel(int pontos) {
  if (pontos >= 65) return '👑';
  if (pontos >= 50) return '💪';
  if (pontos >= 30) return '🚶';
  return '🌱';
}

class _CartaoPontuacao extends StatelessWidget {
  const _CartaoPontuacao();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final nivel = nivelSemana(s.pontosSemana);
    final ini = inicioSemana(s.hoje);
    final porDia = {for (final p in s.semana) chaveData(p.data): p.total};
    return Cartao(
      padding: const EdgeInsets.all(16),
      onTap: () =>
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ConquistasScreen())),
      child: SizedBox(
        height: 138,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                NumeroAnimado(
                  s.pontosSemana,
                  formato: (v) => '$v',
                  estilo: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
                ),
                Text(
                  '/70',
                  style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Saltitar(
                  gatilho: s.pontosSemana,
                  child: Text(emojiNivel(s.pontosSemana), style: const TextStyle(fontSize: 22)),
                ),
              ],
            ),
            Text(
              nivel.nome,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Color(nivel.cor), fontWeight: FontWeight.w800, fontSize: 13),
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween(
                            begin: 0,
                            end: (porDia[chaveData(ini.add(Duration(days: i)))] ?? 0) / 10,
                          ),
                          duration: Duration(milliseconds: 600 + 70 * i),
                          curve: Curves.easeOutBack,
                          builder: (_, v, _) => Container(
                            height: 6 + 40 * v.clamp(0, 1.2),
                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: chaveData(ini.add(Duration(days: i))) == chaveData(s.hoje)
                                    ? const [Cores.roxo, Color(0xFFB79CFF)]
                                    : [
                                        cs.primary.withValues(alpha: 0.25),
                                        cs.primary.withValues(alpha: 0.4),
                                      ],
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          diasSemanaCurtos[i][0],
                          style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── Gastos de hoje ─────────────────────────

class _ListaHoje extends StatelessWidget {
  const _ListaHoje();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (s.gastosHoje.isEmpty) {
      return const Cartao(
        child: EstadoVazio('🧾', 'Ainda não há gastos hoje. Toca num botão para registar.'),
      );
    }
    final lista = s.gastosHoje.take(5).toList();
    return Cartao(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: AnimatedSize(
        duration: Mov.medio,
        curve: Mov.suave,
        child: Column(
          children: [
            for (var i = 0; i < lista.length; i++)
              Surgir(
                key: ValueKey('s${lista[i].id}'),
                indice: i,
                child: _linha(context, s, lista[i]),
              ),
          ],
        ),
      ),
    );
  }

  Widget _linha(BuildContext context, AppState s, Gasto g) => Dismissible(
    key: ValueKey('g${g.id}'),
    direction: DismissDirection.endToStart,
    background: Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0x00C62828), Cores.vermelho]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            'Apagar',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
          SizedBox(width: 8),
          Icon(PhosphorIconsBold.trash, color: Colors.white),
        ],
      ),
    ),
    onDismissed: (_) async {
      await s.apagarGasto(g.id!);
      if (context.mounted) {
        snack(
          context,
          '🗑️ Gasto apagado',
          segundos: 5,
          acao: SnackBarAction(
            label: 'DESFAZER',
            onPressed: () => s.registarGasto(
              categoriaId: g.categoriaId,
              valor: g.valor,
              descricao: g.descricao,
              dataHora: g.dataHora,
              origem: g.origem,
              motivo: g.motivo,
              mb: g.mb,
            ),
          ),
        );
      }
    },
    child: LinhaMovimento.gasto(
      g,
      s.catPorId[g.categoriaId],
      onTap: () =>
          Navigator.push(context, MaterialPageRoute(builder: (_) => GastoFormScreen(gasto: g))),
    ),
  );
}
