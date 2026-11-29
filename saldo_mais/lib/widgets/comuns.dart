// Componentes visuais partilhados, no estilo do modelo roxo:
// cartões cinza muito claros e planos, ícones de linha dentro de círculos
// brancos, títulos de secção com "Ver todos", valores negativos em vermelho.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/phosphor.dart';
import '../utils/formato.dart';
import '../utils/icones.dart';
import 'animacoes.dart';

bool eEscuro(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

/// Cor de fundo dos cartões "cinza" (linhas, listas).
Color corCinza(BuildContext c) => eEscuro(c) ? Cores.cartaoEscuro : Cores.cinza;

/// Cartão arredondado e plano (sem sombra), cinza claro por defeito.
class Cartao extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? cor;
  final Gradient? gradiente;
  final VoidCallback? onTap;
  final double raio;
  final bool contorno;

  const Cartao({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.cor,
    this.gradiente,
    this.onTap,
    this.raio = kRaio,
    this.contorno = false,
  });

  @override
  Widget build(BuildContext context) {
    final raioB = BorderRadius.circular(raio);
    final cartao = DecoratedBox(
      decoration: BoxDecoration(
        color: gradiente == null ? (cor ?? corCinza(context)) : null,
        gradient: gradiente,
        borderRadius: raioB,
        border: contorno ? Border.all(color: Theme.of(context).colorScheme.outlineVariant) : null,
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
    if (onTap == null) return cartao;
    return Pressionavel(escala: 0.98, vibrar: false, onTap: () {}, child: cartao);
  }
}

/// Ícone de linha dentro de um círculo (branco sobre cinza, ou cinza sobre branco).
class CirculoIcone extends StatelessWidget {
  final IconData icon;
  final double tamanho;
  final Color? fundo;
  final Color? cor;
  const CirculoIcone(this.icon, {super.key, this.tamanho = 46, this.fundo, this.cor});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(color: fundo ?? cs.surface, shape: BoxShape.circle),
      child: Icon(icon, size: tamanho * 0.46, color: cor ?? cs.onSurface),
    );
  }
}

/// Compatibilidade: ícone num círculo com tom da cor dada.
class IconeCirculo extends StatelessWidget {
  final IconData icon;
  final Color cor;
  final double tamanho;
  final bool solido;
  const IconeCirculo(this.icon, this.cor, {super.key, this.tamanho = 46, this.solido = false});

  @override
  Widget build(BuildContext context) => CirculoIcone(
    icon,
    tamanho: tamanho,
    fundo: solido ? cor : cor.withValues(alpha: eEscuro(context) ? 0.22 : 0.10),
    cor: solido ? Colors.white : cor,
  );
}

