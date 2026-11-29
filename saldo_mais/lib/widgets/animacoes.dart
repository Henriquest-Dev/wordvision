// Animações e microinterações do Saldo+.
// Todas respeitam a opção de acessibilidade "remover animações" do Android
// (MediaQuery.disableAnimations): nesse caso aparecem sem movimento.
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/formato.dart';

/// Curvas e durações usadas em todo o app (consistência = sensação premium).
class Mov {
  Mov._();
  static const rapido = Duration(milliseconds: 140);
  static const medio = Duration(milliseconds: 320);
  static const lento = Duration(milliseconds: 650);
  static const entrada = Curves.easeOutCubic;
  static const mola = Curves.elasticOut;
  static const suave = Curves.easeInOutCubic;
}

bool semMovimento(BuildContext c) => MediaQuery.maybeDisableAnimationsOf(c) ?? false;

// ───────────────────────── Entrada escalonada ─────────────────────────

/// Faz o filho "surgir" (aparece, sobe 18 px e cresce ligeiramente).
/// [indice] escalona a entrada de listas: cada item entra 55 ms depois do anterior.
class Surgir extends StatefulWidget {
  final Widget child;
  final int indice;
  final Duration atraso;
  final double deslocamento;
  const Surgir({
    super.key,
    required this.child,
    this.indice = 0,
    this.atraso = Duration.zero,
    this.deslocamento = 18,
  });

  @override
  State<Surgir> createState() => _SurgirState();
}

class _SurgirState extends State<Surgir> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Mov.lento);
  late final Animation<double> _t = CurvedAnimation(parent: _c, curve: Mov.entrada);

  @override
  void initState() {
    super.initState();
    final atraso = widget.atraso + Duration(milliseconds: 55 * widget.indice.clamp(0, 12));
    Future<void>.delayed(atraso, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (semMovimento(context)) return widget.child;
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (_, child) => Opacity(
        opacity: _t.value,
        child: Transform.translate(
          offset: Offset(0, widget.deslocamento * (1 - _t.value)),
          child: Transform.scale(scale: 0.97 + 0.03 * _t.value, child: child),
        ),
      ),
    );
  }
}

// ───────────────────────── Pressionar ─────────────────────────

/// Encolhe ligeiramente enquanto o dedo está em cima (sensação tátil),
/// e dá uma vibração leve ao tocar.
class Pressionavel extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double escala;
  final bool vibrar;
  const Pressionavel({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.escala = 0.94,
    this.vibrar = true,
  });

  @override
  State<Pressionavel> createState() => _PressionavelState();
}

class _PressionavelState extends State<Pressionavel> {
  bool _baixo = false;

  void _set(bool v) {
    if (_baixo != v) setState(() => _baixo = v);
  }

  @override
  Widget build(BuildContext context) {
    final ativo = widget.onTap != null || widget.onLongPress != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: ativo ? (_) => _set(true) : null,
      onTapUp: ativo ? (_) => _set(false) : null,
      onTapCancel: () => _set(false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.vibrar) HapticFeedback.selectionClick();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              _set(false);
              HapticFeedback.mediumImpact();
              widget.onLongPress!();
            },
      child: AnimatedScale(
        scale: _baixo ? widget.escala : 1,
        duration: Mov.rapido,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

// ───────────────────────── Números animados ─────────────────────────

/// Mostra um número que "conta" até ao novo valor quando muda.
class NumeroAnimado extends StatefulWidget {
  final int valor;
  final String Function(int)? formato;
  final TextStyle? estilo;
  final Duration duracao;
  final TextAlign? alinhamento;
  const NumeroAnimado(
    this.valor, {
    super.key,
    this.formato,
    this.estilo,
    this.duracao = const Duration(milliseconds: 700),
    this.alinhamento,
  });

  @override
  State<NumeroAnimado> createState() => _NumeroAnimadoState();
}

class _NumeroAnimadoState extends State<NumeroAnimado> {
  late int _de = widget.valor;
  late int _para = widget.valor;

  @override
  void didUpdateWidget(covariant NumeroAnimado old) {
    super.didUpdateWidget(old);
    if (old.valor != widget.valor) {
      _de = old.valor;
      _para = widget.valor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final fmt = widget.formato ?? (v) => mt(v);
    if (semMovimento(context) || _de == _para) {
      return Text(fmt(_para), style: widget.estilo, textAlign: widget.alinhamento);
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey('$_de>$_para'),
      tween: Tween(begin: _de.toDouble(), end: _para.toDouble()),
      duration: widget.duracao,
      curve: Curves.easeOutExpo,
      builder: (_, v, _) =>
          Text(fmt(v.round()), style: widget.estilo, textAlign: widget.alinhamento),
    );
  }
}

// ───────────────────────── Saltitar quando algo muda ─────────────────────────

/// Dá um pequeno salto elástico sempre que [gatilho] muda.
class Saltitar extends StatefulWidget {
  final Object? gatilho;
  final Widget child;
  final double amplitude;
  const Saltitar({super.key, required this.gatilho, required this.child, this.amplitude = 0.12});

  @override
  State<Saltitar> createState() => _SaltitarState();
}

class _SaltitarState extends State<Saltitar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void didUpdateWidget(covariant Saltitar old) {
    super.didUpdateWidget(old);
    if (old.gatilho != widget.gatilho && !semMovimento(context)) _c.forward(from: 0);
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
      child: widget.child,
      builder: (_, child) {
        // Sobe rápido e volta com uma pequena oscilação.
        final t = _c.value;
        final s = 1 + widget.amplitude * math.sin(t * math.pi) * (1 - t * 0.5);
        return Transform.scale(scale: _c.isAnimating ? s : 1, child: child);
      },
    );
  }
}

// ───────────────────────── Loops suaves ─────────────────────────

/// Pulsação contínua ("respirar").
class Pulsar extends StatefulWidget {
  final Widget child;
  final bool ativo;
  final double escala;
  final Duration periodo;
  const Pulsar({
    super.key,
    required this.child,
    this.ativo = true,
    this.escala = 1.08,
    this.periodo = const Duration(milliseconds: 1600),
  });

