// Pontuação semanal e conquistas (4.19).
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../services/calculo.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';

/// Emoji de cada conquista.
const _emojiConquista = {
  'net7': '📶',
  'meta1': '🎯',
  'mes_sobra': '💰',
  'pausa1000': '🧘',
  'semanas4': '👑',
};

class ConquistasScreen extends StatelessWidget {
  const ConquistasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final nivel = nivelSemana(s.pontosSemana);
    final dif = s.pontosSemana - s.pontosSemanaPassada;
    final ini = inicioSemana(s.hoje);
    final porDia = {for (final p in s.semana) chaveData(p.data): p};
    return Scaffold(
      appBar: AppBar(title: const Text('Pontuação e conquistas')),
      body: FutureBuilder<(List<Conquista>, List<(DateTime, int)>)>(
        future: (() async => (await s.repo.conquistas(), await s.pontosUltimasSemanas(12)))(),
        builder: (context, snap) {
          final conquistas = snap.data?.$1 ?? const <Conquista>[];
          final semanas = snap.data?.$2 ?? const <(DateTime, int)>[];
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
            children: [
              Cartao(
                gradiente: const LinearGradient(
                  colors: [Cores.roxoProfundo, Cores.roxo],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 92,
                      height: 92,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: s.pontosSemana / 70,
                              strokeWidth: 9,
                              color: Color(nivel.cor),
                              backgroundColor: Colors.white24,
                              strokeCap: StrokeCap.round,
                            ),
                          ),
                          Text(
                            '${s.pontosSemana}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Esta semana', style: TextStyle(color: Colors.white70)),
                          Text(
                            nivel.nome,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${dif >= 0 ? '+' : ''}$dif que a semana passada',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SecaoTitulo('Dia a dia'),
              Cartao(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Column(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Builder(
                        builder: (_) {
                          final d = ini.add(Duration(days: i));
                          final p = porDia[chaveData(d)];
                          final futuro = d.isAfter(s.hoje);
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 42,
                                  child: Text(
                                    diasSemanaCurtos[i],
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                Expanded(
                                  child: BarraProgresso(
                                    (p?.total ?? 0) / 10,
                                    cs.primary,
                                    altura: 10,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SizedBox(
                                  width: 92,
                                  child: Text(
                                    futuro || p == null ? '—' : '${p.total} pts ${_icones(p)}',
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    const Divider(height: 18),
                    Text(
                      'Por dia: +4 internet dentro do limite · +3 dentro do "Podes gastar hoje" · '
                      '+2 registaste os gastos · +1 desististe de um pacote',
                      style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const SecaoTitulo('Últimas 12 semanas'),
              Cartao(
                padding: const EdgeInsets.fromLTRB(8, 18, 14, 8),
                child: SizedBox(
                  height: 170,
                  child: semanas.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : BarChart(
                          BarChartData(
                            maxY: 70,
                            borderData: FlBorderData(show: false),
                            gridData: FlGridData(
                              drawVerticalLine: false,
                              horizontalInterval: 10,
                              getDrawingHorizontalLine: (v) => FlLine(
                                color: [30.0, 50.0, 65.0].contains(v)
                                    ? cs.onSurfaceVariant.withValues(alpha: 0.35)
                                    : cs.onSurfaceVariant.withValues(alpha: 0.08),
                                strokeWidth: 1,
                              ),
                            ),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(),
                              rightTitles: const AxisTitles(),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 28,
                                  interval: 10,
                                  getTitlesWidget: (v, m) => Text(
                                    '${v.toInt()}',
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
                                    if (i % 3 != 2 || i >= semanas.length) {
                                      return const SizedBox.shrink();
                                    }
                                    return Text(
                                      dataCurta(semanas[i].$1),
                                      style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant),
                                    );
                                  },
                                ),
                              ),
                            ),
                            barGroups: [
                              for (var i = 0; i < semanas.length; i++)
                                BarChartGroupData(
                                  x: i,
                                  barRods: [
                                    BarChartRodData(
                                      toY: semanas[i].$2.toDouble(),
                                      width: 14,
                                      borderRadius: BorderRadius.circular(6),
                                      color: Color(nivelSemana(semanas[i].$2).cor),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                ),
              ),
              const SecaoTitulo('Conquistas'),
              GridView.count(
                padding: EdgeInsets.zero,
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.95,
                children: [
                  for (final (i, c) in conquistas.indexed)
                    Surgir(
                      indice: i,
                      child: Cartao(
                        cor: c.desbloqueada ? null : cs.surface.withValues(alpha: 0.6),
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: c.desbloqueada
                                    ? const LinearGradient(
                                        colors: [Color(0xFFF7D774), Cores.dourado],
                                      )
                                    : null,
                                color: c.desbloqueada
                                    ? null
                                    : cs.onSurfaceVariant.withValues(alpha: 0.15),
                              ),
                              alignment: Alignment.center,
                              child: c.desbloqueada
                                  ? Pulsar(
                                      escala: 1.1,
                                      child: Text(
                                        _emojiConquista[c.id] ?? '🏆',
                                        style: const TextStyle(fontSize: 32),
                                      ),
                                    )
                                  : Opacity(
                                      opacity: 0.45,
                                      child: Text(
                                        _emojiConquista[c.id] ?? '🔒',
                                        style: const TextStyle(fontSize: 30, color: Colors.black),
                                      ),
                                    ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              c.nome,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              c.descricao,
                              textAlign: TextAlign.center,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                            ),
                            if (c.desbloqueada)
                              Text(
                                dataNumerica(c.desbloqueadaEm!),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Cores.dourado,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  String _icones(PontuacaoDia p) =>
      '${p.internet > 0 ? '📶' : ''}${p.orcamento > 0 ? '💰' : ''}${p.registo > 0 ? '📝' : ''}${p.pausa > 0 ? '⏸' : ''}';
}
