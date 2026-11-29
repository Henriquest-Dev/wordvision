// Componentes visuais reutilizados em vários ecrãs.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../utils/icones.dart';
import 'animacoes.dart';

bool eEscuro(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

/// Cartão branco muito arredondado (estilo dos modelos).
class Cartao extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? cor;
  final Gradient? gradiente;
  final VoidCallback? onTap;
  final double raio;

  const Cartao({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.cor,
    this.gradiente,
    this.onTap,
    this.raio = kRaio,
  });

  @override
  Widget build(BuildContext context) {
    final fundo = cor ?? Theme.of(context).colorScheme.surface;
    final raioB = BorderRadius.circular(raio);
    final cartao = DecoratedBox(
      decoration: BoxDecoration(
        color: gradiente == null ? fundo : null,
        gradient: gradiente,
        borderRadius: raioB,
        boxShadow: eEscuro(context)
            ? null
            : [
                BoxShadow(
                  color: Cores.roxo.withValues(alpha: 0.06),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: raioB,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: raioB,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    // Cartões tocáveis encolhem ligeiramente sob o dedo.
    if (onTap == null) return cartao;
    return Pressionavel(escala: 0.97, vibrar: false, onTap: () {}, child: cartao);
  }
}

/// Avatar quadrado arredondado com emoji sobre fundo colorido suave.
class EmojiAvatar extends StatelessWidget {
  final String emoji;
  final Color cor;
  final double tamanho;
  final bool forte;
  const EmojiAvatar(this.emoji, this.cor, {super.key, this.tamanho = 46, this.forte = false});

  @override
  Widget build(BuildContext context) {
    final escuro = eEscuro(context);
    return Container(
      width: tamanho,
      height: tamanho,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tamanho * 0.34),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: forte
              ? [Color.lerp(cor, Colors.white, 0.15)!, cor]
              : [
                  cor.withValues(alpha: escuro ? 0.34 : 0.16),
                  cor.withValues(alpha: escuro ? 0.22 : 0.08),
                ],
        ),
        border: Border.all(color: cor.withValues(alpha: escuro ? 0.35 : 0.14)),
      ),
      child: Text(emoji, style: TextStyle(fontSize: tamanho * 0.5, height: 1.15)),
    );
  }
}

/// Título de secção com ação "Ver tudo".
class SecaoTitulo extends StatelessWidget {
  final String titulo;
  final String? acao;
  final VoidCallback? onAcao;
  const SecaoTitulo(this.titulo, {super.key, this.acao, this.onAcao});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 0, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(titulo, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          if (acao != null)
            TextButton(
              onPressed: onAcao,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(acao!, style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 2),
                  const Icon(PhosphorIconsBold.caretRight, size: 20),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Ícone dentro de um círculo colorido.
class IconeCirculo extends StatelessWidget {
  final IconData icon;
  final Color cor;
  final double tamanho;
  final bool solido;
  const IconeCirculo(this.icon, this.cor, {super.key, this.tamanho = 46, this.solido = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(
        color: solido ? cor : cor.withValues(alpha: eEscuro(context) ? 0.25 : 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: solido ? Colors.white : cor, size: tamanho * 0.48),
    );
  }
}

/// Barra de progresso arredondada.
class BarraProgresso extends StatelessWidget {
  final double fracao;
  final Color cor;
  final double altura;
  final Color? fundo;
  const BarraProgresso(this.fracao, this.cor, {super.key, this.altura = 10, this.fundo});

  @override
  Widget build(BuildContext context) {
    // A barra enche-se animada (e anima também quando o valor muda).
    return ClipRRect(
      borderRadius: BorderRadius.circular(altura),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: fracao.clamp(0, 1).toDouble()),
        duration: semMovimento(context) ? Duration.zero : const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: cor),
          duration: const Duration(milliseconds: 400),
          builder: (_, c, _) => LinearProgressIndicator(
            value: v,
            minHeight: altura,
            color: c,
            backgroundColor: fundo ?? (eEscuro(context) ? Colors.white12 : Cores.lilas),
          ),
        ),
      ),
    );
  }
}

/// Botão redondo com rótulo (linha de ações do ecrã Hoje).
class BotaoRedondo extends StatelessWidget {
  final IconData icon;
  final String rotulo;
  final VoidCallback onTap;
  final bool destaque;
  const BotaoRedondo({
    super.key,
    required this.icon,
    required this.rotulo,
    required this.onTap,
    this.destaque = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Pressionavel(
          onTap: onTap,
          child: Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: destaque ? null : cs.surface,
              gradient: destaque
                  ? const LinearGradient(
                      colors: [Color(0xFF8A63FF), Cores.roxo],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              boxShadow: [
                BoxShadow(
                  color: (destaque ? Cores.roxo : Colors.black).withValues(
                    alpha: destaque ? 0.35 : (eEscuro(context) ? 0 : 0.05),
                  ),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Icon(icon, color: destaque ? Colors.white : cs.onSurface, size: 26),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          rotulo,
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: cs.onSurface),
        ),
      ],
    );
  }
}

/// Segmentos em pílula (Hoje / Semana / Mês), como no modelo de estatísticas.
class PilulaSegmentos<T> extends StatelessWidget {
  final List<(T, String)> opcoes;
  final T selecionado;
  final ValueChanged<T> onChanged;
  const PilulaSegmentos({
    super.key,
    required this.opcoes,
    required this.selecionado,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final i = opcoes.indexWhere((o) => o.$1 == selecionado).clamp(0, opcoes.length - 1);
    final n = opcoes.length;
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(color: cs.surface, borderRadius: BorderRadius.circular(40)),
      child: Stack(
        children: [
          // Indicador que desliza até à opção escolhida.
          Positioned.fill(
            child: AnimatedAlign(
              alignment: Alignment(n == 1 ? 0 : -1 + 2 * i / (n - 1), 0),
              duration: Mov.medio,
              curve: Curves.easeOutBack,
              child: FractionallySizedBox(
                widthFactor: 1 / n,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(40),
                    gradient: const LinearGradient(colors: [Color(0xFF8A63FF), Cores.roxo]),
                    boxShadow: [
                      BoxShadow(
                        color: Cores.roxo.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final o in opcoes)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (o.$1 != selecionado) HapticFeedback.selectionClick();
                      onChanged(o.$1);
                    },
                    child: SizedBox(
                      height: 44,
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: Mov.medio,
                          style: TextStyle(
                            fontFamily: 'Roboto',
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            color: o.$1 == selecionado ? Colors.white : cs.onSurfaceVariant,
                          ),
                          child: Text(o.$2),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Linha de gasto/entrada (estilo "Recent Activity").
class LinhaMovimento extends StatelessWidget {
  final IconData icon;
  final Color cor;
  final String titulo;
  final String subtitulo;
  final int valor;
  final bool entrada;
  final VoidCallback? onTap;
  final Widget? etiqueta;
  final String? emoji;

  const LinhaMovimento({
    super.key,
    this.emoji,
    required this.icon,
    required this.cor,
    required this.titulo,
    required this.subtitulo,
    required this.valor,
    this.entrada = false,
    this.onTap,
    this.etiqueta,
  });

  factory LinhaMovimento.gasto(Gasto g, Categoria? c, {VoidCallback? onTap, bool comData = false}) {
    final titulo = g.descricao.isNotEmpty ? g.descricao : (c?.nome ?? 'Gasto');
    final partes = <String>[
      c?.nome ?? '',
      comData ? '${dataCurta(g.dataHora)}, ${hora(g.dataHora)}' : hora(g.dataHora),
      if (g.motivo != null) (g.motivo == 'trabalho' ? 'Trabalho' : 'Lazer'),
    ]..removeWhere((e) => e.isEmpty);
    return LinhaMovimento(
      emoji: c?.emoji,
      icon: icone(c?.icone),
      cor: Color(c?.cor ?? Cores.roxo.toARGB32()),
      titulo: titulo,
      subtitulo: partes.join(' · '),
      valor: g.valor,
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            if (emoji != null)
              EmojiAvatar(emoji!, cor, tamanho: 46)
            else
              IconeCirculo(icon, cor, solido: true, tamanho: 46),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            ?etiqueta,
            const SizedBox(width: 8),
            NumeroAnimado(
              valor,
              formato: (v) => '${entrada ? '+' : '−'} ${mt(v)}',
              estilo: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: entrada ? Cores.verde : cs.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mensagem para listas vazias.
class EstadoVazio extends StatelessWidget {
  final String emoji;
  final String texto;
  const EstadoVazio(this.emoji, this.texto, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        children: [
          Flutuar(
            child: Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Text(emoji, style: const TextStyle(fontSize: 34)),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            texto,
            textAlign: TextAlign.center,
            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 14.5, height: 1.35),
          ),
        ],
      ),
    );
  }
}

/// Campo de valor em MT com teclado numérico.
class CampoValor extends StatelessWidget {
  final TextEditingController controller;
  final String rotulo;
  final bool autofocus;
  final bool grande;
  final ValueChanged<String>? onChanged;
  const CampoValor({
    super.key,
    required this.controller,
    this.rotulo = 'Valor',
    this.autofocus = false,
    this.grande = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: onChanged,
      style: TextStyle(
        fontSize: grande ? 32 : 18,
        fontWeight: grande ? FontWeight.w800 : FontWeight.w600,
      ),
      decoration: InputDecoration(labelText: rotulo, suffixText: 'MT'),
    );
  }
}

/// Diálogo de confirmação simples.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String texto,
  String sim = 'Confirmar',
  String nao = 'Cancelar',
  bool perigo = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(titulo),
      content: Text(texto),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(nao)),
        FilledButton(
          style: perigo ? FilledButton.styleFrom(backgroundColor: Cores.vermelho) : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(sim),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Pede um texto (ex.: motivo de uma retirada).
Future<String?> pedirTexto(
  BuildContext context, {
  required String titulo,
  String rotulo = 'Motivo',
  String? inicial,
  bool obrigatorio = true,
}) async {
  final ctl = TextEditingController(text: inicial);
  return showDialog<String>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => AlertDialog(
        title: Text(titulo),
        content: TextField(
          controller: ctl,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: rotulo),
          onChanged: (_) => set(() {}),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
          FilledButton(
            onPressed: obrigatorio && ctl.text.trim().isEmpty
                ? null
                : () => Navigator.pop(c, ctl.text.trim()),
            child: const Text('OK'),
          ),
        ],
      ),
    ),
  );
}

/// Pede um valor em MT num diálogo.
Future<int?> pedirValor(
  BuildContext context, {
  required String titulo,
  int? inicial,
  String? ajuda,
}) {
  final ctl = TextEditingController(text: inicial?.toString() ?? '');
  return showDialog<int>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(titulo),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (ajuda != null) ...[Text(ajuda), const SizedBox(height: 12)],
          CampoValor(controller: ctl, autofocus: true),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () {
            final v = lerValor(ctl.text);
            if (v != null && v > 0) Navigator.pop(c, v);
          },
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

void snack(BuildContext context, String texto, {SnackBarAction? acao, int segundos = 3}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  final duracao = Duration(seconds: segundos);
  m.showSnackBar(
    SnackBar(
      // Com "DESFAZER", uma barra fina mostra o tempo que falta.
      content: acao == null
          ? Text(texto)
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(texto),
                const SizedBox(height: 8),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 1, end: 0),
                  duration: duracao,
                  builder: (_, v, _) => ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: v,
                      minHeight: 3,
                      color: Cores.lilasForte,
                      backgroundColor: Colors.white12,
                    ),
                  ),
                ),
              ],
            ),
      action: acao,
      duration: duracao,
    ),
  );
}

/// Seletor de cor a partir da paleta.
class SeletorCor extends StatelessWidget {
  final int cor;
  final ValueChanged<int> onChanged;
  const SeletorCor({super.key, required this.cor, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final c in Cores.paleta)
          Pressionavel(
            onTap: () => onChanged(c.toARGB32()),
            child: AnimatedContainer(
              duration: Mov.medio,
              curve: Curves.easeOutBack,
              width: c.toARGB32() == cor ? 46 : 40,
              height: c.toARGB32() == cor ? 46 : 40,
              decoration: BoxDecoration(
                color: c,
                shape: BoxShape.circle,
                border: Border.all(
                  color: c.toARGB32() == cor
                      ? Theme.of(context).colorScheme.onSurface
                      : Colors.transparent,
                  width: 3,
                ),
              ),
              child: c.toARGB32() == cor
                  ? const Icon(PhosphorIconsBold.check, color: Colors.white, size: 20)
                  : null,
            ),
          ),
      ],
    );
  }
}

/// Emojis disponíveis para categorias, botões e metas, agrupados por tema.
const emojisDisponiveis = [
  '🏠',
  '💡',
  '💧',
  '🔥',
  '🚌',
  '🚐',
  '🚕',
  '🏍️',
  '⛽',
  '✈️',
  '🍔',
  '🥖',
  '🍕',
  '🍗',
  '🍚',
  '🥤',
  '🧃',
  '☕',
  '🍰',
  '🛒',
  '📶',
  '📱',
  '💻',
  '🎧',
  '🎮',
  '🎬',
  '⚽',
  '🎉',
  '👕',
  '👟',
  '💄',
  '💈',
  '📚',
  '✏️',
  '🎓',
  '💊',
  '🩺',
  '🎁',
  '💼',
  '🛠️',
  '🐷',
  '💰',
  '🎯',
  '⭐',
  '🚀',
  '🏖️',
  '❤️',
  '📦',
  '📌',
  '🧾',
];

/// Seletor de emoji (grelha).
class SeletorEmoji extends StatelessWidget {
  final String emoji;
  final int cor;
  final ValueChanged<String> onChanged;
  const SeletorEmoji({super.key, required this.emoji, required this.cor, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final e in emojisDisponiveis)
          Pressionavel(
            onTap: () => onChanged(e),
            child: AnimatedContainer(
              duration: Mov.medio,
              curve: Curves.easeOutBack,
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: e == emoji ? Color(cor).withValues(alpha: 0.22) : Colors.transparent,
                border: Border.all(color: e == emoji ? Color(cor) : Colors.transparent, width: 2),
              ),
              child: AnimatedScale(
                scale: e == emoji ? 1.15 : 1,
                duration: Mov.medio,
                curve: Curves.easeOutBack,
                child: Text(e, style: const TextStyle(fontSize: 24)),
              ),
            ),
          ),
      ],
    );
  }
}

