// Relatórios: resumo do mês, onde e quando gastaste, emergências e exportação
// em PDF/CSV (tudo gerado no telemóvel, offline).
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../services/backup.dart';
import '../services/relatorio.dart';
import '../theme/app_theme.dart';
import '../theme/phosphor.dart';
import '../utils/formato.dart';
import '../utils/icones.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';
import 'carteira_screen.dart';
import 'fechar_mes_screen.dart';

class RelatoriosScreen extends StatefulWidget {
  const RelatoriosScreen({super.key});

  @override
  State<RelatoriosScreen> createState() => _RelatoriosScreenState();
}

class _RelatoriosScreenState extends State<RelatoriosScreen> {
  /// Mês de referência (o salário de 30/out abre o mês de novembro).
  String _rotulo(Mes m) {
    final r = m.inicio.add(const Duration(days: 15));
    return '${nomeMesCurto(r.month)} ${r.year}';
  }

  int? mesId;
  bool aExportar = false;

  Future<(List<Mes>, Relatorio)> _carregar(AppState s) async {
    final meses = await s.repo.meses(limite: 12);
    final m = meses.where((x) => x.id == (mesId ?? s.mes.id)).firstOrNull ?? s.mes;
    return (meses, await carregarRelatorio(s, m));
  }

  Future<void> _pdf(AppState s, Relatorio r) async {
    setState(() => aExportar = true);
    try {
      final bytes = await gerarPdf(r, nome: s.nome);
      if (!mounted) return;
      await Backup.entregarFicheiro(
        context,
        'saldo_mais_relatorio_${r.mes.ano}_${r.mes.mes.toString().padLeft(2, '0')}.pdf',
        bytes,
        'application/pdf',
      );
    } finally {
      if (mounted) setState(() => aExportar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context).textTheme;
    return SafeArea(
      bottom: false,
      child: FutureBuilder<(List<Mes>, Relatorio)>(
        future: _carregar(s),
        builder: (context, snap) {
          final meses = snap.data?.$1 ?? const <Mes>[];
          final r = snap.data?.$2;
          var i = 0;
          return ListView(
            padding: const EdgeInsets.fromLTRB(kGutter, 14, kGutter, 130),
            children: [
              Row(
                children: [
                  Expanded(child: Text('Relatórios', style: t.headlineMedium)),
                  BotaoCirculo(
                    icon: aExportar ? PhosphorIconsRegular.hourglass : PhosphorIconsRegular.filePdf,
                    dica: 'Exportar PDF',
                    onTap: r == null || aExportar ? () {} : () => _pdf(s, r),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: meses.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, j) {
                    final m = meses[j];
                    final sel = m.id == (mesId ?? s.mes.id);
                    return ChoiceChip(
                      selected: sel,
                      onSelected: (_) => setState(() => mesId = m.id),
                      label: Text('${_rotulo(m)}${m.fechado ? '' : ' · atual'}'),
                    );
                  },
                ),
              ),
              if (r == null)
                const Padding(padding: EdgeInsets.only(top: 24), child: Esqueleto(linhas: 6))
              else ...[
                const SizedBox(height: 16),
                Surgir(
                  indice: i++,
                  child: _Resumo(r: r),
                ),
                Surgir(indice: i++, child: const SecaoTitulo('Onde gastaste')),
                Surgir(
                  indice: i++,
                  child: _PorCategoria(r: r),
                ),
                Surgir(indice: i++, child: const SecaoTitulo('Quando gastaste')),
                Surgir(
                  indice: i++,
                  child: _PorDia(r: r, hoje: s.hoje),
                ),
                if (r.emergencias.isNotEmpty) ...[
                  const SecaoTitulo('Emergências'),
                  for (final e in r.emergencias)
                    LinhaMovimento(
                      icon: PhosphorIconsRegular.firstAidKit,
                      titulo: tiposEmergencia[e.tipo] ?? 'Emergência',
                      subtitulo: [
                        dataCurta(e.data),
                        if (e.descricao.isNotEmpty) e.descricao,
                      ].join(' · '),
                      valor: e.valor,
                    ),
                ],
                const SecaoTitulo('Exportar'),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: aExportar ? null : () => _pdf(s, r),
                        icon: const Icon(PhosphorIconsRegular.filePdf),
                        label: const Text('PDF'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Backup.exportarCsvMes(context, s),
                        icon: const Icon(PhosphorIconsRegular.fileCsv),
                        label: const Text('Excel (CSV)'),
                      ),
                    ),
                  ],
                ),
                if (!r.mes.fechado) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const FecharMesScreen()),
                    ),
                    icon: const Icon(PhosphorIconsRegular.calendarCheck),
                    label: const Text('Fechar este mês'),
                  ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Resumo extends StatelessWidget {
  final Relatorio r;
  const _Resumo({required this.r});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget item(String rotulo, int v, {Color? cor}) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(rotulo, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5)),
          const SizedBox(height: 2),
          NumeroAnimado(
            v,
            estilo: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: cor),
          ),
        ],
      ),
    );
    return Cartao(
      gradiente: eEscuro(context) ? null : Cores.gradienteLilas,
      raio: 26,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Gasto em ${r.titulo}', style: TextStyle(color: cs.onSurfaceVariant)),
          const SizedBox(height: 4),
          NumeroAnimado(
            r.totalGasto,
            estilo: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
          ),
          Text(
            '${dataCurta(r.inicio)} – ${dataCurta(r.fim)} · média ${mt((r.totalGasto / r.dias).round())} por dia',
            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              item('Recebido', r.totalRecebido),
              item('Guardado', r.totalGuardado),
              item('Sobra', r.sobra, cor: r.sobra < 0 ? Cores.vermelho : null),
            ],
          ),
        ],
      ),
    );
  }
}

