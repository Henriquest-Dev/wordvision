// Metas (4.8): criar metas, depositar/retirar, progresso e celebração.
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';
import '../widgets/registo.dart';

class MetasView extends StatelessWidget {
  const MetasView({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final ativas = s.metas.where((m) => !m.concluida).toList();
    final concluidas = s.metas.where((m) => m.concluida).toList();
    final totalGuardado = ativas.fold(0, (a, m) => a + m.valorAtual);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 120),
      children: [
        Cartao(
          gradiente: const LinearGradient(colors: [Cores.lilas, Cores.lilasMedio]),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Guardado em metas',
                      style: TextStyle(color: Cores.roxoEscuro, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      mt(totalGuardado),
                      style: const TextStyle(
                        color: Cores.roxoProfundo,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => editarMeta(context, s, null),
                icon: const Icon(PhosphorIconsBold.plus),
                label: const Text('Nova'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (ativas.isEmpty)
          const Cartao(
            child: EstadoVazio(
              '🎯',
              'Ainda não tens metas. Cria uma (ex.: Roupa 5.000 MT) e começa a guardar.',
            ),
          ),
        for (var i = 0; i < ativas.length; i++) ...[
          Surgir(
            indice: i,
            child: CartaoMeta(meta: ativas[i], destaque: i == 0),
          ),
          const SizedBox(height: 12),
        ],
        if (concluidas.isNotEmpty) ...[
          const SecaoTitulo('Concluídas'),
          for (final m in concluidas)
            Cartao(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              onTap: () => editarMeta(context, s, m),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const IconeCirculo(
                  PhosphorIconsBold.check,
                  Cores.verde,
                  solido: true,
                  tamanho: 40,
                ),
                title: Text(m.nome, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Meta de ${mt(m.valorAlvo)}'),
              ),
            ),
        ],
      ],
    );
  }
}

/// Cartão de meta (o primeiro fica em roxo cheio, como no modelo).
class CartaoMeta extends StatelessWidget {
  final Meta meta;
  final bool destaque;
  const CartaoMeta({super.key, required this.meta, this.destaque = false});

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final cs = Theme.of(context).colorScheme;
    final m = meta;
    final fg = destaque ? Colors.white : cs.onSurface;
    final sub = destaque ? Colors.white70 : cs.onSurfaceVariant;
    final semana = m.porSemana(s.hoje);
    return Cartao(
      cor: destaque ? Cores.roxo : null,
      onTap: () => editarMeta(context, s, m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flutuar(
                altura: 4,
                child: Container(
                  width: 50,
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: destaque ? Colors.white : Cores.roxo.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Text(m.emoji, style: const TextStyle(fontSize: 26)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.nome,
                      style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 17),
                    ),
                    Text(
                      m.dataAlvo == null ? 'Sem data' : 'Até ${dataNumerica(m.dataAlvo!)}',
                      style: TextStyle(color: sub, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Text(
                '${(m.fracao * 100).round()}%',
                style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: mt(m.valorAtual),
                  style: TextStyle(color: fg, fontSize: 22, fontWeight: FontWeight.w900),
                ),
                TextSpan(
                  text: ' / ${mt(m.valorAlvo)}',
                  style: TextStyle(color: sub, fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          BarraProgresso(
            m.fracao,
            destaque ? Colors.white : Cores.roxo,
            fundo: destaque ? Colors.white24 : null,
          ),
          const SizedBox(height: 10),
          Text(
            m.falta == 0
                ? 'Meta atingida! 🎉'
                : 'Faltam ${mt(m.falta)}'
                      '${semana != null ? ' · guarda ${mt(semana)} por semana para chegar a tempo' : ''}',
            style: TextStyle(color: sub, fontSize: 13, height: 1.3),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: destaque ? Colors.white : Cores.roxo,
                    foregroundColor: destaque ? Cores.roxo : Colors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => depositarMeta(context, m),
                  child: const Text('Depositar'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: fg,
                    side: BorderSide(color: destaque ? Colors.white54 : cs.outlineVariant),
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: m.valorAtual == 0 ? null : () => _retirar(context, m),
                  child: const Text('Retirar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _retirar(BuildContext context, Meta m) async {
    final s = context.read<AppState>();
    final v = await pedirValor(
      context,
      titulo: 'Retirar de ${m.nome}',
      ajuda: 'Disponível: ${mt(m.valorAtual, forcar: true)}',
    );
    if (v == null || !context.mounted) return;
    if (v > m.valorAtual) {
      snack(context, 'Só tens ${mt(m.valorAtual, forcar: true)} nesta meta.');
      return;
    }
    final motivo = await pedirTexto(context, titulo: 'Porque vais retirar?');
    if (motivo == null || !context.mounted) return;
    final ok = await confirmar(
      context,
      titulo: 'Confirmar retirada',
      texto: 'Retirar ${mt(v, forcar: true)} da meta ${m.nome}? O valor volta para o saldo do mês.',
      sim: 'Retirar',
    );
    if (ok) await s.retirarMeta(m, v, motivo);
  }
}

/// Depósito numa meta, com celebração se ficar atingida.
Future<void> depositarMeta(BuildContext context, Meta m) async {
  final s = context.read<AppState>();
  final v = await pedirValor(
    context,
    titulo: 'Depositar em ${m.nome}',
    inicial: m.falta > 0 ? m.falta.clamp(0, s.livre > 0 ? s.livre : m.falta) : null,
    ajuda: 'Saldo livre do mês: ${mt(s.livre, forcar: true)}',
  );
  if (v == null || !context.mounted) return;
  final atingida = await s.depositarMeta(m, v);
  if (!context.mounted) return;
  if (atingida != null) {
    await celebrarMeta(context, atingida);
  } else {
    snack(context, 'Depositado: ${mt(v, forcar: true)} em ${m.nome}');
  }
  if (context.mounted) await celebrarConquistas(context);
}

/// Animação de celebração + "Queres registar a compra agora?".
Future<void> celebrarMeta(BuildContext context, Meta m) async {
  final s = context.read<AppState>();
  lancarConfetes(context, quantidade: 140);
  final comprar = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.3, end: 1),
        duration: const Duration(milliseconds: 700),
        curve: Curves.elasticOut,
        builder: (_, v, child) => Transform.scale(scale: v, child: child),
        child: Text(m.emoji == '🎯' ? '🎉' : m.emoji, style: const TextStyle(fontSize: 72)),
      ),
      title: Text('Meta "${m.nome}" atingida!', textAlign: TextAlign.center),
      content: Text(
        'Guardaste ${mt(m.valorAtual, forcar: true)}. Queres registar a compra agora?',
        textAlign: TextAlign.center,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Mais tarde')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Registar compra')),
      ],
    ),
  );
  if (comprar != true || !context.mounted) return;
  final cat =
      s.categorias.where((c) => c.nome.startsWith('Roupa')).firstOrNull ??
      s.categorias.where((c) => c.ativa).first;
  int escolhida = cat.id!;
  final ok = await showModalBottomSheet<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Categoria da compra',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            SeletorCategoria(
              categorias: s.categorias.where((c) => c.ativa).toList(),
              selecionada: escolhida,
              onChanged: (v) => set(() => escolhida = v),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Registar compra'),
            ),
          ],
        ),
      ),
    ),
  );
  if (ok == true) {
    await s.comprarMeta(s.metas.firstWhere((x) => x.id == m.id), escolhida);
    if (context.mounted) snack(context, 'Compra registada. Parabéns! 🎉');
  }
}