/// Seletor de categoria em grelha de chips.
class SeletorCategoria extends StatelessWidget {
  final List<Categoria> categorias;
  final int? selecionada;
  final ValueChanged<int> onChanged;
  const SeletorCategoria({
    super.key,
    required this.categorias,
    required this.selecionada,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final c in categorias)
          ChoiceChip(
            selected: c.id == selecionada,
            onSelected: (_) => onChanged(c.id!),
            avatar: Text(c.emoji, style: const TextStyle(fontSize: 16)),
            label: Text(c.nome),
          ),
      ],
    );
  }
}

/// Dois botões grandes para escolher o motivo do gasto de internet.
Future<String?> pedirMotivoInternet(
  BuildContext context, {
  String titulo = 'Este pacote é para quê?',
}) {
  return showModalBottomSheet<String>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(titulo, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(child: Surgir(child: _BotaoMotivo('trabalho', 'Trabalho', '💼'))),
                const SizedBox(width: 12),
                Expanded(child: Surgir(indice: 1, child: _BotaoMotivo('lazer', 'Lazer', '🎮'))),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _BotaoMotivo extends StatelessWidget {
  final String valor;
  final String rotulo;
  final String emoji;
  const _BotaoMotivo(this.valor, this.rotulo, this.emoji);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final principal = valor == 'trabalho';
    return Pressionavel(
      onTap: () => Navigator.pop(context, valor),
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: principal ? null : cs.surfaceContainerHighest,
          gradient: principal
              ? const LinearGradient(
                  colors: [Color(0xFF8A63FF), Cores.roxo],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 38)),
            const SizedBox(height: 8),
            Text(
              rotulo,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: principal ? Colors.white : cs.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
