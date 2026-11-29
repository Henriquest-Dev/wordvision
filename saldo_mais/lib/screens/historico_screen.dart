// Histórico (4.10): gastos e entradas agrupados por dia, com filtros e pesquisa.
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../widgets/comuns.dart';
import 'entradas_screen.dart';
import 'gasto_form_screen.dart';

class _Item {
  final DateTime data;
  final Gasto? gasto;
  final Entrada? entrada;
  _Item.g(Gasto g) : data = g.dataHora, gasto = g, entrada = null;
  _Item.e(Entrada e) : data = e.data, entrada = e, gasto = null;
  int get valor => gasto?.valor ?? entrada!.valor;
  String get texto => (gasto?.descricao ?? entrada!.descricao).toLowerCase();
}

class HistoricoScreen extends StatefulWidget {
  const HistoricoScreen({super.key});

  @override
  State<HistoricoScreen> createState() => _HistoricoScreenState();
}

class _HistoricoScreenState extends State<HistoricoScreen> {
  int? mesId; // null = todos
  int? categoriaId;
  String tipo = 'todos'; // todos | gasto | entrada
  String? motivo;
  int? min;
  int? max;
  String pesquisa = '';
  bool iniciado = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!iniciado) {
      mesId = context.read<AppState>().mes.id;
      iniciado = true;
    }
  }

  Future<(List<_Item>, List<Mes>)> _carregar(AppState s) async {
    final meses = await s.repo.meses();
    final gastos = mesId == null ? await s.repo.todosGastos() : await s.repo.gastosDoMes(mesId!);
    final entradas = mesId == null
        ? await s.repo.todasEntradas()
        : await s.repo.entradasDoMes(mesId!);
    final itens =
        <_Item>[
            if (tipo != 'entrada')
              for (final g in gastos)
                if ((categoriaId == null || g.categoriaId == categoriaId) &&
                    (motivo == null || g.motivo == motivo))
                  _Item.g(g),
            if (tipo != 'gasto' && categoriaId == null && motivo == null)
              for (final e in entradas) _Item.e(e),
          ].where((i) {
            if (min != null && i.valor < min!) return false;
            if (max != null && i.valor > max!) return false;
            if (pesquisa.isNotEmpty) {
              final cat = i.gasto != null ? (s.catPorId[i.gasto!.categoriaId]?.nome ?? '') : '';
              if (!i.texto.contains(pesquisa) && !cat.toLowerCase().contains(pesquisa)) {
                return false;
              }
            }
            return true;
          }).toList()
          ..sort((a, b) => b.data.compareTo(a.data));
    return (itens, meses);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico'),
        actions: [
          IconButton(
            tooltip: 'Filtros',
            icon: Badge(
              isLabelVisible: categoriaId != null || motivo != null || min != null || max != null,
              child: const Icon(PhosphorIconsRegular.funnelSimple),
            ),
            onPressed: () => _filtros(context, s),
          ),
        ],
      ),
      body: FutureBuilder<(List<_Item>, List<Mes>)>(
        future: _carregar(s),
        builder: (context, snap) {
          final itens = snap.data?.$1 ?? const <_Item>[];
          final meses = snap.data?.$2 ?? const <Mes>[];
          // Agrupar por dia.
          final grupos = <String, List<_Item>>{};
          for (final i in itens) {
            grupos.putIfAbsent(chaveData(i.data), () => []).add(i);
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
            children: [
              TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(PhosphorIconsRegular.magnifyingGlass),
                  hintText: 'Pesquisar descrição',
                ),
                onChanged: (v) => setState(() => pesquisa = v.trim().toLowerCase()),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final m in meses)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          selected: mesId == m.id,
                          onSelected: (_) => setState(() => mesId = m.id),
                          label: Text(
                            '${nomeMesCurto(m.inicio.add(const Duration(days: 15)).month)} ${m.inicio.add(const Duration(days: 15)).year}${m.fechado ? '' : ' (atual)'}',
                          ),
                        ),
                      ),
                    ChoiceChip(
                      selected: mesId == null,
                      onSelected: (_) => setState(() => mesId = null),
                      label: const Text('Tudo'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              PilulaSegmentos<String>(
                opcoes: const [('todos', 'Tudo'), ('gasto', 'Gastos'), ('entrada', 'Entradas')],
                selecionado: tipo,
                onChanged: (v) => setState(() => tipo = v),
              ),
              const SizedBox(height: 8),
              if (snap.connectionState != ConnectionState.done && snap.data == null)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (snap.data != null && itens.isEmpty)
                const EstadoVazio(
                  PhosphorIconsRegular.magnifyingGlassMinus,
                  'Nada encontrado com estes filtros.',
                ),
              for (final e in grupos.entries) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                  child: Row(
                    children: [
                      Text(
                        diaRelativo(lerChaveData(e.key), s.hoje),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      Text(
                        'Gasto: ${mt(e.value.where((i) => i.gasto != null).fold(0, (a, i) => a + i.valor))}',
                        style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                Cartao(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Column(
                    children: [
                      for (final i in e.value)
                        if (i.gasto != null)
                          LinhaMovimento.gasto(
                            i.gasto!,
                            s.catPorId[i.gasto!.categoriaId],
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => GastoFormScreen(gasto: i.gasto)),
                            ),
                          )
                        else
                          LinhaMovimento(
                            icon: PhosphorIconsRegular.arrowDownLeft,
                            cor: Cores.verde,
                            titulo: i.entrada!.descricao.isEmpty ? 'Entrada' : i.entrada!.descricao,
                            subtitulo: 'Entrada · ${hora(i.entrada!.data)}',
                            valor: i.valor,
                            entrada: true,
                            onTap: () => editarEntrada(context, s, i.entrada!),
                          ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _filtros(BuildContext context, AppState s) async {
    final minCtl = TextEditingController(text: min?.toString() ?? '');
    final maxCtl = TextEditingController(text: max?.toString() ?? '');
    var cat = categoriaId;
    var mot = motivo;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(c).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Filtros', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                const Text('Categoria', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      selected: cat == null,
                      onSelected: (_) => set(() => cat = null),
                      label: const Text('Todas'),
                    ),
                    for (final k in s.categorias)
                      ChoiceChip(
                        selected: cat == k.id,
                        onSelected: (_) => set(() => cat = k.id),
                        label: Text(k.nome),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text('Motivo (internet)', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      selected: mot == null,
                      onSelected: (_) => set(() => mot = null),
                      label: const Text('Todos'),
                    ),
                    ChoiceChip(
                      selected: mot == 'trabalho',
                      onSelected: (_) => set(() => mot = 'trabalho'),
                      label: const Text('Trabalho'),
                    ),
                    ChoiceChip(
                      selected: mot == 'lazer',
                      onSelected: (_) => set(() => mot = 'lazer'),
                      label: const Text('Lazer'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: CampoValor(controller: minCtl, rotulo: 'Mínimo'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CampoValor(controller: maxCtl, rotulo: 'Máximo'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() {
                            categoriaId = null;
                            motivo = null;
                            min = null;
                            max = null;
                          });
                          Navigator.pop(c);
                        },
                        child: const Text('Limpar'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          setState(() {
                            categoriaId = cat;
                            motivo = mot;
                            min = lerValor(minCtl.text);
                            max = lerValor(maxCtl.text);
                          });
                          Navigator.pop(c);
                        },
                        child: const Text('Aplicar'),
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
}
