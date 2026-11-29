// Metas: plano de poupança (quanto guardar por mês para cada meta e para a
// reserva de emergência), cartões de progresso, guardar/retirar e comprar.
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/phosphor.dart';
import '../utils/formato.dart';
import '../utils/icones.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';
import '../widgets/registo.dart';

/// Quanto guardar por mês para chegar à meta a tempo (null = sem data).
int? porMes(Meta m, DateTime hoje) {
  if (m.dataAlvo == null || m.falta == 0) return null;
  final dias = m.dataAlvo!.difference(hoje).inDays;
  final meses = (dias / 30).ceil();
  return meses <= 0 ? m.falta : (m.falta / meses).ceil();
}

class MetasScreen extends StatelessWidget {
  const MetasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Metas'),
        actions: [
          IconButton(
            tooltip: 'Nova meta',
            icon: const Icon(PhosphorIconsRegular.plus),
            onPressed: () => editarMeta(context, s, null),
          ),
        ],
      ),
      body: const MetasView(),
    );
  }
}

class MetasView extends StatelessWidget {
  const MetasView({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final ativas = s.metas.where((m) => !m.concluida).toList();
    final concluidas = s.metas.where((m) => m.concluida).toList();
    var i = 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(kGutter, 4, kGutter, 40),
      children: [
        Surgir(
          indice: i++,
          child: _PlanoPoupanca(ativas: ativas),
        ),
        const SecaoTitulo('As tuas metas'),
        if (ativas.isEmpty)
          Cartao(
            onTap: () => editarMeta(context, s, null),
            child: const EstadoVazio(
              PhosphorIconsRegular.flag,
              'Ainda não tens metas. Toca aqui para criar a primeira (ex.: Roupa, 5.000 MT até março).',
            ),
          ),
        for (var j = 0; j < ativas.length; j++)
          Surgir(
            indice: i++,
            child: CartaoMeta(meta: ativas[j], destaque: j == 0),
          ),
        if (concluidas.isNotEmpty) ...[
          const SecaoTitulo('Concluídas'),
          for (final m in concluidas)
            LinhaMovimento(
              icon: PhosphorIconsRegular.checkCircle,
              titulo: m.nome,
              subtitulo: 'Meta de ${mt(m.valorAlvo)} concluída',
              valor: m.valorAlvo,
              onTap: () => editarMeta(context, s, m),
            ),
        ],
      ],
    );
  }
}

/// Plano: quanto guardar por mês (metas + reserva) e quanto sobra do salário.
class _PlanoPoupanca extends StatelessWidget {
  final List<Meta> ativas;
  const _PlanoPoupanca({required this.ativas});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final paraMetas = ativas.fold(0, (a, m) => a + (porMes(m, s.hoje) ?? 0));
    final reserva = s.config.reservaSugerida(s.config.salario);
    final fixas = s.fixasMes.where((f) => f.recorrente).fold(0, (a, f) => a + f.valor);
    final sobra = s.config.salario - fixas - paraMetas - reserva;
    Widget linha(IconData i, String r, int v, {bool forte = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          CirculoIcone(i, tamanho: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Text(r, style: TextStyle(fontWeight: forte ? FontWeight.w600 : FontWeight.w400)),
          ),
          Text(
            mt(v),
            style: TextStyle(fontWeight: FontWeight.w600, color: v < 0 ? Cores.vermelho : null),
          ),
        ],
      ),
    );
    return Cartao(
      gradiente: eEscuro(context) ? null : Cores.gradienteLilas,
      raio: 26,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Guardar por mês', style: TextStyle(color: cs.onSurfaceVariant)),
          const SizedBox(height: 4),
          NumeroAnimado(
            paraMetas + reserva,
            estilo: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          linha(PhosphorIconsRegular.flag, 'Metas (${ativas.length})', paraMetas),
          linha(PhosphorIconsRegular.piggyBank, 'Reserva de emergência', reserva),
          Divider(height: 18, color: cs.surface),
          linha(PhosphorIconsRegular.wallet, 'Sobra do salário para viver', sobra, forte: true),
          if (sobra < 0)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'O plano passa o teu salário. Adia uma meta ou reduz o valor.',
                style: TextStyle(color: Cores.vermelho, fontSize: 12.5),
              ),
            ),
        ],
      ),
    );
  }
}

