// Folhas de ação usadas em vários ecrãs: menu do "+", ajustar o saldo,
// pagamento previsto, declarar emergência e confirmar o dia.
// Todas as ações mostram "Desfazer" e ficam em Perfil › Últimas ações.
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../screens/entradas_screen.dart';
import '../screens/gasto_form_screen.dart';
import '../screens/metas_screen.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/phosphor.dart';
import '../utils/formato.dart';
import 'animacoes.dart';
import 'comuns.dart';

/// Linha de opção numa folha (ícone em círculo branco sobre cinza).
class OpcaoFolha extends StatelessWidget {
  final IconData icon;
  final String titulo;
  final String subtitulo;
  final VoidCallback onTap;
  const OpcaoFolha({
    super.key,
    required this.icon,
    required this.titulo,
    required this.subtitulo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Cartao(
        raio: 18,
        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
        onTap: onTap,
        child: Row(
          children: [
            CirculoIcone(icon, tamanho: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(subtitulo, style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
                ],
              ),
            ),
            Icon(PhosphorIconsRegular.caretRight, size: 18, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

Widget _cabecalhoFolha(BuildContext c, String titulo, [String? sub]) => Padding(
  padding: const EdgeInsets.fromLTRB(2, 0, 2, 16),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(titulo, style: Theme.of(c).textTheme.headlineSmall),
      if (sub != null) ...[
        const SizedBox(height: 4),
        Text(sub, style: TextStyle(color: Theme.of(c).colorScheme.onSurfaceVariant, height: 1.35)),
      ],
    ],
  ),
);

/// Folha com teclado: ajusta o padding ao teclado e permite scroll.
Future<T?> _folha<T>(BuildContext context, Widget Function(BuildContext, StateSetter) corpo) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(c).viewInsets.bottom + 20),
        child: SingleChildScrollView(child: SafeArea(top: false, child: corpo(c, set))),
      ),
    ),
  );
}

// ───────────────────────── Menu do "+" ─────────────────────────

Future<void> abrirMenuRegistar(BuildContext context) async {
  final s = context.read<AppState>();
  final opcoes = <(IconData, String, String, Future<void> Function())>[
    (
      PhosphorIconsRegular.receipt,
      'Gasto',
      'Valor, categoria e descrição',
      () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GastoFormScreen())),
    ),
    (
      PhosphorIconsRegular.arrowDownLeft,
      'Recebi dinheiro',
      'Salário ou outra entrada',
      () => abrirRecebi(context),
    ),
    (
      PhosphorIconsRegular.wallet,
      'Atualizar saldo',
      'Corrige o dinheiro que tens agora',
      () => abrirAjustarSaldo(context),
    ),
    (
      PhosphorIconsRegular.calendarCheck,
      'Pagamento previsto',
      'Algo que vais pagar, com prioridade',
      () => abrirPagamento(context),
    ),
    (
      PhosphorIconsRegular.flag,
      'Guardar numa meta',
      'Aproxima-te do teu objetivo',
      () async {
        final ativas = s.metas.where((m) => !m.concluida).toList();
        if (ativas.isEmpty) {
          await editarMeta(context, s, null);
          return;
        }
        if (ativas.length == 1) return depositarMeta(context, ativas.first);
        final i = await showModalBottomSheet<int>(
          context: context,
          builder: (c) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _cabecalhoFolha(c, 'Qual meta?'),
                  for (var i = 0; i < ativas.length; i++)
                    OpcaoFolha(
                      icon: PhosphorIconsRegular.flag,
                      titulo: ativas[i].nome,
                      subtitulo: 'Faltam ${mt(ativas[i].falta)}',
                      onTap: () => Navigator.pop(c, i),
                    ),
                ],
              ),
            ),
          ),
        );
        if (i != null && context.mounted) await depositarMeta(context, ativas[i]);
      },
    ),
    (
      PhosphorIconsRegular.firstAidKit,
      'Declarar emergência',
      'Usa a reserva e fica registado',
      () => abrirEmergencia(context),
    ),
  ];
  final escolha = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cabecalhoFolha(c, 'O que queres registar?'),
              for (var i = 0; i < opcoes.length; i++)
                Surgir(
                  indice: i,
                  child: OpcaoFolha(
                    icon: opcoes[i].$1,
                    titulo: opcoes[i].$2,
                    subtitulo: opcoes[i].$3,
                    onTap: () => Navigator.pop(c, i),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
  if (escolha != null && context.mounted) await opcoes[escolha].$4();
}

/// "Recebi dinheiro": salário ou outra entrada.
Future<void> abrirRecebi(BuildContext context) async {
  final escolha = await showModalBottomSheet<int>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cabecalhoFolha(c, 'Recebi dinheiro'),
            OpcaoFolha(
              icon: PhosphorIconsRegular.money,
              titulo: 'Salário',
              subtitulo: 'Separa as fixas e a reserva',
              onTap: () => Navigator.pop(c, 0),
            ),
            OpcaoFolha(
              icon: PhosphorIconsRegular.coins,
              titulo: 'Outra entrada',
              subtitulo: 'Um negócio, um trabalho extra, uma venda…',
              onTap: () => Navigator.pop(c, 1),
            ),
          ],
        ),
      ),
    ),
  );
  if (!context.mounted || escolha == null) return;
  if (escolha == 0) {
    await abrirSalario(context);
  } else {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const ExtraScreen()));
  }
}

