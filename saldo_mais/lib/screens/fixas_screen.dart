// Despesas fixas (4.5): estado pago/por pagar do mês e configuração das fixas.
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../utils/icones.dart';
import '../widgets/comuns.dart';

class FixasScreen extends StatelessWidget {
  const FixasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final porPagar = s.fixasMes.where((f) => !f.paga).fold(0, (a, f) => a + f.valor);
    return Scaffold(
      appBar: AppBar(title: const Text('Despesas fixas')),
      body: FutureBuilder<List<DespesaFixa>>(
        future: s.repo.despesasFixas(),
        builder: (context, snap) {
          final config = snap.data ?? const <DespesaFixa>[];
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
            children: [
              Cartao(
                cor: Cores.lilas,
                child: Row(
                  children: [
                    const IconeCirculo(PhosphorIconsRegular.receipt, Cores.roxo, solido: true),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Por pagar este mês',
                            style: TextStyle(color: Cores.roxoEscuro, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            mt(porPagar),
                            style: const TextStyle(
                              color: Cores.roxoProfundo,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SecaoTitulo('Este mês'),
              Cartao(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: s.fixasMes.isEmpty
                    ? Column(
                        children: [
                          const EstadoVazio(
                            PhosphorIconsRegular.calendarBlank,
                            'As despesas fixas são separadas quando registas o salário.',
                          ),
                          TextButton(onPressed: s.gerarFixas, child: const Text('Separar agora')),
                        ],
                      )
                    : Column(
                        children: [
                          for (final f in s.fixasMes)
                            CheckboxListTile(
                              value: f.paga,
                              onChanged: (_) async {
                                await s.alternarFixa(f);
                                if (context.mounted) {
                                  snack(
                                    context,
                                    f.paga ? '${f.nome}: por pagar' : '${f.nome}: pago',
                                  );
                                }
                              },
                              secondary: IconeCirculo(
                                icone(s.catPorId[f.categoriaId]?.icone),
                                Color(s.catPorId[f.categoriaId]?.cor ?? Cores.roxo.toARGB32()),
                                tamanho: 40,
                              ),
                              title: Text(
                                f.nome,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                '${mt(f.valor)} · ${f.paga ? 'Pago' : 'Por pagar'}',
                                style: TextStyle(color: f.paga ? Cores.verde : cs.onSurfaceVariant),
                              ),
                            ),
                        ],
                      ),
              ),
              SecaoTitulo(
                'Configuração',
                acao: 'Adicionar',
                onAcao: () => editarFixa(context, s, null),
              ),
              Cartao(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: config.isEmpty
                    ? const EstadoVazio(
                        PhosphorIconsRegular.listPlus,
                        'Sem despesas fixas configuradas.',
                      )
                    : Column(
                        children: [
                          for (final d in config)
                            ListTile(
                              leading: const Icon(PhosphorIconsRegular.repeat),
                              title: Text(d.nome),
                              subtitle: Text(
                                '${mt(d.valor)} · ${d.diaVencimento == 0 ? 'no dia do salário' : 'vence dia ${d.diaVencimento}'}',
                              ),
                              trailing: const Icon(PhosphorIconsRegular.pencilSimple, size: 20),
                              onTap: () => editarFixa(context, s, d),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 10),
              Text(
                'Alterações na configuração aplicam-se a partir do próximo salário. '
                'Lembrete: ${s.config.inteiro('fixas_dias_antes')} dias antes do vencimento.',
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Criar/editar uma despesa fixa configurada.
Future<void> editarFixa(BuildContext context, AppState s, DespesaFixa? d) async {
  final nomeCtl = TextEditingController(text: d?.nome ?? '');
  final valorCtl = TextEditingController(text: d == null ? '' : '${d.valor}');
  final diaCtl = TextEditingController(
    text: d == null || d.diaVencimento == 0 ? '' : '${d.diaVencimento}',
  );
  var cat =
      d?.categoriaId ??
      s.categorias.where((c) => c.sistema == Sistema.casa).firstOrNull?.id ??
      s.categorias.first.id!;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(c).viewInsets.bottom + 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                d == null ? 'Nova despesa fixa' : 'Editar despesa fixa',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nomeCtl,
                decoration: const InputDecoration(labelText: 'Nome'),
              ),
              const SizedBox(height: 10),
              CampoValor(controller: valorCtl),
              const SizedBox(height: 10),
              TextField(
                controller: diaCtl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Dia de vencimento (vazio = no dia do salário)',
                ),
              ),
              const SizedBox(height: 12),
              SeletorCategoria(
                categorias: s.categorias.where((c) => c.ativa).toList(),
                selecionada: cat,
                onChanged: (v) => set(() => cat = v),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  if (d != null)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          await s.apagarDespesaFixa(d.id!);
                          if (c.mounted) Navigator.pop(c);
                        },
                        child: const Text('Remover'),
                      ),
                    ),
                  if (d != null) const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        final v = lerValor(valorCtl.text);
                        if (nomeCtl.text.trim().isEmpty || v == null || v <= 0) return;
                        await s.guardarDespesaFixa(
                          DespesaFixa(
                            id: d?.id,
                            nome: nomeCtl.text.trim(),
                            valor: v,
                            diaVencimento: (lerValor(diaCtl.text) ?? 0).clamp(0, 31),
                            categoriaId: cat,
                          ),
                        );
                        if (c.mounted) Navigator.pop(c);
                      },
                      child: const Text('Guardar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