/// Cartão de meta (o primeiro em roxo, os outros em cinza).
class CartaoMeta extends StatelessWidget {
  final Meta meta;
  final bool destaque;
  const CartaoMeta({super.key, required this.meta, this.destaque = false});

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final cs = Theme.of(context).colorScheme;
    final m = meta;
    final txt = destaque ? Colors.white : cs.onSurface;
    final sub = destaque ? Colors.white.withValues(alpha: 0.78) : cs.onSurfaceVariant;
    final mes = porMes(m, s.hoje);
    final semana = m.porSemana(s.hoje);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Cartao(
        cor: destaque ? Cores.roxo : null,
        raio: 24,
        padding: const EdgeInsets.all(18),
        onTap: () => editarMeta(context, s, m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CirculoIcone(
                  icone(m.icone),
                  tamanho: 46,
                  fundo: destaque ? Colors.white : null,
                  cor: destaque ? Cores.roxo : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.nome,
                        style: TextStyle(color: txt, fontWeight: FontWeight.w600, fontSize: 16),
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
                  style: TextStyle(color: txt, fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: mt(m.valorAtual),
                    style: TextStyle(color: txt, fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text: '  de ${mt(m.valorAlvo)}',
                    style: TextStyle(color: sub),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            BarraProgresso(
              m.fracao,
              destaque ? Colors.white : Cores.roxo,
              altura: 6,
              fundo: destaque ? Colors.white24 : cs.surface,
            ),
            const SizedBox(height: 10),
            Text(
              m.falta == 0
                  ? 'Meta atingida.'
                  : mes != null
                  ? 'Guarda ${mt(mes)} por mês (${mt(semana ?? 0)} por semana) para chegar a tempo.'
                  : 'Faltam ${mt(m.falta)}.',
              style: TextStyle(color: sub, fontSize: 13, height: 1.35),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: destaque ? Colors.white : Cores.roxo,
                      foregroundColor: destaque ? Cores.roxo : Colors.white,
                      minimumSize: const Size.fromHeight(46),
                    ),
                    onPressed: () => depositarMeta(context, m),
                    child: Text(m.atingida ? 'Comprar' : 'Guardar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: txt,
                      side: BorderSide(color: destaque ? Colors.white38 : cs.outlineVariant),
                      minimumSize: const Size.fromHeight(46),
                    ),
                    onPressed: m.valorAtual == 0 ? null : () => _retirar(context, m),
                    child: const Text('Retirar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _retirar(BuildContext context, Meta m) async {
    final s = context.read<AppState>();
    final v = await pedirValor(
      context,
      titulo: 'Retirar de ${m.nome}',
      ajuda: 'Disponível: ${mt(m.valorAtual, forcar: true)}. O valor volta ao teu saldo.',
    );
    if (v == null || !context.mounted) return;
    if (v > m.valorAtual) {
      snack(context, 'Só tens ${mt(m.valorAtual, forcar: true)} nesta meta.');
      return;
    }
    final motivo = await pedirTexto(context, titulo: 'Porque vais retirar?');
    if (motivo == null || !context.mounted) return;
    await s.retirarMeta(m, v, motivo);
    if (context.mounted) {
      avisoComDesfazer(context, s, 'Retirado ${mt(v, forcar: true)} de ${m.nome}');
    }
  }
}

/// Guardar dinheiro numa meta (ou comprar, se já foi atingida).
Future<void> depositarMeta(BuildContext context, Meta m) async {
  final s = context.read<AppState>();
  if (m.atingida) {
    await celebrarMeta(context, m);
    return;
  }
  final v = await pedirValor(
    context,
    titulo: 'Guardar em ${m.nome}',
    inicial: (porMes(m, s.hoje) ?? m.falta).clamp(0, m.falta),
    ajuda: 'Saldo livre: ${mt(s.livre, forcar: true)}. Faltam ${mt(m.falta, forcar: true)}.',
  );
  if (v == null || !context.mounted) return;
  final atingida = await s.depositarMeta(m, v);
  if (!context.mounted) return;
  avisoComDesfazer(context, s, 'Guardado ${mt(v, forcar: true)} em ${m.nome}');
  if (atingida != null) await celebrarMeta(context, atingida);
  if (context.mounted) await celebrarConquistas(context);
}

/// Meta atingida: pergunta se quer registar a compra agora.
Future<void> celebrarMeta(BuildContext context, Meta m) async {
  final s = context.read<AppState>();
  final comprar = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.6, end: 1),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutBack,
        builder: (_, v, child) => Transform.scale(scale: v, child: child),
        child: const CirculoIcone(
          PhosphorIconsRegular.checkCircle,
          tamanho: 72,
          fundo: Cores.lilas,
          cor: Cores.roxo,
        ),
      ),
      title: Text('Meta "${m.nome}" atingida', textAlign: TextAlign.center),
      content: Text(
        'Guardaste ${mt(m.valorAtual, forcar: true)}. Queres registar a compra agora?',
        textAlign: TextAlign.center,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Mais tarde')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(120, 46)),
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Registar compra'),
        ),
      ],
    ),
  );
  if (comprar != true || !context.mounted) return;
  final cat =
      s.categorias.where((c) => c.nome.startsWith('Roupa')).firstOrNull ??
      s.categorias.where((c) => c.ativa).first;
  var escolhida = cat.id!;
  final ok = await showModalBottomSheet<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Categoria da compra', style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: 14),
            SeletorCategoria(
              categorias: s.categorias.where((c) => c.ativa).toList(),
              selecionada: escolhida,
              onChanged: (v) => set(() => escolhida = v),
            ),
            const SizedBox(height: 18),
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
    if (context.mounted) avisoComDesfazer(context, s, 'Compra registada: ${m.nome}');
  }
}