// ───────────────────────── Atualizar saldo ─────────────────────────

/// "Quanto dinheiro tens agora?" — corrige o saldo à mão.
Future<void> abrirAjustarSaldo(BuildContext context) async {
  final s = context.read<AppState>();
  final valorCtl = TextEditingController(text: '${s.saldoAtual < 0 ? 0 : s.saldoAtual}');
  final notaCtl = TextEditingController();
  final ok = await _folha<bool>(context, (c, set) {
    final novo = lerValor(valorCtl.text) ?? 0;
    final dif = novo - s.saldoAtual;
    final cs = Theme.of(c).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalhoFolha(
          c,
          'Quanto tens agora?',
          'Escreve o dinheiro que tens disponível neste momento (carteira, M-Pesa, conta). '
              'O Saldo+ regista a diferença como ajuste.',
        ),
        CampoValor(
          controller: valorCtl,
          rotulo: 'Saldo disponível agora',
          grande: true,
          autofocus: true,
          onChanged: (_) => set(() {}),
        ),
        const SizedBox(height: 10),
        Text(
          dif == 0
              ? 'Sem alteração.'
              : '${dif > 0 ? 'Mais' : 'Menos'} ${mt(dif.abs(), forcar: true)} do que o saldo registado (${mt(s.saldoAtual, forcar: true)}).',
          style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: notaCtl,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'De onde veio / nota (opcional)'),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: dif == 0 ? null : () => Navigator.pop(c, true),
          child: const Text('Atualizar saldo'),
        ),
      ],
    );
  });
  if (ok != true) return;
  await s.ajustarSaldo(lerValor(valorCtl.text) ?? 0, nota: notaCtl.text.trim());
  if (context.mounted) {
    avisoComDesfazer(context, s, 'Saldo atualizado para ${mt(s.saldoAtual, forcar: true)}');
  }
}

// ───────────────────────── Pagamento previsto ─────────────────────────

