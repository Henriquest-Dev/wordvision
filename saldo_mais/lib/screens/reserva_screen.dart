// Reserva de emergência: saldo, meta, declarar emergências e histórico.
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/phosphor.dart';
import '../utils/formato.dart';
import '../widgets/acoes_rapidas.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';

class ReservaScreen extends StatelessWidget {
  const ReservaScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Reserva de emergência')),
    body: const ReservaView(),
  );
}

class ReservaView extends StatelessWidget {
  const ReservaView({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final metaReserva = s.config.inteiro('reserva_meta');
    final frac = metaReserva > 0 ? s.saldoReserva / metaReserva : 0.0;
    return FutureBuilder<(List<Movimento>, List<Emergencia>)>(
      future: (() async => (await s.repo.movimentosReserva(), await s.repo.emergencias()))(),
      builder: (context, snap) {
        final movs = snap.data?.$1 ?? const <Movimento>[];
        final emergencias = snap.data?.$2 ?? const <Emergencia>[];
        var i = 0;
        return ListView(
          padding: const EdgeInsets.fromLTRB(kGutter, 4, kGutter, 40),
          children: [
            Surgir(
              indice: i++,
              child: Cartao(
                gradiente: eEscuro(context) ? null : Cores.gradienteSaldo,
                raio: 26,
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('Na reserva', style: TextStyle(color: cs.onSurfaceVariant)),
                        ),
                        GestureDetector(
                          onTap: () async {
                            final v = await pedirValor(
                              context,
                              titulo: 'Meta da reserva',
                              inicial: metaReserva,
                              ajuda: 'Quanto queres ter guardado para emergências?',
                            );
                            if (v != null) await s.gravarConfig({'reserva_meta': '$v'});
                          },
                          child: Text(
                            'Meta: ${mt(metaReserva)}',
                            style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    NumeroAnimado(
                      s.saldoReserva,
                      estilo: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
                    ),
                    if (metaReserva > 0) ...[
                      const SizedBox(height: 14),
                      BarraProgresso(
                        frac,
                        Cores.roxo,
                        altura: 6,
                        fundo: Colors.white.withValues(alpha: 0.7),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        frac >= 1
                            ? 'Meta da reserva atingida.'
                            : 'Faltam ${mt(metaReserva - s.saldoReserva)} para a meta.',
                        style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Surgir(
              indice: i++,
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        final v = await pedirValor(
                          context,
                          titulo: 'Guardar na reserva',
                          ajuda: 'Saldo livre: ${mt(s.livre, forcar: true)}',
                        );
                        if (v == null) return;
                        await s.depositarReserva(v, 'Depósito');
                        if (context.mounted) {
                          avisoComDesfazer(
                            context,
                            s,
                            'Guardado ${mt(v, forcar: true)} na reserva',
                          );
                        }
                      },
                      icon: const Icon(PhosphorIconsRegular.plus),
                      label: const Text('Guardar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => abrirEmergencia(context),
                      icon: const Icon(PhosphorIconsRegular.firstAidKit),
                      label: const Text('Emergência'),
                    ),
                  ),
                ],
              ),
            ),
            const SecaoTitulo('Emergências'),
            if (emergencias.isEmpty)
              const Cartao(
                child: EstadoVazio(
                  PhosphorIconsRegular.shieldCheck,
                  'Sem emergências registadas. Quando acontecer alguma, declara-a aqui para ficar no relatório.',
                ),
              ),
            for (final e in emergencias)
              LinhaMovimento(
                icon: PhosphorIconsRegular.firstAidKit,
                titulo: tiposEmergencia[e.tipo] ?? 'Emergência',
                subtitulo: [
                  dataCurta(e.data),
                  if (e.descricao.isNotEmpty) e.descricao,
                  if (e.daReserva > 0) '${mt(e.daReserva)} da reserva',
                ].join(' · '),
                valor: e.valor,
              ),
            const SecaoTitulo('Movimentos da reserva'),
            if (movs.isEmpty)
              const Cartao(
                child: EstadoVazio(
                  PhosphorIconsRegular.piggyBank,
                  'A reserva enche-se no dia do salário, no passo "Separar para mim".',
                ),
              ),
            for (final m in movs)
              LinhaMovimento(
                icon: m.valor >= 0
                    ? PhosphorIconsRegular.arrowDownLeft
                    : PhosphorIconsRegular.arrowUpRight,
                titulo: m.motivo.isEmpty ? (m.valor >= 0 ? 'Depósito' : 'Retirada') : m.motivo,
                subtitulo: dataNumerica(m.data),
                valor: m.valor.abs(),
                entrada: m.valor >= 0,
              ),
          ],
        );
      },
    );
  }
}