class _PorCategoria extends StatelessWidget {
  final Relatorio r;
  const _PorCategoria({required this.r});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (r.gastos.isEmpty) {
      return const Cartao(
        child: EstadoVazio(PhosphorIconsRegular.chartPie, 'Sem gastos neste mês.'),
      );
    }
    final l = r.porCategoria;
    return Column(
      children: [
        for (var i = 0; i < l.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Cartao(
              raio: 18,
              padding: const EdgeInsets.fromLTRB(12, 12, 16, 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      CirculoIcone(icone(l[i].$1?.icone), tamanho: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l[i].$1?.nome ?? '?',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        '${(l[i].$2 * 100 / r.totalGasto).round()}%',
                        style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
                      ),
                      const SizedBox(width: 12),
                      Text(mt(l[i].$2), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  BarraProgresso(
                    l[i].$2 / l.first.$2,
                    tonsGrafico[i % tonsGrafico.length],
                    altura: 6,
                    fundo: cs.surface,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PorDia extends StatelessWidget {
  final Relatorio r;
  final DateTime hoje;
  const _PorDia({required this.r, required this.hoje});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dias = r.porDia;
    final maxY = dias.fold(10, (a, b) => a > b ? a : b) * 1.2;
    final dSemana = r.diaSemanaMaisGasto;
    final iHoje = hoje.difference(r.inicio).inDays;
    return Cartao(
      padding: const EdgeInsets.fromLTRB(12, 18, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 170,
            child: BarChart(
              BarChartData(
                maxY: maxY.toDouble(),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
                  getDrawingHorizontalLine: (_) => FlLine(color: cs.outlineVariant, strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 38,
                      interval: maxY / 4,
                      getTitlesWidget: (v, m) => Text(
                        esconderValores ? '' : milhares(v.round()),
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
                        return Text(
                          '${r.inicio.add(Duration(days: i)).day}',
                          style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant),
                        );
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => const Color(0xFF1C1B22),
                    getTooltipItem: (g, a, rod, b) => BarTooltipItem(
                      '${dataCurta(r.inicio.add(Duration(days: g.x)))}\n${mt(rod.toY.round(), forcar: true)}',
                      const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < dias.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: dias[i].toDouble(),
                          width: 6,
                          borderRadius: BorderRadius.circular(3),
                          color: i == iHoje ? Cores.roxo : Cores.lilasForte,
                        ),
                      ],
                    ),
                ],
              ),
              duration: const Duration(milliseconds: 500),
            ),
          ),
          if (dSemana != null) ...[
            const SizedBox(height: 10),
            Text(
              'Gastas mais à ${diasSemana[dSemana]}.',
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}
