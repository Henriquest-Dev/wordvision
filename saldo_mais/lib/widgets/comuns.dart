// Componentes visuais reutilizados em vários ecrãs.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../utils/icones.dart';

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
    return DecoratedBox(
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
                  const Icon(Icons.chevron_right_rounded, size: 20),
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(altura),
      child: LinearProgressIndicator(
        value: fracao.clamp(0, 1).toDouble(),
        minHeight: altura,
        color: cor,
        backgroundColor: fundo ?? (eEscuro(context) ? Colors.white12 : Cores.lilas),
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
        Material(
          color: destaque ? cs.primary : cs.surface,
          shape: const CircleBorder(),
          elevation: 0,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 60,
              height: 60,
              child: Icon(icon, color: destaque ? cs.onPrimary : cs.onSurface, size: 26),
            ),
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
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(color: cs.surface, borderRadius: BorderRadius.circular(40)),
      child: Row(
        children: [
          for (final o in opcoes)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(o.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: o.$1 == selecionado ? cs.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: Text(
                    o.$2,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: o.$1 == selecionado ? cs.onPrimary : cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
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

  const LinhaMovimento({
    super.key,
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
            IconeCirculo(icon, cor, solido: true, tamanho: 44),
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
            Text(
              '${entrada ? '+' : '−'} ${mt(valor)}',
              style: TextStyle(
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
  final IconData icon;
  final String texto;
  const EstadoVazio(this.icon, this.texto, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        children: [
          IconeCirculo(icon, cs.primary, tamanho: 56),
          const SizedBox(height: 12),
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
  m.showSnackBar(
    SnackBar(
      content: Text(texto),
      action: acao,
      duration: Duration(seconds: segundos),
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
          GestureDetector(
            onTap: () => onChanged(c.toARGB32()),
            child: Container(
              width: 40,
              height: 40,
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
                  ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
                  : null,
            ),
          ),
      ],
    );
  }
}

/// Seletor de ícone.
class SeletorIcone extends StatelessWidget {
  final String icone;
  final int cor;
  final ValueChanged<String> onChanged;
  const SeletorIcone({super.key, required this.icone, required this.cor, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final e in icones.entries)
          GestureDetector(
            onTap: () => onChanged(e.key),
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: e.key == icone ? Color(cor) : Color(cor).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(e.value, color: e.key == icone ? Colors.white : Color(cor), size: 22),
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
    final cs = Theme.of(context).colorScheme;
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
              size: 18,
              color: c.id == selecionada ? cs.onPrimary : Color(c.cor),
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
          children: [
            Text(titulo, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(child: _BotaoMotivo('trabalho', 'Trabalho', Icons.work_rounded)),
                const SizedBox(width: 12),
                Expanded(child: _BotaoMotivo('lazer', 'Lazer', Icons.sports_esports_rounded)),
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
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: valor == 'trabalho' ? cs.primary : cs.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => Navigator.pop(context, valor),
        child: SizedBox(
          height: 110,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 34, color: valor == 'trabalho' ? cs.onPrimary : cs.primary),
              const SizedBox(height: 8),
              Text(
                rotulo,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: valor == 'trabalho' ? cs.onPrimary : cs.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