/// Botão circular branco com contorno fino (cabeçalhos: pesquisa, alertas…).
class BotaoCirculo extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String dica;
  final bool ponto;
  const BotaoCirculo({
    super.key,
    required this.icon,
    required this.onTap,
    required this.dica,
    this.ponto = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: dica,
      child: Pressionavel(
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: cs.surface,
            shape: BoxShape.circle,
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 22, color: cs.onSurface),
              if (ponto)
                Positioned(
                  top: 12,
                  right: 13,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Cores.vermelho,
                      shape: BoxShape.circle,
                      border: Border.all(color: cs.surface, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Título de secção com ação discreta ("Ver todos").
class SecaoTitulo extends StatelessWidget {
  final String titulo;
  final String? acao;
  final VoidCallback? onAcao;
  const SecaoTitulo(this.titulo, {super.key, this.acao, this.onAcao});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 26, 0, 12),
      child: Row(
        children: [
          Expanded(child: Text(titulo, style: Theme.of(context).textTheme.titleLarge)),
          if (acao != null)
            GestureDetector(
              onTap: onAcao,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Text(
                  acao!,
                  style: TextStyle(
                    color: cs.onSurfaceVariant,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Barra de progresso fina e animada.
class BarraProgresso extends StatelessWidget {
  final double fracao;
  final Color cor;
  final double altura;
  final Color? fundo;
  const BarraProgresso(this.fracao, this.cor, {super.key, this.altura = 8, this.fundo});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(altura),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: fracao.clamp(0, 1).toDouble()),
        duration: semMovimento(context) ? Duration.zero : const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => LinearProgressIndicator(
          value: v,
          minHeight: altura,
          color: cor,
          backgroundColor: fundo ?? Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
    );
  }
}

/// Atalho em cartão lilás com ícone num círculo branco ("Quick Menu").
class AtalhoLilas extends StatelessWidget {
  final IconData icon;
  final String rotulo;
  final VoidCallback onTap;
  final double largura;
  const AtalhoLilas({
    super.key,
    required this.icon,
    required this.rotulo,
    required this.onTap,
    this.largura = 128,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: largura,
      child: Cartao(
        gradiente: eEscuro(context) ? null : Cores.gradienteLilas,
        cor: eEscuro(context) ? Cores.cartaoEscuro : null,
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CirculoIcone(icon, tamanho: 42),
            const SizedBox(height: 18),
            Text(
              rotulo,
              maxLines: 2,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, height: 1.25),
            ),
          ],
        ),
      ),
    );
  }
}

/// Botão redondo com rótulo (linha de ações).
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
    return Pressionavel(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: destaque ? cs.primary : corCinza(context),
            ),
            child: Icon(icon, color: destaque ? Colors.white : cs.onSurface, size: 24),
          ),
          const SizedBox(height: 7),
          Text(rotulo, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

/// Segmentos (ex.: Categorias / Metas / Reserva) com indicador branco que desliza.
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
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: corCinza(context), borderRadius: BorderRadius.circular(16)),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              alignment: Alignment(n == 1 ? 0 : -1 + 2 * i / (n - 1), 0),
              duration: Mov.medio,
              curve: Curves.easeOutCubic,
              child: FractionallySizedBox(
                widthFactor: 1 / n,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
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
                      height: 42,
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: Mov.medio,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: o.$1 == selecionado ? FontWeight.w600 : FontWeight.w500,
                            fontSize: 14,
                            color: o.$1 == selecionado ? cs.onSurface : cs.onSurfaceVariant,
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

/// Linha de transação (estilo "Recent Transactions"): fundo cinza claro,
/// ícone num círculo branco, título, data e valor (negativo a vermelho).
class LinhaMovimento extends StatelessWidget {
  final IconData icon;
  final String titulo;
  final String subtitulo;
  final int valor;
  final bool entrada;
  final VoidCallback? onTap;
  final Widget? etiqueta;

  const LinhaMovimento({
    super.key,
    required this.icon,
    required this.titulo,
    required this.subtitulo,
    required this.valor,
    this.entrada = false,
    this.onTap,
    this.etiqueta,
    // Aceites por compatibilidade com chamadas antigas (ignorados).
    Color? cor,
    String? emoji,
  });

  factory LinhaMovimento.gasto(Gasto g, Categoria? c, {VoidCallback? onTap, bool comData = true}) {
    final titulo = g.descricao.isNotEmpty ? g.descricao : (c?.nome ?? 'Gasto');
    final partes = <String>[
      comData ? '${dataCurta(g.dataHora)}, ${hora(g.dataHora)}' : hora(g.dataHora),
      c?.nome ?? '',
      if (g.motivo != null) (g.motivo == 'trabalho' ? 'Trabalho' : 'Lazer'),
    ]..removeWhere((e) => e.isEmpty);
    return LinhaMovimento(
      icon: icone(c?.icone),
      titulo: titulo,
      subtitulo: partes.join(' · '),
      valor: g.valor,
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Cartao(
        raio: 18,
        padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
        onTap: onTap,
        child: Row(
          children: [
            CirculoIcone(icon, tamanho: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  const SizedBox(height: 3),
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
              formato: (v) => '${entrada ? '+' : '−'}${mt(v)}',
              estilo: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: entrada ? Cores.verde : Cores.vermelho,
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
  final IconData icon;
  final String texto;
  const EstadoVazio(this.icon, this.texto, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
      child: Column(
        children: [
          CirculoIcone(icon, tamanho: 56, fundo: cs.surface, cor: cs.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            texto,
            textAlign: TextAlign.center,
            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 14, height: 1.4),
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
        fontSize: grande ? 28 : 17,
        fontWeight: grande ? FontWeight.w700 : FontWeight.w500,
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
          style: FilledButton.styleFrom(
            backgroundColor: perigo ? Cores.vermelho : null,
            minimumSize: const Size(100, 46),
          ),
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
            style: FilledButton.styleFrom(minimumSize: const Size(90, 46)),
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
          if (ajuda != null) ...[Text(ajuda), const SizedBox(height: 14)],
          CampoValor(controller: ctl, autofocus: true),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(90, 46)),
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
      content: acao == null
          ? Text(texto)
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(texto),
                const SizedBox(height: 8),
                // Barra fina com o tempo que falta para poder desfazer.
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 1, end: 0),
                  duration: duracao,
                  builder: (_, v, _) => ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: v,
                      minHeight: 2.5,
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

/// Mostra a confirmação de uma ação com o botão "Desfazer" (6 segundos).
/// A ação também fica em Perfil › Últimas ações para desfazer mais tarde.
void avisoComDesfazer(BuildContext context, AppState s, String texto) {
  final id = s.ultimaAcao;
  HapticFeedback.lightImpact();
  snack(
    context,
    texto,
    segundos: 6,
    acao: id == null ? null : SnackBarAction(label: 'Desfazer', onPressed: () => s.desfazer(id)),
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
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: c,
                shape: BoxShape.circle,
                border: Border.all(
                  color: c.toARGB32() == cor
                      ? Theme.of(context).colorScheme.onSurface
                      : Colors.transparent,
                  width: 2.5,
                ),
              ),
              child: c.toARGB32() == cor
                  ? const Icon(PhosphorIconsRegular.check, color: Colors.white, size: 18)
                  : null,
            ),
          ),
      ],
    );
  }
}

/// Seletor de ícone (grelha de ícones de linha).
class SeletorIcone extends StatelessWidget {
  final String icone;
  final ValueChanged<String> onChanged;
  const SeletorIcone({super.key, required this.icone, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final e in icones.entries)
          Pressionavel(
            onTap: () => onChanged(e.key),
            child: AnimatedContainer(
              duration: Mov.medio,
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: e.key == icone ? cs.primary : corCinza(context),
                shape: BoxShape.circle,
              ),
              child: Icon(e.value, color: e.key == icone ? Colors.white : cs.onSurface, size: 22),
            ),
          ),
      ],
    );
  }
}

/// Seletor de categoria em chips com ícone.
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
            avatar: Icon(
              icone(c.icone),
              size: 17,
              color: c.id == selecionada ? Colors.white : Theme.of(context).colorScheme.onSurface,
            ),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: 16),
            const Row(
              children: [
                Expanded(
                  child: _BotaoMotivo('trabalho', 'Trabalho', PhosphorIconsRegular.briefcase),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: _BotaoMotivo('lazer', 'Lazer', PhosphorIconsRegular.gameController),
                ),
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
  final IconData icon;
  const _BotaoMotivo(this.valor, this.rotulo, this.icon);

  @override
  Widget build(BuildContext context) {
    final principal = valor == 'trabalho';
    return Cartao(
      cor: principal ? Cores.roxo : null,
      padding: const EdgeInsets.all(18),
      onTap: () => Navigator.pop(context, valor),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CirculoIcone(icon, tamanho: 44, cor: principal ? Cores.roxo : null),
          const SizedBox(height: 18),
          Text(
            rotulo,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: principal ? Colors.white : null,
            ),
          ),
        ],
      ),
    );
  }
}