  @override
  State<Pulsar> createState() => _PulsarState();
}

class _PulsarState extends State<Pulsar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.periodo);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _atualizar();
  }

  @override
  void didUpdateWidget(covariant Pulsar old) {
    super.didUpdateWidget(old);
    _atualizar();
  }

  void _atualizar() {
    if (widget.ativo && !semMovimento(context)) {
      if (!_c.isAnimating) _c.repeat(reverse: true);
    } else {
      _c.stop();
      _c.value = 0;
    }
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
      child: widget.child,
      builder: (_, child) => Transform.scale(
        scale: 1 + (widget.escala - 1) * Curves.easeInOut.transform(_c.value),
        child: child,
      ),
    );
  }
}

/// Flutua suavemente para cima e para baixo (ilustrações com emoji).
class Flutuar extends StatefulWidget {
  final Widget child;
  final double altura;
  const Flutuar({super.key, required this.child, this.altura = 8});

  @override
  State<Flutuar> createState() => _FlutuarState();
}

class _FlutuarState extends State<Flutuar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!semMovimento(context) && !_c.isAnimating) _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (_, child) => Transform.translate(
      offset: Offset(0, -widget.altura * Curves.easeInOut.transform(_c.value)),
      child: child,
    ),
  );
}

/// Acena uma vez (ex.: 👋 na saudação) e repete de vez em quando.
class Acenar extends StatefulWidget {
  final Widget child;
  const Acenar({super.key, required this.child});

  @override
  State<Acenar> createState() => _AcenarState();
}

class _AcenarState extends State<Acenar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      if (mounted && !semMovimento(context)) _c.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => _c.forward(from: 0),
    child: AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (_, child) {
        final t = _c.value;
        final ang = math.sin(t * math.pi * 6) * 0.45 * (1 - t);
        return Transform.rotate(angle: ang, alignment: const Alignment(0.2, 0.8), child: child);
      },
    ),
  );
}

// ───────────────────────── Esqueleto (carregamento) ─────────────────────────

/// Linhas cinzentas com brilho a passar, enquanto os dados carregam.
class Esqueleto extends StatefulWidget {
  final int linhas;
  final double altura;
  const Esqueleto({super.key, this.linhas = 3, this.altura = 14});

  @override
  State<Esqueleto> createState() => _EsqueletoState();
}

