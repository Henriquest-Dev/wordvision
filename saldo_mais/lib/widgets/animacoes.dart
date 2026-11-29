// Animações e microinterações do Saldo+: discretas e rápidas (entrada suave,
// escala ao premir, números que contam). Nada de efeitos chamativos.
// Todas respeitam a opção de acessibilidade "remover animações" do Android
// (MediaQuery.disableAnimations): nesse caso aparecem sem movimento.
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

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
    this.deslocamento = 10,
  });

  @override
  State<Surgir> createState() => _SurgirState();
}

class _SurgirState extends State<Surgir> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final Animation<double> _t = CurvedAnimation(parent: _c, curve: Mov.entrada);

  @override
  void initState() {
    super.initState();
    final atraso = widget.atraso + Duration(milliseconds: 40 * widget.indice.clamp(0, 10));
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
          child: child,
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
    this.escala = 0.97,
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
