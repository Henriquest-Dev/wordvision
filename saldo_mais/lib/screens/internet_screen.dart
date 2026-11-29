// Controlo de internet (4.6): contadores, motivo, gráfico de 30 dias, limites,
// conversão motivacional, poupança do Modo Pausa, comparação e sequência.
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
import 'pausa_screen.dart';

class _Dados {
  final List<int> ultimos30; // MT por dia, do mais antigo para hoje
  final int? mesAnterior;
  final int sequencia;
  final int recorde;
  final int? custoGb;
  _Dados(this.ultimos30, this.mesAnterior, this.sequencia, this.recorde, this.custoGb);
}

class InternetScreen extends StatelessWidget {
  const InternetScreen({super.key});

  Future<_Dados> _carregar(AppState s) async {
    final net = s.catInternet;
    final de = s.hoje.subtract(const Duration(days: 29));
    final gastos = net == null
        ? <Gasto>[]
        : await s.repo.gastosEntre(de, s.hoje.add(const Duration(days: 1)), categoriaId: net.id);
    final dias = List<int>.filled(30, 0);
    for (final g in gastos) {
      final i = soData(g.dataHora).difference(de).inDays;
      if (i >= 0 && i < 30) dias[i] += g.valor;
    }
    int? anterior;
    final meses = await s.repo.meses(limite: 2);
    if (meses.length > 1 && net != null) {
      final g = await s.repo.gastosDoMes(meses[1].id);
      anterior = g.where((x) => x.categoriaId == net.id).fold<int>(0, (a, x) => a + x.valor);
    }
    final seq = await s.sequenciaInternet();
    final comMb = s.gastosMes.where((g) => g.categoriaId == net?.id && (g.mb ?? 0) > 0);
    final mb = comMb.fold<int>(0, (a, g) => a + g.mb!);
    final valorMb = comMb.fold<int>(0, (a, g) => a + g.valor);
    final custoGb = mb > 0 ? (valorMb * 1024 / mb).round() : null;
    return _Dados(dias, anterior, seq, s.config.inteiro('recorde_streak'), custoGb);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final lim = s.limiteNetMes;
    final frac = lim > 0 ? s.netMesValor / lim : 0.0;
    final trabalho = s.gastosMes
        .where((g) => g.categoriaId == s.catInternet?.id && g.motivo == 'trabalho')
        .fold(0, (a, g) => a + g.valor);
    final lazer = s.netMesValor - trabalho;
    final transp = s.catTransporte?.limiteDiario ?? s.config.transporteDia;
    final meta = s.metas.where((m) => !m.concluida && m.valorAlvo > 0).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Internet'),
        actions: [
          IconButton(
            tooltip: 'Limites',
            icon: const Icon(PhosphorIconsBold.slidersHorizontal),
            onPressed: () => _editarLimites(context, s),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _novoPacote(context, s),
        icon: const Icon(PhosphorIconsBold.plus),
        label: const Text('Pacote'),
      ),
      body: FutureBuilder<_Dados>(
        future: _carregar(s),
        builder: (context, snap) {
          final d = snap.data;
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 100),
            children: [
              // Cartão do mês com barra de progresso do limite.
              Cartao(
                gradiente: LinearGradient(
                  colors: frac > 1
                      ? [Cores.vermelho, const Color(0xFFE57373)]
                      : [Cores.roxoProfundo, Cores.roxo],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Internet este mês', style: TextStyle(color: Colors.white70)),
                    const SizedBox(height: 4),
                    NumeroAnimado(
                      s.netMesValor,
                      estilo: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'de ${mt(lim)} · ${(frac * 100).round()}%',
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 12),
                    BarraProgresso(
                      frac,
                      frac > 0.8 ? Cores.amarelo : Colors.white,
                      fundo: Colors.white24,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _contador(context, 'Hoje', s.netHojePacotes, s.netHojeValor)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _contador(context, 'Semana', s.netSemanaPacotes, s.netSemanaValor),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _contador(context, 'Mês', s.netMesPacotes, s.netMesValor)),
                ],
              ),
              const SecaoTitulo('Para quê?'),
              Cartao(
                child: Column(
                  children: [
                    Row(
                      children: [
                        _legenda(Cores.roxo, 'Trabalho', trabalho),
                        const Spacer(),
                        _legenda(Cores.lilasForte, 'Lazer', lazer),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        height: 14,
                        child: Row(
                          children: [
                            Expanded(
                              flex: trabalho == 0 && lazer == 0 ? 1 : trabalho,
                              child: Container(color: Cores.roxo),
                            ),
                            Expanded(
                              flex: trabalho == 0 && lazer == 0 ? 1 : lazer,
                              child: Container(color: Cores.lilasForte),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SecaoTitulo('Últimos 30 dias'),
              Cartao(
                padding: const EdgeInsets.fromLTRB(10, 18, 16, 8),
                child: SizedBox(
                  height: 180,
                  child: d == null
                      ? const Center(child: CircularProgressIndicator())
                      : _grafico(context, d.ultimos30, s.catInternet?.limiteDiario ?? 0),
                ),
              ),
              const SizedBox(height: 12),
              Cartao(
                cor: Cores.lilas,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(PhosphorIconsBold.lightbulb, color: Cores.roxo),
                        SizedBox(width: 8),
                        Text(
                          'Em perspetiva',
                          style: TextStyle(color: Cores.roxoProfundo, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Este mês já gastaste ${mt(s.netMesValor, forcar: true)} em internet'
                      '${transp > 0 ? ' = ${(s.netMesValor / transp).toStringAsFixed(0)} dias de transporte' : ''}'
                      '${meta != null ? ' = ${(s.netMesValor * 100 / meta.valorAlvo).round()}% da meta ${meta.nome}' : ''}.',
                      style: const TextStyle(color: Cores.roxoProfundo, fontSize: 15, height: 1.35),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                padding: EdgeInsets.zero,
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.45,
                children: [
                  _info(
                    context,
                    PhosphorIconsBold.piggyBank,
                    'Poupado com o Modo Pausa',
                    mt(s.poupadoPausa),
                  ),
                  _info(
                    context,
                    PhosphorIconsBold.fire,
                    'Sequência dentro do limite',
                    d == null
                        ? '…'
                        : '${plural(d.sequencia, 'dia', 'dias')} (recorde ${d.recorde})',
                  ),
                  _info(
                    context,
                    PhosphorIconsBold.arrowsLeftRight,
                    'vs mês passado',
                    d?.mesAnterior == null
                        ? 'Sem dados'
                        : s.netMesValor > d!.mesAnterior!
                        ? '+${mt(s.netMesValor - d.mesAnterior!)} do que no mês passado'
                        : '-${mt(d.mesAnterior! - s.netMesValor)}, estás a melhorar!',
                  ),
                  _info(
                    context,
                    PhosphorIconsBold.cellSignalFull,
                    'Custo médio por GB',
                    d?.custoGb == null ? 'Indica os MB' : mt(d!.custoGb!),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Limite diário: ${plural(s.config.internetDiaPacotes, 'pacote', 'pacotes')} '
                'ou ${mt(s.catInternet?.limiteDiario ?? 0, forcar: true)}. '
                'O Modo Pausa ativa-se no ${s.config.pausaAPartir}.º pacote do dia.',
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _contador(BuildContext context, String r, int pacotes, int valor) {
    final cs = Theme.of(context).colorScheme;
    return Cartao(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(r, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5)),
          const SizedBox(height: 4),
          Text(
            plural(pacotes, 'pacote', 'pacotes'),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          Text(
            mt(valor),
            style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _legenda(Color c, String r, int v) => Row(
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text('$r: ', style: const TextStyle(fontWeight: FontWeight.w600)),
      Text(mt(v), style: const TextStyle(fontWeight: FontWeight.w800)),
    ],
  );

  Widget _info(BuildContext context, IconData i, String r, String v) {
    final cs = Theme.of(context).colorScheme;
    return Cartao(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(i, color: cs.primary),
          const Spacer(),
          Text(r, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
          const SizedBox(height: 2),
          Text(
            v,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _grafico(BuildContext context, List<int> dias, int limiteDia) {
    final cs = Theme.of(context).colorScheme;
    final maxY = [...dias, limiteDia, 25].reduce((a, b) => a > b ? a : b) * 1.2;
    return BarChart(
      BarChartData(
        maxY: maxY.toDouble(),
        alignment: BarChartAlignment.spaceBetween,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: maxY / 4,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: cs.onSurfaceVariant.withValues(alpha: 0.12), strokeWidth: 1),
        ),
        extraLinesData: limiteDia > 0
            ? ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(
                    y: limiteDia.toDouble(),
                    color: Cores.vermelho.withValues(alpha: 0.7),
                    strokeWidth: 1.5,
                    dashArray: [6, 4],
                  ),
                ],
              )
            : null,
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 34,
              interval: maxY / 4,
              getTitlesWidget: (v, m) =>
                  Text('${v.round()}', style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (v, m) {
                final i = v.toInt();
                if (i % 7 != 1 && i != 29) return const SizedBox.shrink();
                return Text(
                  i == 29 ? 'hoje' : '-${29 - i}d',
                  style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => Cores.roxoProfundo,
            getTooltipItem: (g, a, r, b) => BarTooltipItem(
              mt(r.toY.round(), forcar: true),
              const TextStyle(color: Colors.white),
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
                  borderRadius: BorderRadius.circular(4),
                  color: limiteDia > 0 && dias[i] > limiteDia
                      ? Cores.vermelho
                      : i == 29
                      ? Cores.roxo
                      : Cores.lilasForte,
                ),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _novoPacote(BuildContext context, AppState s) async {
    final valor = s.catInternet?.limiteDiario ?? s.config.internetDiaValor;
    if (s.pausaAplica()) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => PausaScreen(valor: valor > 0 ? valor : 25),
        ),
      );
      return;
    }
    final motivo = await pedirMotivoInternet(context);
    if (motivo == null || !context.mounted) return;
    final id = await s.registarGasto(
      categoriaId: s.catInternet!.id!,
      valor: valor > 0 ? valor : 25,
      descricao: 'Pacote de internet',
      motivo: motivo,
    );
    if (context.mounted) {
      snack(
        context,
        'Registado: Internet ${mt(valor, forcar: true)}',
        segundos: 5,
        acao: SnackBarAction(label: 'DESFAZER', onPressed: () => s.apagarGasto(id)),
      );
    }
  }

  Future<void> _editarLimites(BuildContext context, AppState s) async {
    final net = s.catInternet;
    if (net == null) return;
    await editarLimiteSheet(
      context,
      titulo: 'Limite mensal de internet',
      valorInicial: net.limiteMensal,
      maximo: 2000,
      passo: 25,
      extra: (set, estado) => [
        const SizedBox(height: 14),
        Row(
          children: [
            const Expanded(
              child: Text('Pacotes por dia', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            IconButton.filledTonal(
              onPressed: () => set(() => estado['pacotes'] = (estado['pacotes']! - 1).clamp(1, 10)),
              icon: const Icon(PhosphorIconsBold.minus),
            ),
            SizedBox(
              width: 36,
              child: Text(
                '${estado['pacotes']}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
            IconButton.filledTonal(
              onPressed: () => set(() => estado['pacotes'] = (estado['pacotes']! + 1).clamp(1, 10)),
              icon: const Icon(PhosphorIconsBold.plus),
            ),
          ],
        ),
        Row(
          children: [
            const Expanded(
              child: Text('Valor por dia', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            IconButton.filledTonal(
              onPressed: () => set(() => estado['dia'] = (estado['dia']! - 5).clamp(0, 500)),
              icon: const Icon(PhosphorIconsBold.minus),
            ),
            SizedBox(
              width: 72,
              child: Text(
                mt(estado['dia']!, forcar: true),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            IconButton.filledTonal(
              onPressed: () => set(() => estado['dia'] = (estado['dia']! + 5).clamp(0, 500)),
              icon: const Icon(PhosphorIconsBold.plus),
            ),
          ],
        ),
      ],
      estadoInicial: {'pacotes': s.config.internetDiaPacotes, 'dia': net.limiteDiario},
      aoGuardar: (v, estado) async {
        await s.gravarConfig({'internet_dia_pacotes': '${estado['pacotes']}'});
        await s.guardarCategoria(net.copyWith(limiteMensal: v, limiteDiario: estado['dia']));
      },
    );
  }
}

/// Folha inferior com controlo deslizante para definir um limite
/// (inspirada no cartão "Set monthly budget" do modelo).
Future<void> editarLimiteSheet(
  BuildContext context, {
  required String titulo,
  required int valorInicial,
  required int maximo,
  int passo = 50,
  required Future<void> Function(int valor, Map<String, int> estado) aoGuardar,
  List<Widget> Function(StateSetter set, Map<String, int> estado)? extra,
  Map<String, int> estadoInicial = const {},
}) async {
  var valor = valorInicial.clamp(0, maximo);
  final estado = Map<String, int>.from(estadoInicial);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (c) => StatefulBuilder(
      builder: (c, set) {
        final cs = Theme.of(c).colorScheme;
        return Padding(
          padding: EdgeInsets.fromLTRB(22, 0, 22, MediaQuery.of(c).viewInsets.bottom + 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(color: Cores.roxoProfundo, shape: BoxShape.circle),
                child: const Icon(PhosphorIconsFill.wallet, color: Colors.white, size: 38),
              ),
              const SizedBox(height: 14),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Valor: ${mt(valor, forcar: true)}',
                style: TextStyle(color: cs.primary, fontWeight: FontWeight.w800, fontSize: 16),
              ),
              Slider(
                value: valor.toDouble(),
                min: 0,
                max: maximo.toDouble(),
                divisions: maximo ~/ passo,
                label: mt(valor, forcar: true),
                onChanged: (v) => set(() => valor = (v / passo).round() * passo),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('0', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                  Text(
                    milhares(maximo),
                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
                  ),
                ],
              ),
              if (extra != null) ...extra(set, estado),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: Cores.roxoProfundo),
                      onPressed: () => set(() => valor = 0),
                      child: const Text('Limpar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        await aoGuardar(valor, estado);
                        if (c.mounted) Navigator.pop(c);
                      },
                      child: const Text('Definir'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}
