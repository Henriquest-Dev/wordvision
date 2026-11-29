// Entradas de dinheiro (4.4): salário (com "Separar para mim" obrigatório),
// dinheiro extra com destino, e histórico de entradas do mês.
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../utils/icones.dart';
import '../widgets/comuns.dart';
import '../widgets/registo.dart';
import 'fechar_mes_screen.dart';

/// Abre o fluxo de salário (fecha o mês primeiro, se o período terminou).
Future<void> abrirSalario(BuildContext context) async {
  final s = context.read<AppState>();
  if (s.periodoTerminou) {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const FecharMesScreen(depoisSalario: true)),
    );
    return;
  }
  if (s.salarioRegistado) {
    final ok = await confirmar(
      context,
      titulo: 'Salário já registado',
      texto: 'Já registaste um salário neste mês. Queres registar outro?',
      sim: 'Registar outro',
    );
    if (!ok || !context.mounted) return;
  }
  await Navigator.push(context, MaterialPageRoute(builder: (_) => const SalarioScreen()));
}

// ───────────────────────── Salário ─────────────────────────

class SalarioScreen extends StatefulWidget {
  const SalarioScreen({super.key});

  @override
  State<SalarioScreen> createState() => _SalarioScreenState();
}

class _SalarioScreenState extends State<SalarioScreen> {
  int passo = 0; // 0 valor · 1 fixas · 2 separar · 3 plano
  final valorCtl = TextEditingController();
  final reservaCtl = TextEditingController();
  final Map<int, TextEditingController> metaCtl = {};
  int salario = 0;

  @override
  void initState() {
    super.initState();
    valorCtl.text = '${context.read<AppState>().config.salario}';
  }

