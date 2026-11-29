// Separador "Orçamento": categorias (4.7), metas (4.8) e reserva (4.9),
// alternados por pílulas como no modelo de estatísticas.
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';
import 'gasto_form_screen.dart';
import 'metas_screen.dart';
import 'reserva_screen.dart';

class OrcamentoScreen extends StatefulWidget {
  /// 0 categorias · 1 metas · 2 reserva
  final int separadorInicial;
  const OrcamentoScreen({super.key, this.separadorInicial = 0});

  @override
  State<OrcamentoScreen> createState() => OrcamentoScreenState();
}

class OrcamentoScreenState extends State<OrcamentoScreen> {
  late int sep = widget.separadorInicial;

  void mostrar(int i) => setState(() => sep = i);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
            child: Column(
              children: [
                const Row(
                  children: [
                    Text('Orçamento', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                  ],
                ),
                const SizedBox(height: 12),
                PilulaSegmentos<int>(
                  opcoes: const [(0, 'Categorias'), (1, 'Metas'), (2, 'Reserva')],
                  selecionado: sep,
                  onChanged: mostrar,
                ),
              ],
            ),
          ),
          Expanded(
            child: switch (sep) {
              0 => const _Categorias(),
              1 => const MetasView(),
              _ => const ReservaView(),
            },
          ),
        ],
      ),
    );
  }
}

class _Categorias extends StatelessWidget {
  const _Categorias();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final totais = <int, int>{};
    for (final g in s.gastosMes) {
      totais[g.categoriaId] = (totais[g.categoriaId] ?? 0) + g.valor;
    }
    final ativas = s.categorias.where((c) => c.ativa).toList();
    final inativas = s.categorias.where((c) => !c.ativa).toList();
    final totalLimites = ativas.fold(0, (a, c) => a + s.limiteMensalEfetivo(c));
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
                      'Gasto este mês',
                      style: TextStyle(color: Cores.roxoEscuro, fontWeight: FontWeight.w600),
                    ),
                    NumeroAnimado(
                      s.totalGastosMes,
                      estilo: const TextStyle(
                        color: Cores.roxoProfundo,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Limites somados: ${mt(totalLimites)}',
                      style: const TextStyle(color: Cores.roxoEscuro, fontSize: 13),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => editarCategoria(context, s, null),
                icon: const Icon(PhosphorIconsBold.plus),
                label: const Text('Nova'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < ativas.length; i++) ...[
          Surgir(
            indice: i,
            child: _LinhaCategoria(
              c: ativas[i],
              gasto: totais[ativas[i].id] ?? 0,
              limite: s.limiteMensalEfetivo(ativas[i]),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (inativas.isNotEmpty) ...[
          const SecaoTitulo('Desativadas'),
          for (final c in inativas)
            ListTile(
              leading: EmojiAvatar(c.emoji, cs.onSurfaceVariant, tamanho: 40),
              title: Text(c.nome),
              trailing: TextButton(
                onPressed: () => s.guardarCategoria(c.copyWith(ativa: true)),
                child: const Text('Ativar'),
              ),
            ),
        ],
      ],
    );
  }
}

class _LinhaCategoria extends StatelessWidget {
  final Categoria c;
  final int gasto;
  final int limite;
  const _LinhaCategoria({required this.c, required this.gasto, required this.limite});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final frac = limite > 0 ? gasto / limite : 0.0;
    final cor = limite > 0 ? corEstado(frac) : Color(c.cor);
    return Cartao(
      padding: const EdgeInsets.all(16),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CategoriaDetalheScreen(categoriaId: c.id!)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              EmojiAvatar(c.emoji, Color(c.cor), tamanho: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.nome,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                    ),
                    Text(
                      limite > 0
                          ? '${mt(gasto)} de ${mt(limite)}${c.tipo == TipoCategoria.diaria ? ' (${mt(c.limiteDiario, forcar: true)}/dia)' : ''}'
                          : '${mt(gasto)} · sem limite',
                      style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              if (limite > 0)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      gasto > limite ? 'Passou' : 'Restam',
                      style: TextStyle(color: cs.onSurfaceVariant, fontSize: 11.5),
                    ),
                    Text(
                      mt((limite - gasto).abs()),
                      style: TextStyle(fontWeight: FontWeight.w800, color: cor),
                    ),
                  ],
                ),
            ],
          ),
          if (limite > 0) ...[const SizedBox(height: 12), BarraProgresso(frac, cor, altura: 8)],
        ],
      ),
    );
  }
}

/// Detalhe de uma categoria: gastos do mês, total, média diária e gráfico.
class CategoriaDetalheScreen extends StatelessWidget {
  final int categoriaId;
  const CategoriaDetalheScreen({super.key, required this.categoriaId});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final c = s.catPorId[categoriaId];
    if (c == null) return const Scaffold();
    final gastos = s.gastosMes.where((g) => g.categoriaId == categoriaId).toList();
    final total = gastos.fold(0, (a, g) => a + g.valor);
    final diasPassados = s.hoje.difference(soData(s.mes.inicio)).inDays + 1;
    final media = (total / diasPassados).round();
    final limite = s.limiteMensalEfetivo(c);

