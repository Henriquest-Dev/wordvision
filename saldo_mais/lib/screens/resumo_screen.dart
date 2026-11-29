// Resumo e relatórios (4.11).
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../services/backup.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';
import 'fechar_mes_screen.dart';

class ResumoScreen extends StatefulWidget {
  const ResumoScreen({super.key});

  @override
  State<ResumoScreen> createState() => _ResumoScreenState();
}

class _ResumoScreenState extends State<ResumoScreen> {
  int vista = 0; // 0 mês atual · 1 seis meses

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 120),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Resumo', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
              ),
              IconButton.filledTonal(
                tooltip: 'Exportar mês (.csv)',
                onPressed: () => Backup.exportarCsvMes(context, s),
                icon: const Icon(PhosphorIconsBold.fileCsv),
              ),
            ],
          ),
          const SizedBox(height: 12),
          PilulaSegmentos<int>(
            opcoes: const [(0, 'Este mês'), (1, '6 meses')],
            selecionado: vista,
            onChanged: (v) => setState(() => vista = v),
          ),
          const SizedBox(height: 14),
          if (vista == 0) _MesAtual(s: s) else _SeisMeses(s: s),
        ],
      ),
    );
  }
}

class _MesAtual extends StatelessWidget {
  final AppState s;
  const _MesAtual({required this.s});