  @override
  void dispose() {
    valorCtl.dispose();
    reservaCtl.dispose();
    for (final c in metaCtl.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _confirmarSalario() async {
    final s = context.read<AppState>();
    final v = lerValor(valorCtl.text);
    if (v == null || v <= 0) {
      snack(context, 'Indica o valor do salário.');
      return;
    }
    salario = v;
    await s.receberSalario(v);
    // Sugestões do passo "Separar para mim".
    reservaCtl.text = '${s.config.reservaSugerida(v)}';
    for (final m in s.metas.where((m) => !m.concluida && m.falta > 0)) {
      metaCtl[m.id!] = TextEditingController(text: '${sugestaoMeta(m, s)}');
    }
    setState(() => passo = 1);
  }

  Future<void> _separar(bool naoConsegui) async {
    final s = context.read<AppState>();
    await s.separarParaMim(
      reserva: lerValor(reservaCtl.text) ?? 0,
      metasValores: {for (final e in metaCtl.entries) e.key: lerValor(e.value.text) ?? 0},
      naoConsegui: naoConsegui,
    );
    setState(() => passo = 3);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final titulos = ['Recebi salário', 'Despesas fixas', 'Separar para mim', 'Plano do mês'];
    return PopScope(
      // O passo "Separar para mim" é obrigatório depois de registar o salário.
      canPop: passo == 0 || passo == 3,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) snack(context, 'Conclui o passo "Separar para mim" primeiro.');
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(titulos[passo]),
          automaticallyImplyLeading: passo == 0 || passo == 3,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              _Passos(atual: passo),
              const SizedBox(height: 18),
              ...switch (passo) {
                0 => _passoValor(),
                1 => _passoFixas(s),
                2 => _passoSeparar(s),
                _ => [
                  PlanoMes(s: s),
                  const SizedBox(height: 20),
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                    onPressed: () async {
                      Navigator.pop(context);
                    },
                    child: const Text('Concluir'),
                  ),
                ],
              },
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _passoValor() => [
    const Text('Quanto recebeste?', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
    const SizedBox(height: 14),
    CampoValor(controller: valorCtl, grande: true, rotulo: 'Salário'),
    const SizedBox(height: 24),
    FilledButton(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
      onPressed: _confirmarSalario,
      child: const Text('Confirmar salário'),
    ),
  ];

  List<Widget> _passoFixas(AppState s) {
    final total = s.fixasMes.fold(0, (a, f) => a + f.valor);
    return [
      Text(
        'Separámos ${mt(total)} para as despesas fixas.',
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 6),
      Text(
        'Ficam marcadas "a pagar" até as pagares.',
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 16),
      Cartao(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(
          children: [
            if (s.fixasMes.isEmpty)
              const EstadoVazio('🧾', 'Não tens despesas fixas configuradas.'),
            for (final f in s.fixasMes)
              LinhaMovimento(
                icon: icone(s.catPorId[f.categoriaId]?.icone),
                cor: Color(s.catPorId[f.categoriaId]?.cor ?? Cores.roxo.toARGB32()),
                titulo: f.nome,
                subtitulo: f.paga ? 'Pago' : 'A pagar',
                valor: f.valor,
              ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
        onPressed: () => setState(() => passo = 2),
        child: const Text('Continuar'),
      ),
    ];
  }

  List<Widget> _passoSeparar(AppState s) {
    final metas = s.metas.where((m) => metaCtl.containsKey(m.id)).toList();
    return [
      Cartao(
        gradiente: const LinearGradient(colors: [Cores.lilas, Cores.lilasMedio]),
        child: Row(
          children: [
            const IconeCirculo(PhosphorIconsBold.piggyBank, Cores.roxo, solido: true),
            const SizedBox(width: 14),
            const Expanded(
              child: Text(
                'Paga-te primeiro: guarda antes de gastar.',
                style: TextStyle(
                  color: Cores.roxoProfundo,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      CampoValor(controller: reservaCtl, rotulo: 'Para a reserva (sugestão)'),
      for (final m in metas) ...[
        const SizedBox(height: 12),
        CampoValor(
          controller: metaCtl[m.id]!,
          rotulo: 'Meta: ${m.nome} (falta ${mt(m.falta, forcar: true)})',
        ),
      ],
      const SizedBox(height: 24),
      FilledButton.icon(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
        onPressed: () => _separar(false),
        icon: const Icon(PhosphorIconsBold.lock),
        label: const Text('Separar agora'),
      ),
      const SizedBox(height: 10),
      OutlinedButton(
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: () => _separar(true),
        child: const Text('Hoje não consigo'),
      ),
    ];
  }
}

/// Sugestão para uma meta: o que falta por semana × semanas até ao próximo salário.
int sugestaoMeta(Meta m, AppState s) {
  final semanal = m.porSemana(s.hoje);
  if (semanal == null) return 0;
  final semanas = (s.diasAteSalario / 7).ceil().clamp(1, 6);
  return (semanal * semanas).clamp(0, m.falta);
}

class _Passos extends StatelessWidget {
  final int atual;
  const _Passos({required this.atual});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (var i = 0; i < 4; i++)
          Expanded(
            child: Container(
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: i <= atual ? cs.primary : cs.primary.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
      ],
    );
  }
}

/// Resumo do plano do mês (usado no fim do salário e da configuração inicial).
class PlanoMes extends StatelessWidget {
  final AppState s;
  const PlanoMes({super.key, required this.s});

  @override
  Widget build(BuildContext context) {
    final transp = s.catTransporte?.limiteDiario ?? s.config.transporteDia;
    final comida = s.catComida?.limiteDiario ?? s.config.comidaDia;
    final dias = s.entradaCalc.diasAulasFuturos + (s.entradaCalc.eDiaDeAulas(s.hoje) ? 1 : 0);
    final fixas = s.fixasMes.fold(0, (a, f) => a + f.valor);
    final netMax = (s.limiteNetMes - s.netMesValor).clamp(0, s.limiteNetMes);
    final previstoT = transp * dias;
    final previstoC = comida * dias;
    final sobra = s.livre - previstoT - previstoC - netMax;
    final linhas = [
      (PhosphorIconsFill.house, 'Casa e fixas', fixas),
      (PhosphorIconsBold.piggyBank, 'Reserva', s.reservaMes),
      (PhosphorIconsBold.flag, 'Metas', s.metasMes),
      (PhosphorIconsBold.bus, 'Transporte previsto ($dias dias)', previstoT),
      (PhosphorIconsBold.forkKnife, 'Comida prevista', previstoC),
      (PhosphorIconsBold.wifiHigh, 'Internet (máximo)', netMax),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const Text('Sobra livre no mês', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 4),
              Text(
                mt(sobra),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Hoje podes gastar ${mt(s.dia.limite)}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Cartao(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              for (final l in linhas)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      IconeCirculo(l.$1, Cores.roxo, tamanho: 38),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(l.$2, style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      Text(mt(l.$3), style: const TextStyle(fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── Dinheiro extra ─────────────────────────

class ExtraScreen extends StatefulWidget {
  const ExtraScreen({super.key});

  @override
  State<ExtraScreen> createState() => _ExtraScreenState();
}

class _ExtraScreenState extends State<ExtraScreen> {
  final descCtl = TextEditingController();
  final valorCtl = TextEditingController();
  String destino = 'mes'; // reserva | meta | mes | dividir
  int? metaId;
  bool percentagem = true;
  final reservaCtl = TextEditingController(text: '50');
  final Map<int, TextEditingController> metaCtl = {};

  @override
  void dispose() {
    descCtl.dispose();
    valorCtl.dispose();
    reservaCtl.dispose();
    for (final c in metaCtl.values) {
      c.dispose();
    }
    super.dispose();
  }

  int _parte(TextEditingController c, int total) {
    final v = lerValor(c.text) ?? 0;
    return percentagem ? (total * v.clamp(0, 100) / 100).round() : v;
  }

  Future<void> _guardar() async {
    final s = context.read<AppState>();
    final valor = lerValor(valorCtl.text);
    if (valor == null || valor <= 0) {
      snack(context, 'Indica o valor recebido.');
      return;
    }
    final desc = descCtl.text.trim().isEmpty ? 'Dinheiro extra' : descCtl.text.trim();
    var reserva = 0;
    final metas = <int, int>{};
    switch (destino) {
      case 'reserva':
        reserva = valor;
      case 'meta':
        if (metaId == null) {
          snack(context, 'Escolhe a meta.');
          return;
        }
        metas[metaId!] = valor;
      case 'dividir':
        reserva = _parte(reservaCtl, valor);
        for (final e in metaCtl.entries) {
          metas[e.key] = _parte(e.value, valor);
        }
        final soma = reserva + metas.values.fold<int>(0, (a, b) => a + b);
        if (soma > valor) {
          snack(context, 'A divisão passa o valor recebido (${mt(soma, forcar: true)}).');
          return;
        }
    }
    await s.receberExtra(descricao: desc, valor: valor, paraReserva: reserva, paraMetas: metas);
    if (!mounted) return;
    await celebrarConquistas(context);
    if (mounted) {
      Navigator.pop(context);
      snack(context, 'Extra registado: ${mt(valor, forcar: true)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final metasAtivas = s.metas.where((m) => !m.concluida).toList();
    for (final m in metasAtivas) {
      metaCtl.putIfAbsent(m.id!, () => TextEditingController(text: '0'));
    }
    final total = lerValor(valorCtl.text) ?? 0;
    var livre = total;
    if (destino == 'dividir') {
      livre -= _parte(reservaCtl, total);
      for (final c in metaCtl.values) {
        livre -= _parte(c, total);
      }
    }
    final opcoes = [
      ('reserva', 'Guardar na reserva', PhosphorIconsBold.piggyBank),
      ('meta', 'Pôr numa meta', PhosphorIconsBold.flag),
      ('mes', 'Usar no mês', PhosphorIconsFill.wallet),
      ('dividir', 'Dividir', PhosphorIconsBold.arrowsSplit),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recebi dinheiro extra'),
        actions: [
          IconButton(
            tooltip: 'Entradas do mês',
            icon: const Icon(PhosphorIconsBold.clockCounterClockwise),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const EntradasMesScreen()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            TextField(
              controller: descCtl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Descrição (ex.: Website cliente X)'),
            ),
            const SizedBox(height: 12),
            CampoValor(controller: valorCtl, grande: true, onChanged: (_) => setState(() {})),
            const SizedBox(height: 22),
            const Text(
              'O que queres fazer com este dinheiro?',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 12),
            GridView.count(
              padding: EdgeInsets.zero,
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.9,
              children: [
                for (final o in opcoes)
                  _Opcao(
                    rotulo: o.$2,
                    icon: o.$3,
                    selecionada: destino == o.$1,
                    onTap: () => setState(() => destino = o.$1),
                  ),
              ],
            ),
            if (destino == 'meta') ...[
              const SizedBox(height: 16),
              if (metasAtivas.isEmpty)
                const Text('Ainda não tens metas ativas. Cria uma em Orçamento › Metas.'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in metasAtivas)
                    ChoiceChip(
                      selected: metaId == m.id,
                      onSelected: (_) => setState(() => metaId = m.id),
                      label: Text(m.nome),
                    ),
                ],
              ),
            ],
            if (destino == 'dividir') ...[
              const SizedBox(height: 16),
              PilulaSegmentos<bool>(
                opcoes: const [(true, 'Percentagem'), (false, 'Valores')],
                selecionado: percentagem,
                onChanged: (v) => setState(() => percentagem = v),
              ),
              const SizedBox(height: 14),
              _campoDivisao(reservaCtl, 'Reserva', total),
              for (final m in metasAtivas) _campoDivisao(metaCtl[m.id]!, 'Meta ${m.nome}', total),
              const SizedBox(height: 6),
              Text(
                'Fica livre para o mês: ${mt(livre, forcar: true)}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: livre < 0 ? Cores.vermelho : Cores.verde,
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              onPressed: _guardar,
              child: const Text('Registar entrada'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _campoDivisao(TextEditingController c, String rotulo, int total) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: c,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: rotulo,
        suffixText: percentagem ? '% = ${mt(_parte(c, total), forcar: true)}' : 'MT',
      ),
    ),
  );
}

class _Opcao extends StatelessWidget {
  final String rotulo;
  final IconData icon;
  final bool selecionada;
  final VoidCallback onTap;
  const _Opcao({
    required this.rotulo,
    required this.icon,
    required this.selecionada,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: selecionada ? cs.primary : cs.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(icon, color: selecionada ? cs.onPrimary : cs.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  rotulo,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selecionada ? cs.onPrimary : cs.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Histórico de entradas ─────────────────────────

class EntradasMesScreen extends StatelessWidget {
  const EntradasMesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final nomes = {
      TipoEntrada.salario: 'Salário',
      TipoEntrada.extra: 'Extra',
      TipoEntrada.reservaRetirada: 'Da reserva',
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Entradas do mês')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
        children: [
          Cartao(
            child: Row(
              children: [
                const IconeCirculo(PhosphorIconsBold.arrowDownLeft, Cores.verde, solido: true),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text('Total recebido', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
                Text(
                  mt(s.totalEntradas),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (s.mes.saldoInicial != 0)
            Cartao(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: LinhaMovimento(
                icon: PhosphorIconsBold.arrowBendUpRight,
                cor: Cores.roxoEscuro,
                titulo: 'Transitado do mês anterior',
                subtitulo: dataCurta(s.mes.inicio),
                valor: s.mes.saldoInicial,
                entrada: true,
              ),
            ),
          const SizedBox(height: 10),
          Cartao(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: s.entradasMes.isEmpty
                ? const EstadoVazio('💸', 'Ainda não há entradas este mês.')
                : Column(
                    children: [
                      for (final e in s.entradasMes)
                        LinhaMovimento(
                          icon: e.tipo == TipoEntrada.salario
                              ? PhosphorIconsBold.money
                              : e.tipo == TipoEntrada.extra
                              ? PhosphorIconsBold.coins
                              : PhosphorIconsBold.piggyBank,
                          cor: Cores.verde,
                          titulo: e.descricao.isEmpty ? nomes[e.tipo]! : e.descricao,
                          subtitulo: '${nomes[e.tipo]} · ${dataCurta(e.data)}',
                          valor: e.valor,
                          entrada: true,
                          onTap: () => editarEntrada(context, s, e),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Menu para alterar o valor ou apagar uma entrada.
Future<void> editarEntrada(BuildContext context, AppState s, Entrada e) async {
  {
    final acao = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(PhosphorIconsBold.pencilSimple),
              title: const Text('Alterar valor'),
              onTap: () => Navigator.pop(c, 'editar'),
            ),
            ListTile(
              leading: const Icon(PhosphorIconsBold.trash, color: Cores.vermelho),
              title: const Text('Apagar entrada'),
              onTap: () => Navigator.pop(c, 'apagar'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (acao == 'editar') {
      final v = await pedirValor(context, titulo: 'Valor da entrada', inicial: e.valor);
      if (v != null) {
        await s.atualizarEntrada(
          Entrada(
            id: e.id,
            mesId: e.mesId,
            tipo: e.tipo,
            descricao: e.descricao,
            valor: v,
            data: e.data,
          ),
        );
      }
    } else if (acao == 'apagar') {
      final ok = await confirmar(
        context,
        titulo: 'Apagar entrada?',
        texto: 'O saldo do mês será recalculado.',
        perigo: true,
        sim: 'Apagar',
      );
      if (ok) await s.apagarEntrada(e.id!);
    }
  }
}