/// Criar ou editar um pagamento previsto (com prioridade).
Future<void> abrirPagamento(BuildContext context, [FixaMes? f]) async {
  final s = context.read<AppState>();
  final nomeCtl = TextEditingController(text: f?.nome ?? '');
  final valorCtl = TextEditingController(text: f == null ? '' : '${f.valor}');
  var prioritario = f?.prioritario ?? true;
  DateTime? data = f == null ? null : s.dataPagamento(f);
  int? categoria = f?.categoriaId;
  final r = await _folha<String>(
    context,
    (c, set) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalhoFolha(
          c,
          f == null ? 'Pagamento previsto' : 'Editar pagamento',
          'Algo que vais pagar este mês. Os prioritários aparecem primeiro e ficam reservados no teu saldo.',
        ),
        TextField(
          controller: nomeCtl,
          autofocus: f == null,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'O quê? (ex.: Propina, Recarga, Dívida)'),
        ),
        const SizedBox(height: 12),
        CampoValor(controller: valorCtl),
        const SizedBox(height: 16),
        Text('Prioridade', style: Theme.of(c).textTheme.titleSmall),
        const SizedBox(height: 8),
        PilulaSegmentos<bool>(
          opcoes: const [(true, 'Prioritário'), (false, 'Pode esperar')],
          selecionado: prioritario,
          onChanged: (v) => set(() => prioritario = v),
        ),
        const SizedBox(height: 12),
        Cartao(
          raio: 16,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          onTap: () async {
            final d = await showDatePicker(
              context: c,
              initialDate: data ?? s.hoje,
              firstDate: s.hoje.subtract(const Duration(days: 60)),
              lastDate: s.hoje.add(const Duration(days: 400)),
            );
            if (d != null) set(() => data = d);
          },
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(PhosphorIconsRegular.calendarBlank),
            title: Text(data == null ? 'Data (opcional)' : 'Até ${dataNumerica(data!)}'),
            trailing: data == null
                ? null
                : IconButton(
                    icon: const Icon(PhosphorIconsRegular.x, size: 18),
                    onPressed: () => set(() => data = null),
                  ),
          ),
        ),
        if (f == null) ...[
          const SizedBox(height: 14),
          Text('Categoria', style: Theme.of(c).textTheme.titleSmall),
          const SizedBox(height: 8),
          SeletorCategoria(
            categorias: s.categorias.where((k) => k.ativa).toList(),
            selecionada: categoria,
            onChanged: (v) => set(() => categoria = v),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            if (f != null) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(c, 'apagar'),
                  child: const Text('Remover'),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: () {
                  final v = lerValor(valorCtl.text);
                  if (nomeCtl.text.trim().isEmpty || v == null || v <= 0) return;
                  Navigator.pop(c, 'guardar');
                },
                child: Text(f == null ? 'Adicionar' : 'Guardar'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  if (r == null) return;
  if (r == 'apagar' && f != null) {
    await s.apagarPagamento(f);
    return;
  }
  final v = lerValor(valorCtl.text)!;
  if (f == null) {
    await s.adicionarPagamento(
      nome: nomeCtl.text.trim(),
      valor: v,
      prioritario: prioritario,
      data: data,
      categoriaId: categoria,
    );
    if (context.mounted) avisoComDesfazer(context, s, 'Pagamento previsto adicionado');
  } else {
    await s.editarPagamento(
      f,
      nome: nomeCtl.text.trim(),
      valor: v,
      prioritario: prioritario,
      data: data,
    );
  }
}

/// Marcar um pagamento como pago (com desfazer).
Future<void> pagar(BuildContext context, FixaMes f) async {
  final s = context.read<AppState>();
  final ok = await confirmar(
    context,
    titulo: 'Pagar ${f.nome}?',
    texto: '${mt(f.valor, forcar: true)} saem do teu saldo agora.',
    sim: 'Pagar',
  );
  if (!ok) return;
  await s.alternarFixa(f);
  if (context.mounted) avisoComDesfazer(context, s, 'Pago: ${f.nome}');
}

// ───────────────────────── Emergência ─────────────────────────

Future<void> abrirEmergencia(BuildContext context) async {
  final s = context.read<AppState>();
  final valorCtl = TextEditingController();
  final descCtl = TextEditingController();
  var tipo = 'saude';
  var usarReserva = s.saldoReserva > 0;
  final ok = await _folha<bool>(context, (c, set) {
    final v = lerValor(valorCtl.text) ?? 0;
    final daReserva = usarReserva ? (v < s.saldoReserva ? v : s.saldoReserva) : 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalhoFolha(
          c,
          'Declarar emergência',
          'Fica registada no relatório do mês. O valor sai primeiro da tua reserva.',
        ),
        Text('O que aconteceu?', style: Theme.of(c).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in tiposEmergencia.entries)
              ChoiceChip(
                selected: tipo == e.key,
                onSelected: (_) => set(() => tipo = e.key),
                label: Text(e.value),
              ),
          ],
        ),
        const SizedBox(height: 14),
        CampoValor(controller: valorCtl, onChanged: (_) => set(() {})),
        const SizedBox(height: 12),
        TextField(
          controller: descCtl,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Descrição (ex.: consulta e medicamentos)'),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: usarReserva,
          onChanged: s.saldoReserva <= 0 ? null : (x) => set(() => usarReserva = x),
          title: const Text('Pagar com a reserva'),
          subtitle: Text(
            'Disponível: ${mt(s.saldoReserva, forcar: true)}'
            '${v > 0 && usarReserva ? ' · ${mt(daReserva, forcar: true)} da reserva, ${mt(v - daReserva, forcar: true)} do saldo' : ''}',
          ),
        ),
        const SizedBox(height: 14),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Cores.vermelho),
          onPressed: v <= 0 ? null : () => Navigator.pop(c, true),
          child: const Text('Declarar emergência'),
        ),
      ],
    );
  });
  if (ok != true) return;
  await s.declararEmergencia(
    tipo: tipo,
    descricao: descCtl.text.trim(),
    valor: lerValor(valorCtl.text)!,
    usarReserva: usarReserva,
  );
  if (context.mounted) avisoComDesfazer(context, s, 'Emergência registada');
}

// ───────────────────────── Confirmar o dia ─────────────────────────

/// "Confirmaste os gastos de hoje?"
Future<void> abrirConfirmarDia(BuildContext context) async {
  final s = context.read<AppState>();
  final r = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (c) {
      final cs = Theme.of(c).colorScheme;
      final total = s.gastosHoje.fold(0, (a, g) => a + g.valor);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _cabecalhoFolha(
                c,
                'Confirmar o dia',
                s.gastosHoje.isEmpty
                    ? 'Hoje não registaste gastos. Está certo?'
                    : 'Hoje registaste ${plural(s.gastosHoje.length, 'gasto', 'gastos')} (${mt(total, forcar: true)}). Falta alguma coisa?',
              ),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * 0.4),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final g in s.gastosHoje)
                      LinhaMovimento.gasto(g, s.catPorId[g.categoriaId], comData: false),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(c, 'adicionar'),
                icon: const Icon(PhosphorIconsRegular.plus),
                label: const Text('Adicionar gasto em falta'),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () => Navigator.pop(c, 'confirmar'),
                icon: const Icon(PhosphorIconsRegular.check),
                label: Text(s.hojeConfirmado ? 'Já confirmado' : 'Sim, está tudo'),
              ),
              const SizedBox(height: 4),
              Text(
                'Ao confirmar, o lembrete de hoje é cancelado.',
                textAlign: TextAlign.center,
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    },
  );
  if (!context.mounted) return;
  if (r == 'adicionar') {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const GastoFormScreen()));
  } else if (r == 'confirmar') {
    await s.confirmarDia();
    if (context.mounted) snack(context, 'Dia confirmado. Bom trabalho.');
  }
}