/// Criar/editar meta.
Future<void> editarMeta(BuildContext context, AppState s, Meta? m) async {
  final nomeCtl = TextEditingController(text: m?.nome ?? '');
  final alvoCtl = TextEditingController(text: m == null ? '' : '${m.valorAlvo}');
  DateTime? data = m?.dataAlvo;
  var ic = m?.icone ?? 'estrela';
  final movimentos = m == null ? <Movimento>[] : await s.repo.movimentosMeta(m.id!);
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (c) => StatefulBuilder(
      builder: (c, set) {
        final alvo = lerValor(alvoCtl.text) ?? 0;
        final previa = data == null || alvo <= 0
            ? null
            : porMes(
                Meta(nome: '', valorAlvo: alvo, valorAtual: m?.valorAtual ?? 0, dataAlvo: data),
                s.hoje,
              );
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(c).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  m == null ? 'Nova meta' : 'Editar meta',
                  style: Theme.of(c).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nomeCtl,
                  autofocus: m == null,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Para quê? (ex.: Roupa, Portátil)'),
                ),
                const SizedBox(height: 12),
                CampoValor(
                  controller: alvoCtl,
                  rotulo: 'Quanto precisas',
                  onChanged: (_) => set(() {}),
                ),
                const SizedBox(height: 12),
                Cartao(
                  raio: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: c,
                      initialDate: data ?? s.hoje.add(const Duration(days: 90)),
                      firstDate: s.hoje,
                      lastDate: DateTime(s.hoje.year + 10),
                    );
                    if (d != null) set(() => data = d);
                  },
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(PhosphorIconsRegular.calendarBlank),
                    title: Text(
                      data == null ? 'Até quando? (opcional)' : 'Até ${dataNumerica(data!)}',
                    ),
                    trailing: data == null
                        ? null
                        : IconButton(
                            icon: const Icon(PhosphorIconsRegular.x, size: 18),
                            onPressed: () => set(() => data = null),
                          ),
                  ),
                ),
                if (previa != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      'Vais precisar de guardar ${mt(previa, forcar: true)} por mês.',
                      style: const TextStyle(color: Cores.roxo, fontWeight: FontWeight.w600),
                    ),
                  ),
                const SizedBox(height: 16),
                Text('Ícone', style: Theme.of(c).textTheme.titleSmall),
                const SizedBox(height: 8),
                SeletorIcone(icone: ic, onChanged: (v) => set(() => ic = v)),
                if (movimentos.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('Movimentos', style: Theme.of(c).textTheme.titleSmall),
                  for (final mv in movimentos.take(10))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(mv.motivo),
                      subtitle: Text(dataNumerica(mv.data)),
                      trailing: Text(
                        mt(mv.valor, sinal: true),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: mv.valor >= 0 ? Cores.verde : Cores.vermelho,
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (m != null) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final ok = await confirmar(
                              c,
                              titulo: 'Apagar meta?',
                              texto: m.valorAtual > 0
                                  ? 'O valor guardado (${mt(m.valorAtual, forcar: true)}) volta ao teu saldo.'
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
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      flex: 2,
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
        );
      },
    ),
  );
}
