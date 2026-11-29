// Fechar mês (4.11): resumo final e destino da sobra; depois abre o novo mês.
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../widgets/comuns.dart';
import '../widgets/registo.dart';
import 'entradas_screen.dart';

class FecharMesScreen extends StatefulWidget {
  /// Se verdadeiro, abre o registo do salário depois de fechar.
  final bool depoisSalario;
  const FecharMesScreen({super.key, this.depoisSalario = false});

  @override
  State<FecharMesScreen> createState() => _FecharMesScreenState();
}

class _FecharMesScreenState extends State<FecharMesScreen> {
  String destino = 'transitar';
  int? metaId;
  bool aFechar = false;

  Future<void> _fechar() async {
    final s = context.read<AppState>();
    if (destino == 'meta' && metaId == null) {
      snack(context, 'Escolhe a meta que recebe a sobra.');
      return;
    }
    setState(() => aFechar = true);
    await s.fecharMes(destino, metaId: metaId);
    if (!mounted) return;
    await celebrarConquistas(context);
    if (!mounted) return;
    if (widget.depoisSalario) {
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const SalarioScreen()),
      );
    } else {
      Navigator.pop(context);
      snack(context, 'Mês fechado. Bem-vindo ao novo mês!');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final sobra = s.livre;
    final metas = s.metas.where((m) => !m.concluida).toList();
    final fim = s.proxSalario.subtract(const Duration(days: 1));
    return Scaffold(
      appBar: AppBar(title: const Text('Fechar mês')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Text(
              '${dataCurta(s.mes.inicio)} – ${dataCurta(fim)}',
              style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Cartao(
              gradiente: const LinearGradient(
                colors: [Cores.roxoProfundo, Cores.roxo],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sobra >= 0 ? 'Sobrou este mês' : 'Ficaste a dever',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    mt(sobra),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Cartao(
              child: Column(
                children: [
                  _linha('Total recebido', s.totalEntradas + s.mes.saldoInicial, Cores.verde),
                  _linha('Total gasto', s.totalGastosMes, Cores.vermelho),
                  _linha('Poupado (reserva + metas)', s.enviadoReservaMetas, Cores.roxo),
                  if (s.fixasPorPagar > 0)
                    _linha('Fixas por pagar', s.fixasPorPagar, Cores.amarelo),
                ],
              ),
            ),
            if (sobra > 0) ...[
              const SizedBox(height: 22),
              const Text(
                'O que fazer com a sobra?',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
              const SizedBox(height: 10),
              RadioGroup<String>(
                groupValue: destino,
                onChanged: (v) => setState(() => destino = v!),
                child: Column(
                  children: [
                    const RadioListTile(
                      value: 'transitar',
                      title: Text('Passar para o próximo mês'),
                    ),
                    const RadioListTile(value: 'reserva', title: Text('Enviar para a reserva')),
                    RadioListTile(
                      value: 'meta',
                      enabled: metas.isNotEmpty,
                      title: const Text('Enviar para uma meta'),
                    ),
                  ],
                ),
              ),
              if (destino == 'meta')
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in metas)
                      ChoiceChip(
                        selected: metaId == m.id,
                        onSelected: (_) => setState(() => metaId = m.id),
                        label: Text(m.nome),
                      ),
                  ],
                ),
            ],
            if (sobra < 0) ...[
              const SizedBox(height: 14),
              Text(
                'O valor negativo passa para o próximo mês.',
                style: TextStyle(color: cs.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 26),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              onPressed: aFechar ? null : _fechar,
              child: Text(widget.depoisSalario ? 'Fechar mês e registar salário' : 'Fechar mês'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _linha(String r, int v, Color c) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(r, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        Text(mt(v), style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    ),
  );
}
