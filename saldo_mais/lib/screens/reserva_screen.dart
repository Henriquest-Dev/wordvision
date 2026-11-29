// Reserva de emergência (4.9): saldo, meta opcional e histórico.
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../widgets/comuns.dart';

class ReservaView extends StatelessWidget {
  const ReservaView({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final metaReserva = s.config.inteiro('reserva_meta');
    final frac = metaReserva > 0 ? s.saldoReserva / metaReserva : 0.0;
    return FutureBuilder<List<Movimento>>(
      future: s.repo.movimentosReserva(),
      builder: (context, snap) {
        final movs = snap.data ?? const <Movimento>[];
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 120),
          children: [
            Cartao(
              gradiente: const LinearGradient(
                colors: [Cores.roxoProfundo, Cores.roxo],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(PhosphorIconsBold.shieldCheck, color: Colors.white70),
                      const SizedBox(width: 8),
                      const Text('A tua reserva', style: TextStyle(color: Colors.white70)),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Meta da reserva',
                        icon: const Icon(PhosphorIconsBold.flag, color: Colors.white),
                        onPressed: () async {
                          final v = await pedirValor(
                            context,
                            titulo: 'Meta da reserva',
                            inicial: metaReserva,
                            ajuda: 'Quanto queres ter guardado para emergências?',
                          );
                          if (v != null) await s.gravarConfig({'reserva_meta': '$v'});
                        },
                      ),
                    ],
                  ),
                  Text(
                    mt(s.saldoReserva),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (metaReserva > 0) ...[
                    const SizedBox(height: 10),
                    BarraProgresso(frac, Colors.white, fundo: Colors.white24),
                    const SizedBox(height: 6),
                    Text(
                      '${(frac * 100).clamp(0, 100).round()}% da meta de ${mt(metaReserva)}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    onPressed: () async {
                      final v = await pedirValor(
                        context,
                        titulo: 'Guardar na reserva',
                        ajuda: 'Saldo livre do mês: ${mt(s.livre, forcar: true)}',
                      );
                      if (v != null) await s.depositarReserva(v, 'Depósito');
                    },
                    icon: const Icon(PhosphorIconsBold.plus),
                    label: const Text('Guardar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    onPressed: s.saldoReserva <= 0 ? null : () => _retirar(context, s),
                    icon: const Icon(PhosphorIconsBold.minus),
                    label: const Text('Retirar'),
                  ),
                ),
              ],
            ),
            const SecaoTitulo('Histórico'),
            Cartao(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: movs.isEmpty
                  ? const EstadoVazio(
                      '🐷',
                      'A reserva enche-se no dia do salário, com o passo "Separar para mim".',
                    )
                  : Column(
                      children: [
                        for (final m in movs)
                          LinhaMovimento(
                            icon: m.valor >= 0
                                ? PhosphorIconsBold.arrowDownLeft
                                : PhosphorIconsBold.arrowUpRight,
                            cor: m.valor >= 0 ? Cores.verde : Cores.vermelho,
                            titulo: m.motivo.isEmpty
                                ? (m.valor >= 0 ? 'Depósito' : 'Retirada')
                                : m.motivo,
                            subtitulo: dataNumerica(m.data),
                            valor: m.valor.abs(),
                            entrada: m.valor >= 0,
                          ),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _retirar(BuildContext context, AppState s) async {
    final v = await pedirValor(
      context,
      titulo: 'Retirar da reserva',
      ajuda: 'Disponível: ${mt(s.saldoReserva, forcar: true)}',
    );
    if (v == null || !context.mounted) return;
    if (v > s.saldoReserva) {
      snack(context, 'A reserva só tem ${mt(s.saldoReserva, forcar: true)}.');
      return;
    }
    final motivo = await pedirTexto(context, titulo: 'Motivo (obrigatório)');
    if (motivo == null || !context.mounted) return;
    // Confirmação dupla.
    final ok1 = await confirmar(
      context,
      titulo: 'Tens a certeza?',
      texto: 'Isto é a tua reserva.',
      sim: 'Sim, continuar',
      perigo: true,
    );
    if (!ok1 || !context.mounted) return;
    final ok2 = await confirmar(
      context,
      titulo: 'Última confirmação',
      texto: 'Retirar ${mt(v, forcar: true)} da reserva para: $motivo?',
      sim: 'Retirar',
      perigo: true,
    );
    if (ok2) await s.retirarReserva(v, motivo);
  }
}
