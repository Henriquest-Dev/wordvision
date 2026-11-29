// Últimas ações: tudo o que registaste, com "Desfazer" em cada uma.
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/phosphor.dart';
import '../utils/formato.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';

IconData iconeAcao(String tipo) => switch (tipo) {
  TipoAcao.gasto => PhosphorIconsRegular.receipt,
  TipoAcao.salario => PhosphorIconsRegular.money,
  TipoAcao.extra => PhosphorIconsRegular.coins,
  TipoAcao.ajuste => PhosphorIconsRegular.wallet,
  TipoAcao.separar => PhosphorIconsRegular.piggyBank,
  TipoAcao.pagamento => PhosphorIconsRegular.calendarCheck,
  TipoAcao.meta => PhosphorIconsRegular.flag,
  TipoAcao.reserva => PhosphorIconsRegular.piggyBank,
  TipoAcao.emergencia => PhosphorIconsRegular.firstAidKit,
  _ => PhosphorIconsRegular.circle,
};

class AcoesScreen extends StatelessWidget {
  const AcoesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Últimas ações')),
      body: FutureBuilder<List<Acao>>(
        future: s.repo.acoes(limite: 80),
        builder: (context, snap) {
          final acoes = snap.data;
          if (acoes == null) {
            return const Padding(padding: EdgeInsets.all(kGutter), child: Esqueleto(linhas: 8));
          }
          if (acoes.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(kGutter),
              child: Cartao(
                child: EstadoVazio(
                  PhosphorIconsRegular.arrowCounterClockwise,
                  'Ainda não fizeste nenhuma ação. Tudo o que registares aparece aqui e pode ser desfeito.',
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(kGutter, 4, kGutter, 40),
            children: [
              Text(
                'Desfazer remove tudo o que essa ação gravou (gasto, entrada, depósito…) e recalcula os saldos.',
                style: TextStyle(color: cs.onSurfaceVariant, height: 1.4),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < acoes.length; i++)
                Surgir(
                  indice: i,
                  child: _Linha(a: acoes[i]),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Linha extends StatelessWidget {
  final Acao a;
  const _Linha({required this.a});

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Cartao(
        raio: 18,
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
        child: Row(
          children: [
            CirculoIcone(iconeAcao(a.tipo), tamanho: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.descricao,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration: a.desfeita ? TextDecoration.lineThrough : null,
                      color: a.desfeita ? cs.onSurfaceVariant : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${diaRelativo(a.data, s.hoje)}, ${hora(a.data)}'
                    '${a.valor != 0 ? ' · ${mt(a.valor, sinal: true)}' : ''}',
                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            if (a.desfeita)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'Desfeita',
                  style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5),
                ),
              )
            else
              TextButton(
                onPressed: () async {
                  final ok = await confirmar(
                    context,
                    titulo: 'Desfazer?',
                    texto: '"${a.descricao}" vai ser anulada e os saldos recalculados.',
                    sim: 'Desfazer',
                  );
                  if (!ok) return;
                  await s.desfazer(a.id);
                  if (context.mounted) snack(context, 'Ação desfeita');
                },
                child: const Text('Desfazer'),
              ),
          ],
        ),
      ),
    );
  }
}
