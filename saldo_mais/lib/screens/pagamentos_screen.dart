// Pagamentos do mês: despesas fixas + pagamentos previstos, separados por
// prioridade. Pagar cria o gasto (com "Desfazer").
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
import 'fixas_screen.dart';

class PagamentosScreen extends StatelessWidget {
  const PagamentosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final pendentes = s.pagamentosPendentes;
    final prioritarios = pendentes.where((f) => f.prioritario).toList();
    final esperar = pendentes.where((f) => !f.prioritario).toList();
    final pagos = s.fixasMes.where((f) => f.paga).toList();
    final total = pendentes.fold(0, (a, f) => a + f.valor);
    var i = 0;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pagamentos'),
        actions: [
          IconButton(
            tooltip: 'Novo pagamento',
            icon: const Icon(PhosphorIconsRegular.plus),
            onPressed: () => abrirPagamento(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(kGutter, 4, kGutter, 40),
        children: [
          Surgir(
            indice: i++,
            child: Cartao(
              gradiente: eEscuro(context) ? null : Cores.gradienteLilas,
              raio: 26,
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Por pagar este mês', style: TextStyle(color: cs.onSurfaceVariant)),
                  const SizedBox(height: 6),
                  NumeroAnimado(
                    total,
                    estilo: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: _mini(context, 'Prioritários', s.pagamentosPrioritarios)),
                      Expanded(child: _mini(context, 'Saldo depois', s.livre)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (pendentes.isEmpty && pagos.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 20),
              child: Cartao(
                child: EstadoVazio(
                  PhosphorIconsRegular.calendarCheck,
                  'Sem pagamentos previstos. Toca em + para adicionar o que vais pagar este mês.',
                ),
              ),
            ),
          if (prioritarios.isNotEmpty) ...[
            const SecaoTitulo('Prioritários'),
            for (final f in prioritarios)
              Surgir(
                indice: i++,
                child: _Linha(f: f),
              ),
          ],
          if (esperar.isNotEmpty) ...[
            const SecaoTitulo('Podem esperar'),
            for (final f in esperar)
              Surgir(
                indice: i++,
                child: _Linha(f: f),
              ),
          ],
          if (pagos.isNotEmpty) ...[
            const SecaoTitulo('Pagos este mês'),
            for (final f in pagos)
              Surgir(
                indice: i++,
                child: _Linha(f: f),
              ),
          ],
          const SizedBox(height: 18),
          OpcaoFolha(
            icon: PhosphorIconsRegular.repeat,
            titulo: 'Despesas fixas mensais',
            subtitulo: 'Pagamentos que se repetem em cada salário',
            onTap: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => const FixasScreen())),
          ),
        ],
      ),
    );
  }

  Widget _mini(BuildContext c, String r, int v) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(r, style: TextStyle(color: Theme.of(c).colorScheme.onSurfaceVariant, fontSize: 12.5)),
      const SizedBox(height: 2),
      NumeroAnimado(v, estilo: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
    ],
  );
}

class _Linha extends StatelessWidget {
  final FixaMes f;
  const _Linha({required this.f});

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final cs = Theme.of(context).colorScheme;
    final data = s.dataPagamento(f);
    final dias = data.difference(s.hoje).inDays;
    final semData = !f.recorrente && f.dataPrevista == null;
    final quando = f.paga
        ? 'Pago'
        : semData
        ? 'Sem data'
        : dias < 0
        ? 'Atrasado · ${dataCurta(data)}'
        : dias == 0
        ? 'Hoje'
        : 'Até ${dataCurta(data)}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Cartao(
        raio: 18,
        padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
        onTap: f.paga ? null : () => abrirPagamento(context, f),
        child: Row(
          children: [
            CirculoIcone(icone(s.catPorId[f.categoriaId]?.icone), tamanho: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    f.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      decoration: f.paga ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${mt(f.valor)} · $quando${f.recorrente ? ' · mensal' : ''}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: !f.paga && !semData && dias < 0 ? Cores.vermelho : cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (f.paga)
              TextButton(
                onPressed: () async {
                  await s.alternarFixa(f);
                  if (context.mounted) snack(context, '${f.nome} voltou a "por pagar"');
                },
                child: const Text('Anular'),
              )
            else
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(72, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  textStyle: const TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                onPressed: () => pagar(context, f),
                child: const Text('Pagar'),
              ),
          ],
        ),
      ),
    );
  }
}