class _EsqueletoState extends State<Esqueleto> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.07);
    final brilho = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.14);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < widget.linhas; i++)
            Container(
              height: widget.altura,
              width: i == widget.linhas - 1 ? 160 : double.infinity,
              margin: const EdgeInsets.symmetric(vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  colors: [base, brilho, base],
                  stops: [
                    (_c.value - 0.3).clamp(0.0, 1.0),
                    _c.value,
                    (_c.value + 0.3).clamp(0.0, 1.0),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ───────────────────────── Overlays: confetes e valor flutuante ─────────────────────────

/// Chuva de confetes por cima do ecrã (metas, conquistas, mês com sobra).
void lancarConfetes(BuildContext context, {int quantidade = 90}) {
  if (semMovimento(context)) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  HapticFeedback.heavyImpact();
  late OverlayEntry entrada;
  entrada = OverlayEntry(
    builder: (_) => IgnorePointer(
      child: _Confetes(quantidade: quantidade, aoTerminar: () => entrada.remove()),
    ),
  );
  overlay.insert(entrada);
}

class _Particula {
  final double x, vx, vy, rot, vrot, tamanho;
  final Color cor;
  final bool circulo;
  _Particula(math.Random r)
    : x = r.nextDouble(),
      vx = (r.nextDouble() - 0.5) * 0.5,
      vy = 0.35 + r.nextDouble() * 0.75,
      rot = r.nextDouble() * math.pi,
      vrot = (r.nextDouble() - 0.5) * 12,
      tamanho = 6 + r.nextDouble() * 7,
      circulo = r.nextBool(),
      cor = const [
        Cores.roxo,
        Cores.lilasForte,
        Color(0xFFFFD54F),
        Cores.verde,
        Color(0xFFFF6B9D),
        Color(0xFF4FC3F7),
      ][r.nextInt(6)];
}

class _Confetes extends StatefulWidget {
  final int quantidade;
  final VoidCallback aoTerminar;
  const _Confetes({required this.quantidade, required this.aoTerminar});

  @override
  State<_Confetes> createState() => _ConfetesState();
}

class _ConfetesState extends State<_Confetes> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  late final List<_Particula> _p = List.generate(
    widget.quantidade,
    (_) => _Particula(math.Random()),
  );

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(widget.aoTerminar);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) => CustomPaint(size: Size.infinite, painter: _PintorConfetes(_p, _c.value)),
  );
}

class _PintorConfetes extends CustomPainter {
  final List<_Particula> p;
  final double t;
  _PintorConfetes(this.p, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final q in p) {
      // Lançados do topo, com "gravidade" e oscilação lateral.
      final x = (q.x + q.vx * t + math.sin(t * 9 + q.rot) * 0.02) * size.width;
      final y = (-0.1 + q.vy * t + 0.6 * t * t) * size.height;
      paint.color = q.cor.withValues(alpha: (1 - math.max(0.0, t - 0.75) * 4).clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(q.rot + q.vrot * t);
      if (q.circulo) {
        canvas.drawCircle(Offset.zero, q.tamanho / 2.4, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: q.tamanho, height: q.tamanho * 0.45),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PintorConfetes old) => old.t != t;
}

/// Mostra um texto que sobe e desaparece a partir de [contexto]
/// (ex.: "−25 MT" saindo do botão rápido tocado).
void mostrarFlutuante(BuildContext contexto, String texto, {Color cor = Cores.roxo}) {
  if (semMovimento(contexto)) return;
  final overlay = Overlay.maybeOf(contexto, rootOverlay: true);
  final box = contexto.findRenderObject() as RenderBox?;
  if (overlay == null || box == null || !box.attached) return;
  final centro = box.localToGlobal(box.size.center(Offset.zero));
  late OverlayEntry e;
  e = OverlayEntry(
    builder: (_) => Positioned(
      left: centro.dx - 60,
      top: centro.dy - 20,
      width: 120,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          onEnd: () => e.remove(),
          builder: (_, t, child) => Opacity(
            opacity: t < 0.6 ? 1 : (1 - (t - 0.6) / 0.4),
            child: Transform.translate(
              offset: Offset(0, -70 * t),
              child: Transform.scale(
                scale: 0.8 + 0.4 * Curves.elasticOut.transform(math.min(1.0, t * 1.6)),
                child: child,
              ),
            ),
          ),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: cor,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: cor.withValues(alpha: 0.4), blurRadius: 12)],
              ),
              child: Text(
                texto,
                style: const TextStyle(
                  fontFamily: 'Roboto',
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  overlay.insert(e);
}

// ───────────────────────── Transição entre separadores ─────────────────────────

/// "Fade through" (Material motion): o ecrã antigo desaparece e o novo
/// entra a crescer de 94% para 100%.
Widget transicaoSeparador(Widget child, Animation<double> a) {
  final entra = CurvedAnimation(
    parent: a,
    curve: const Interval(0.3, 1, curve: Curves.easeOutCubic),
  );
  return FadeTransition(
    opacity: entra,
    child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(entra), child: child),
  );
}