    // Valores por dia do mês financeiro (até hoje).
    final porDia = List<int>.filled(diasPassados.clamp(1, 40), 0);
    for (final g in gastos) {
      final i = soData(g.dataHora).difference(soData(s.mes.inicio)).inDays;
      if (i >= 0 && i < porDia.length) porDia[i] += g.valor;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(c.nome),
        actions: [
          IconButton(
            icon: const Icon(PhosphorIconsBold.pencilSimple),
            onPressed: () => editarCategoria(context, s, c),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => GastoFormScreen(categoriaInicial: categoriaId)),
        ),
        child: const Icon(PhosphorIconsBold.plus),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 100),
        children: [
          Row(
            children: [
              Expanded(child: _num(context, 'Total do mês', mt(total))),
              const SizedBox(width: 10),
              Expanded(child: _num(context, 'Média diária', mt(media))),
              const SizedBox(width: 10),
              Expanded(child: _num(context, 'Limite', limite > 0 ? mt(limite) : '—')),
            ],
          ),
          const SecaoTitulo('Por dia'),
          Cartao(
            padding: const EdgeInsets.fromLTRB(8, 16, 14, 8),
            child: SizedBox(
              height: 170,
              child: BarChart(
                BarChartData(
                  borderData: FlBorderData(show: false),
                  gridData: const FlGridData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 36,
                        getTitlesWidget: (v, m) => Text(
                          '${v.round()}',
                          style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 20,
                        getTitlesWidget: (v, m) {
                          final i = v.toInt();
                          if (i % 5 != 0) return const SizedBox.shrink();
                          final d = s.mes.inicio.add(Duration(days: i));
                          return Text(
                            '${d.day}',
                            style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < porDia.length; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: porDia[i].toDouble(),
                            width: 7,
                            color: Color(c.cor),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SecaoTitulo('Gastos do mês'),
          Cartao(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: gastos.isEmpty
                ? const EstadoVazio('🧾', 'Sem gastos nesta categoria este mês.')
                : Column(
                    children: [
                      for (final g in gastos)
                        LinhaMovimento.gasto(
                          g,
                          c,
                          comData: true,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => GastoFormScreen(gasto: g)),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _num(BuildContext context, String r, String v) => Cartao(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          r,
          style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        FittedBox(
          child: Text(v, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        ),
      ],
    ),
  );
}

/// Criar/editar categoria.
Future<void> editarCategoria(BuildContext context, AppState s, Categoria? c) async {
  final nomeCtl = TextEditingController(text: c?.nome ?? '');
  final mensalCtl = TextEditingController(
    text: c == null || c.limiteMensal == 0 ? '' : '${c.limiteMensal}',
  );
  final diarioCtl = TextEditingController(
    text: c == null || c.limiteDiario == 0 ? '' : '${c.limiteDiario}',
  );
  final ic = c?.icone ?? 'outros';
  var emoji = c?.emoji ?? '📦';
  var cor = c?.cor ?? 0xFF6C3DF4;
  var tipo = c?.tipo ?? TipoCategoria.variavel;
  final tipos = [
    (TipoCategoria.variavel, 'Variável'),
    (TipoCategoria.diaria, 'Diária'),
    (TipoCategoria.fixa, 'Fixa'),
  ];
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                c == null ? 'Nova categoria' : 'Editar categoria',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nomeCtl,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nome'),
              ),
              const SizedBox(height: 12),
              PilulaSegmentos<String>(
                opcoes: tipos,
                selecionado: tipo,
                onChanged: (v) => set(() => tipo = v),
              ),
              const SizedBox(height: 12),
              if (tipo == TipoCategoria.diaria)
                CampoValor(controller: diarioCtl, rotulo: 'Limite por dia de aulas')
              else ...[
                CampoValor(controller: mensalCtl, rotulo: 'Limite mensal (vazio = sem limite)'),
                if (c?.isInternet ?? false) ...[
                  const SizedBox(height: 10),
                  CampoValor(controller: diarioCtl, rotulo: 'Limite diário'),
                ],
              ],
              if (tipo == TipoCategoria.diaria)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'O limite mensal é calculado: limite diário × dias de aulas do mês.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              const Text('Emoji', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SeletorEmoji(emoji: emoji, cor: cor, onChanged: (v) => set(() => emoji = v)),
              const SizedBox(height: 14),
              const Text('Cor', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SeletorCor(cor: cor, onChanged: (v) => set(() => cor = v)),
              const SizedBox(height: 20),
              Row(
                children: [
                  if (c != null && c.sistema == null)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          await s.guardarCategoria(c.copyWith(ativa: false));
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: const Text('Desativar'),
                      ),
                    ),
                  if (c != null && c.sistema == null) const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        if (nomeCtl.text.trim().isEmpty) return;
                        final nova = Categoria(
                          id: c?.id,
                          nome: nomeCtl.text.trim(),
                          icone: ic,
                          emoji: emoji,
                          cor: cor,
                          tipo: tipo,
                          limiteMensal: tipo == TipoCategoria.diaria
                              ? 0
                              : (lerValor(mensalCtl.text) ?? 0),
                          limiteDiario: lerValor(diarioCtl.text) ?? 0,
                          ativa: c?.ativa ?? true,
                          sistema: c?.sistema,
                        );
                        await s.guardarCategoria(nova);
                        if (ctx.mounted) Navigator.pop(ctx);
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