/// Criar/editar meta.
Future<void> editarMeta(BuildContext context, AppState s, Meta? m) async {
  final nomeCtl = TextEditingController(text: m?.nome ?? '');
  final alvoCtl = TextEditingController(text: m == null ? '' : '${m.valorAlvo}');
  DateTime? data = m?.dataAlvo;
  var ic = m?.icone ?? 'estrela';
  var emoji = m?.emoji ?? '🎯';
  final movimentos = m == null ? <Movimento>[] : await s.repo.movimentosMeta(m.id!);
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(c).viewInsets.bottom + 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                m == null ? 'Nova meta' : 'Editar meta',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nomeCtl,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nome (ex.: Roupa)'),
              ),
              const SizedBox(height: 10),
              CampoValor(controller: alvoCtl, rotulo: 'Valor alvo'),
              const SizedBox(height: 10),
              Cartao(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                cor: Theme.of(c).inputDecorationTheme.fillColor,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(PhosphorIconsBold.calendarBlank),
                  title: Text(data == null ? 'Data alvo (opcional)' : 'Até ${dataNumerica(data!)}'),
                  trailing: data == null
                      ? null
                      : IconButton(
                          icon: const Icon(PhosphorIconsBold.x),
                          onPressed: () => set(() => data = null),
                        ),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: c,
                      initialDate: data ?? s.hoje.add(const Duration(days: 60)),
                      firstDate: s.hoje,
                      lastDate: DateTime(s.hoje.year + 10),
                    );
                    if (d != null) set(() => data = d);
                  },
                ),
              ),
              const SizedBox(height: 14),
              const Text('Emoji', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SeletorEmoji(
                emoji: emoji,
                cor: Cores.roxo.toARGB32(),
                onChanged: (v) => set(() => emoji = v),
              ),
              if (movimentos.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text('Movimentos', style: TextStyle(fontWeight: FontWeight.w700)),
                for (final mv in movimentos.take(10))
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(mv.motivo),
                    subtitle: Text(dataNumerica(mv.data)),
                    trailing: Text(
                      mt(mv.valor, sinal: true),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: mv.valor >= 0 ? Cores.verde : Cores.vermelho,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  if (m != null)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final ok = await confirmar(
                            c,
                            titulo: 'Apagar meta?',
                            texto: m.valorAtual > 0
                                ? 'O valor guardado (${mt(m.valorAtual, forcar: true)}) deixa de estar separado.'
                                : 'Esta ação não pode ser desfeita.',
                            sim: 'Apagar',
                            perigo: true,
                          );
                          if (!ok) return;
                          if (m.valorAtual > 0) {
                            await s.retirarMeta(m, m.valorAtual, 'Meta apagada');
                          }
                          await s.apagarMeta(m.id!);
                          if (c.mounted) Navigator.pop(c);
                        },
                        child: const Text('Apagar'),
                      ),
                    ),
                  if (m != null) const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        final alvo = lerValor(alvoCtl.text);
                        if (nomeCtl.text.trim().isEmpty || alvo == null || alvo <= 0) return;
                        await s.guardarMeta(
                          Meta(
                            id: m?.id,
                            nome: nomeCtl.text.trim(),
                            valorAlvo: alvo,
                            valorAtual: m?.valorAtual ?? 0,
                            dataAlvo: data,
                            icone: ic,
                            emoji: emoji,
                            concluida: m?.concluida ?? false,
                          ),
                        );
                        if (c.mounted) Navigator.pop(c);
                      },
                      child: const Text('Guardar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
