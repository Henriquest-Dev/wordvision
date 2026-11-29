// Separador "Carteira", como o ecrã "Activity" do modelo roxo: cartão lilás
// com o gráfico circular do mês, atalhos ("Quick Menu") e categorias.
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/phosphor.dart';
import '../utils/formato.dart';
import '../utils/icones.dart';
import '../widgets/acoes_rapidas.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';
import 'entradas_screen.dart';
import 'metas_screen.dart';
import 'orcamento_screen.dart';
import 'pagamentos_screen.dart';
import 'reserva_screen.dart';

/// Tons de roxo para o gráfico (do mais forte ao mais claro).
const tonsGrafico = [
  Color(0xFF6B3DF5),
  Color(0xFF2E1A7A),
  Color(0xFF9C7BFF),
  Color(0xFF4A22C9),
  Color(0xFFC6B5FF),
  Color(0xFF1E1340),
  Color(0xFF8B79C9),
  Color(0xFFE0D6FF),
];

class CarteiraScreen extends StatelessWidget {
  const CarteiraScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context).textTheme;
    void ir(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    var i = 0;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(kGutter, 14, kGutter, 130),
        children: [
          Surgir(
            indice: i++,
            child: Row(
              children: [
                Expanded(child: Text('Carteira', style: t.headlineMedium)),
                BotaoCirculo(
                  icon: PhosphorIconsRegular.plus,
                  dica: 'Nova categoria',
                  onTap: () => editarCategoria(context, s, null),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Surgir(indice: i++, child: const _CartaoMes()),
          Surgir(indice: i++, child: const SecaoTitulo('Atalhos')),
          Surgir(
            indice: i++,
            child: SizedBox(
              height: 128,
              child: ListView(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                children: [
                  AtalhoLilas(
                    icon: PhosphorIconsRegular.wallet,
                    rotulo: 'Atualizar saldo',
                    onTap: () => abrirAjustarSaldo(context),
                  ),
                  const SizedBox(width: 12),
                  AtalhoLilas(
                    icon: PhosphorIconsRegular.calendarCheck,
                    rotulo: 'Pagamentos',
                    onTap: () => ir(const PagamentosScreen()),
                  ),
                  const SizedBox(width: 12),
                  AtalhoLilas(
                    icon: PhosphorIconsRegular.flag,
                    rotulo: 'Metas',
                    onTap: () => ir(const MetasScreen()),
                  ),
                  const SizedBox(width: 12),
                  AtalhoLilas(
                    icon: PhosphorIconsRegular.piggyBank,
                    rotulo: 'Reserva de emergência',
                    onTap: () => ir(const ReservaScreen()),
                  ),
                  const SizedBox(width: 12),
                  AtalhoLilas(
                    icon: PhosphorIconsRegular.arrowDownLeft,
                    rotulo: 'Entradas do mês',
                    onTap: () => ir(const EntradasMesScreen()),
                  ),
                ],
              ),
            ),
          ),
          Surgir(indice: i++, child: const SecaoTitulo('Categorias')),
          for (final c in s.categorias.where((c) => c.ativa))
            Surgir(
              indice: i++,
              child: _LinhaCategoria(c: c),
            ),
        ],
      ),
    );
  }
}

/// Cartão lilás com o gráfico circular dos gastos do mês.
class _CartaoMes extends StatelessWidget {
  const _CartaoMes();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final porCat = <int, int>{};
    for (final g in s.gastosMes) {
      porCat[g.categoriaId] = (porCat[g.categoriaId] ?? 0) + g.valor;
    }
    final ordenadas = porCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final total = s.totalGastosMes;
    final fim = s.proxSalario.subtract(const Duration(days: 1));
    return Cartao(
      gradiente: eEscuro(context) ? null : Cores.gradienteLilas,
      raio: 28,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Saldo disponível', style: TextStyle(color: cs.onSurfaceVariant)),
                    const SizedBox(height: 4),
                    NumeroAnimado(
                      s.saldoAtual,
                      estilo: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${dataCurta(s.mes.inicio)} – ${dataCurta(fim)}',
                  style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 210,
            child: total == 0
                ? Center(
                    child: Text(
                      'Ainda sem gastos neste mês',
                      style: TextStyle(color: cs.onSurfaceVariant),
                    ),
                  )
                : Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          sectionsSpace: 4,
                          centerSpaceRadius: 64,
                          startDegreeOffset: -90,
                          sections: [
                            for (var i = 0; i < ordenadas.length; i++)
                              PieChartSectionData(
                                value: ordenadas[i].value.toDouble(),
                                color: tonsGrafico[i % tonsGrafico.length],
                                radius: i == 0 ? 40 : 34,
                                showTitle: false,
                              ),
                          ],
                        ),
                        duration: const Duration(milliseconds: 600),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          NumeroAnimado(
                            total,
                            estilo: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'gastos do mês',
                            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
          if (total > 0) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                for (var i = 0; i < ordenadas.length && i < 6; i++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: tonsGrafico[i % tonsGrafico.length],
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${s.catPorId[ordenadas[i].key]?.nome ?? '?'} ${(ordenadas[i].value * 100 / total).round()}%',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LinhaCategoria extends StatelessWidget {
  final Categoria c;
  const _LinhaCategoria({required this.c});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final gasto = s.gastosMes.where((g) => g.categoriaId == c.id).fold(0, (a, g) => a + g.valor);
    final limite = s.limiteMensalEfetivo(c);
    final frac = limite > 0 ? gasto / limite : 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Cartao(
        raio: 18,
        padding: const EdgeInsets.fromLTRB(12, 12, 16, 14),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CategoriaDetalheScreen(categoriaId: c.id!)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                CirculoIcone(icone(c.icone), tamanho: 44),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.nome,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        limite > 0 ? '${mt(gasto)} de ${mt(limite)}' : '${mt(gasto)} · sem limite',
                        style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (limite > 0)
                  Text(
                    gasto > limite ? '+${mt(gasto - limite)}' : mt(limite - gasto),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: gasto > limite ? Cores.vermelho : cs.onSurface,
                    ),
                  ),
              ],
            ),
            if (limite > 0) ...[
              const SizedBox(height: 12),
              BarraProgresso(
                frac,
                frac > 1 ? Cores.vermelho : (frac > 0.8 ? Cores.amarelo : Cores.roxo),
                altura: 6,
                fundo: cs.surface,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