  Future<(List<(DateTime, int)>, int)> _dados() async {
    final mov = await s.repo.db.rawQuery(
      'SELECT data, valor FROM movimento_reserva WHERE mes_id = ? AND valor > 0 '
      'UNION ALL SELECT data, valor FROM movimento_meta WHERE mes_id = ?',
      [s.mes.id, s.mes.id],
    );
    // Saldo livre no fim de cada dia do mês até hoje.
    final ini = soData(s.mes.inicio);
    final dias = s.hoje.difference(ini).inDays + 1;
    final delta = List<int>.filled(dias.clamp(1, 45), 0);
    void soma(DateTime d, int v) {
      final i = soData(d).difference(ini).inDays;
      if (i >= 0 && i < delta.length) delta[i] += v;
    }

    for (final e in s.entradasMes) {
      soma(e.data, e.valor);
    }
    for (final g in s.gastosMes) {
      soma(g.dataHora, -g.valor);
    }
    for (final m in mov) {
      soma(DateTime.parse(m['data'] as String), -(m['valor'] as int));
    }
    var saldo = s.mes.saldoInicial;
    final serie = <(DateTime, int)>[];
    for (var i = 0; i < delta.length; i++) {
      saldo += delta[i];
      serie.add((ini.add(Duration(days: i)), saldo));
    }
    return (serie, await s.repo.mesesSemSeparar());
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final porCat = <int, int>{};
    final porDiaSemana = List<int>.filled(7, 0);
    for (final g in s.gastosMes) {
      porCat[g.categoriaId] = (porCat[g.categoriaId] ?? 0) + g.valor;
      porDiaSemana[g.dataHora.weekday - 1] += g.valor;
    }
    final ordenadas = porCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final total = s.totalGastosMes;
    var diaMax = 0;
    for (var i = 1; i < 7; i++) {
      if (porDiaSemana[i] > porDiaSemana[diaMax]) diaMax = i;
    }
    final recebido = s.totalEntradas + s.mes.saldoInicial;

    return FutureBuilder<(List<(DateTime, int)>, int)>(
      future: _dados(),
      builder: (context, snap) {
        final serie = snap.data?.$1 ?? const <(DateTime, int)>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GridView.count(
              padding: EdgeInsets.zero,
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.7,
              children: [
                _num(context, 'Recebido', recebido, PhosphorIconsBold.arrowDownLeft, Cores.verde),
                _num(context, 'Gasto', total, PhosphorIconsBold.arrowUpRight, Cores.vermelho),
                _num(
                  context,
                  'Poupado',
                  s.enviadoReservaMetas,
                  PhosphorIconsBold.piggyBank,
                  Cores.roxo,
                ),
                _num(context, 'Sobra', s.livre, PhosphorIconsFill.wallet, Cores.roxoEscuro),
              ],
            ),
            const SecaoTitulo('Para onde foi o dinheiro'),
            Cartao(
              gradiente: eEscuro(context)
                  ? null
                  : const LinearGradient(
                      colors: [Color(0xFFF4F0FF), Cores.lilasMedio],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
              child: total == 0
                  ? const EstadoVazio('🍩', 'Ainda sem gastos neste mês.')
                  : Column(
                      children: [
                        SizedBox(
                          height: 200,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              PieChart(
                                PieChartData(
                                  sectionsSpace: 3,
                                  centerSpaceRadius: 62,
                                  startDegreeOffset: -90,
                                  sections: [
                                    for (final e in ordenadas)
                                      PieChartSectionData(
                                        value: e.value.toDouble(),
                                        color: Color(
                                          s.catPorId[e.key]?.cor ?? Cores.roxo.toARGB32(),
                                        ),
                                        radius: 30,
                                        showTitle: false,
                                      ),
                                  ],
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    mt(total),
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    'Total gasto',
                                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          runSpacing: 8,
                          children: [
                            for (final e in ordenadas)
                              SizedBox(
                                width: (MediaQuery.of(context).size.width - 36 - 36) / 2,
                                child: Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: Color(
                                          s.catPorId[e.key]?.cor ?? Cores.roxo.toARGB32(),
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        s.catPorId[e.key]?.nome ?? '?',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    ),
                                    Text(
                                      '${(e.value * 100 / total).round()}%',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
            ),
            const SecaoTitulo('Saldo ao longo do mês'),
            Cartao(
              padding: const EdgeInsets.fromLTRB(8, 18, 16, 8),
              child: SizedBox(
                height: 180,
                child: serie.length < 2
                    ? const EstadoVazio('📈', 'O gráfico aparece a partir do 2.º dia.')
                    : LineChart(
                        LineChartData(
                          borderData: FlBorderData(show: false),
                          gridData: FlGridData(
                            drawVerticalLine: false,
                            getDrawingHorizontalLine: (_) => FlLine(
                              color: cs.onSurfaceVariant.withValues(alpha: 0.1),
                              strokeWidth: 1,
                            ),
                          ),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(),
                            rightTitles: const AxisTitles(),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 40,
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
                                interval: 5,
                                getTitlesWidget: (v, m) {
                                  final i = v.toInt();
                                  if (i < 0 || i >= serie.length) return const SizedBox.shrink();
                                  return Text(
                                    '${serie[i].$1.day}',
                                    style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant),
                                  );
                                },
                              ),
                            ),
                          ),
                          lineTouchData: LineTouchData(
                            touchTooltipData: LineTouchTooltipData(
                              getTooltipColor: (_) => Cores.roxoProfundo,
                              getTooltipItems: (spots) => [
                                for (final sp in spots)
                                  LineTooltipItem(
                                    mt(sp.y.round()),
                                    const TextStyle(color: Colors.white),
                                  ),
                              ],
                            ),
                          ),
                          lineBarsData: [
                            LineChartBarData(
                              spots: [
                                for (var i = 0; i < serie.length; i++)
                                  FlSpot(i.toDouble(), serie[i].$2.toDouble()),
                              ],
                              isCurved: true,
                              preventCurveOverShooting: true,
                              color: Cores.roxo,
                              barWidth: 3,
                              dotData: const FlDotData(show: false),
                              belowBarData: BarAreaData(
                                show: true,
                                gradient: LinearGradient(
                                  colors: [
                                    Cores.roxo.withValues(alpha: 0.3),
                                    Cores.roxo.withValues(alpha: 0),
                                  ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
            const SecaoTitulo('Destaques'),
            Cartao(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Top 3 categorias', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  if (ordenadas.isEmpty) Text('—', style: TextStyle(color: cs.onSurfaceVariant)),
                  for (var i = 0; i < ordenadas.length && i < 3; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Text('${i + 1}.', style: const TextStyle(fontWeight: FontWeight.w800)),
                          const SizedBox(width: 8),
                          Expanded(child: Text(s.catPorId[ordenadas[i].key]?.nome ?? '?')),
                          Text(
                            mt(ordenadas[i].value),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  const Divider(height: 24),
                  _linha(
                    PhosphorIconsBold.calendarDots,
                    'Dia em que mais gastas',
                    total == 0 ? '—' : '${diasSemana[diaMax]} (${mt(porDiaSemana[diaMax])})',
                  ),
                  _linha(
                    PhosphorIconsBold.pauseCircle,
                    'Poupado com o Modo Pausa',
                    mt(s.poupadoPausa),
                  ),
                  _linha(
                    PhosphorIconsBold.calendarX,
                    'Meses com "Hoje não consigo"',
                    snap.data == null ? '…' : '${snap.data!.$2}',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FecharMesScreen()),
              ),
              icon: const Icon(PhosphorIconsBold.calendarCheck),
              label: const Text('Fechar mês'),
            ),
          ],
        );
      },
    );
  }

  Widget _num(BuildContext context, String r, int v, IconData i, Color c) => Cartao(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconeCirculo(i, c, tamanho: 30),
            const SizedBox(width: 8),
            Text(r, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
        const Spacer(),
        FittedBox(
          child: NumeroAnimado(
            v,
            duracao: const Duration(milliseconds: 1100),
            estilo: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    ),
  );

  Widget _linha(IconData i, String r, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Icon(i, size: 20, color: Cores.roxo),
        const SizedBox(width: 10),
        Expanded(child: Text(r)),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    ),
  );
}

/// Comparação dos últimos 6 meses por categoria (barras empilhadas).
class _SeisMeses extends StatelessWidget {
  final AppState s;
  const _SeisMeses({required this.s});

  Future<List<(Mes, Map<int, int>)>> _dados() async {
    final meses = (await s.repo.meses(limite: 6)).reversed.toList();
    return [for (final m in meses) (m, await s.repo.totaisPorCategoria(m.id))];
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return FutureBuilder<List<(Mes, Map<int, int>)>>(
      future: _dados(),
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final dados = snap.data!;
        final cats = {for (final d in dados) ...d.$2.keys}.toList();
        final maxY = dados
            .map((d) => d.$2.values.fold(0, (a, b) => a + b))
            .fold(0, (a, b) => a > b ? a : b);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Cartao(
              padding: const EdgeInsets.fromLTRB(8, 20, 16, 8),
              child: SizedBox(
                height: 240,
                child: maxY == 0
                    ? const EstadoVazio('📊', 'Ainda não há meses com gastos.')
                    : BarChart(
                        BarChartData(
                          maxY: maxY * 1.15,
                          borderData: FlBorderData(show: false),
                          gridData: FlGridData(
                            drawVerticalLine: false,
                            getDrawingHorizontalLine: (_) => FlLine(
                              color: cs.onSurfaceVariant.withValues(alpha: 0.1),
                              strokeWidth: 1,
                            ),
                          ),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(),
                            rightTitles: const AxisTitles(),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 42,
                                getTitlesWidget: (v, m) => Text(
                                  esconderValores ? '' : milhares(v.round()),
                                  style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant),
                                ),
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 22,
                                getTitlesWidget: (v, m) {
                                  final i = v.toInt();
                                  if (i < 0 || i >= dados.length) return const SizedBox.shrink();
                                  return Text(
                                    nomeMesCurto(dados[i].$1.mes),
                                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                                  );
                                },
                              ),
                            ),
                          ),
                          barGroups: [
                            for (var i = 0; i < dados.length; i++)
                              BarChartGroupData(
                                x: i,
                                barRods: [
                                  () {
                                    var acc = 0.0;
                                    final items = <BarChartRodStackItem>[];
                                    for (final c in cats) {
                                      final v = (dados[i].$2[c] ?? 0).toDouble();
                                      if (v == 0) continue;
                                      items.add(
                                        BarChartRodStackItem(
                                          acc,
                                          acc + v,
                                          Color(s.catPorId[c]?.cor ?? Cores.roxo.toARGB32()),
                                        ),
                                      );
                                      acc += v;
                                    }
                                    return BarChartRodData(
                                      toY: acc,
                                      width: 26,
                                      rodStackItems: items,
                                      borderRadius: BorderRadius.circular(8),
                                    );
                                  }(),
                                ],
                              ),
                          ],
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 8,
              children: [
                for (final c in cats)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: Color(s.catPorId[c]?.cor ?? Cores.roxo.toARGB32()),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(s.catPorId[c]?.nome ?? '?', style: const TextStyle(fontSize: 13)),
                    ],
                  ),
              ],
            ),
            const SecaoTitulo('Mês a mês'),
            Cartao(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  for (final d in dados.reversed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${nomeMes(d.$1.mes)} ${d.$1.ano}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Text(
                            mt(d.$2.values.fold(0, (a, b) => a + b)),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
