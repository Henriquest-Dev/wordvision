// Questionário inicial (longo): recolhe tudo o que o utilizador recebe e gasta,
// para o Saldo+ montar categorias, limites, pagamentos, reserva e metas.
// Pode ser refeito mais tarde em Perfil › Refazer o questionário.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../services/calculo.dart';
import '../services/notificacoes.dart';
import '../theme/app_theme.dart';
import '../theme/phosphor.dart';
import '../utils/formato.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';

/// Linha editável (nome + valor) usada em várias perguntas.
class _Item {
  final TextEditingController nome;
  final TextEditingController valor;
  bool prioritario;
  DateTime? data;
  _Item([String n = '', String v = '', this.prioritario = true])
    : nome = TextEditingController(text: n),
      valor = TextEditingController(text: v);
  int get v => lerValor(valor.text) ?? 0;
  bool get valido => nome.text.trim().isNotEmpty && v > 0;
}

/// Gastos variáveis perguntados um a um (nome, ícone, categoria de sistema/nome).
const _outros = [
  ('Saídas e lazer', 'lazer', PhosphorIconsRegular.gameController),
  ('Roupa e compras', 'roupa', PhosphorIconsRegular.tShirt),
  ('Escola e material', 'escola', PhosphorIconsRegular.graduationCap),
  ('Saúde e farmácia', 'saude', PhosphorIconsRegular.firstAidKit),
  ('Telefone e saldo', 'telefone', PhosphorIconsRegular.deviceMobile),
  ('Cuidados pessoais', 'cabelo', PhosphorIconsRegular.scissors),
  ('Família e ajudas', 'presente', PhosphorIconsRegular.gift),
  ('Outros', 'outros', PhosphorIconsRegular.squaresFour),
];

class QuestionarioScreen extends StatefulWidget {
  final VoidCallback aoTerminar;

  /// Aberto a partir do Perfil (mostra "fechar" em vez de "Saltar").
  final bool doPerfil;
  const QuestionarioScreen({super.key, required this.aoTerminar, this.doPerfil = false});

  @override
  State<QuestionarioScreen> createState() => _QuestionarioScreenState();
}

class _QuestionarioScreenState extends State<QuestionarioScreen> {
  final pagina = PageController();
  int passo = 0;
  bool resumo = false;
  late final bool primeiraVez;

  // Respostas
  final nomeCtl = TextEditingController();
  final agoraCtl = TextEditingController();
  final salarioCtl = TextEditingController();
  final diaCtl = TextEditingController();
  bool temExtra = false;
  final extraCtl = TextEditingController();
  final extraDescCtl = TextEditingController();
  final fixas = <_Item>[];
  Set<int> dias = {1, 2, 3, 4, 5};
  final transpCtl = TextEditingController();
  int diasComidaFora = 3;
  final comidaCtl = TextEditingController();
  int pacotesDia = 1;
  final pacoteCtl = TextEditingController();
  final netMesCtl = TextEditingController();
  final outrosCtl = {for (final o in _outros) o.$2: TextEditingController()};
  final dividas = <_Item>[];
  final reservaJaCtl = TextEditingController();
  final reservaMetaCtl = TextEditingController();
  String modoReserva = 'pct';
  final reservaPctCtl = TextEditingController();
  final reservaValorCtl = TextEditingController();
  final metas = <_Item>[];
  TimeOfDay horaNoite = const TimeOfDay(hour: 21, minute: 0);
  TimeOfDay horaManha = const TimeOfDay(hour: 6, minute: 30);

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>();
    final c = s.config;
    primeiraVez = !c.onboardingFeito;
    nomeCtl.text = c.nome;
    agoraCtl.text = primeiraVez ? '' : '${s.saldoAtual < 0 ? 0 : s.saldoAtual}';
    salarioCtl.text = '${c.salario}';
    diaCtl.text = '${c.diaSalario}';
    temExtra = c.inteiro('extra_medio') > 0;
    extraCtl.text = c.inteiro('extra_medio') > 0 ? '${c.inteiro('extra_medio')}' : '';
    extraDescCtl.text = c.texto('extra_desc');
    dias = c.diasAulas;
    transpCtl.text = '${s.catTransporte?.limiteDiario ?? c.transporteDia}';
    comidaCtl.text =
        '${c.inteiro('comida_valor_dia') > 0 ? c.inteiro('comida_valor_dia') : c.comidaDia}';
    diasComidaFora = c.inteiro('comida_dias_semana') > 0
        ? c.inteiro('comida_dias_semana')
        : dias.length;
    pacotesDia = c.internetDiaPacotes;
    pacoteCtl.text = '${c.internetDiaValor}';
    netMesCtl.text = '${s.limiteNetMes}';
    for (final o in _outros) {
      final cat = s.categorias.where((k) => k.icone == o.$2 && k.sistema == null).firstOrNull;
      if (cat != null && cat.limiteMensal > 0) outrosCtl[o.$2]!.text = '${cat.limiteMensal}';
    }
    reservaMetaCtl.text = '${c.inteiro('reserva_meta')}';
    modoReserva = c.texto('reserva_modo');
    reservaPctCtl.text = '${c.inteiro('reserva_pct')}';
    reservaValorCtl.text = '${c.inteiro('reserva_valor')}';
    final (hn, mn) = c.horaDe('hora_noite');
    final (hm, mm) = c.horaDe('hora_manha');
    horaNoite = TimeOfDay(hour: hn, minute: mn);
    horaManha = TimeOfDay(hour: hm, minute: mm);
    // Despesas fixas atuais (ou a sugestão inicial).
    s.repo.despesasFixas().then((l) {
      if (!mounted) return;
      setState(() {
        if (l.isEmpty && primeiraVez) {
          fixas.add(_Item('Casa (água, gás, energia)', '1000'));
        }
        for (final d in l) {
          fixas.add(_Item(d.nome, '${d.valor}', d.prioritario));
        }
      });
    });
  }

  // ───────────────────────── Cálculos para o resumo ─────────────────────────

  int get _salario => lerValor(salarioCtl.text) ?? 0;
  int get _extra => temExtra ? (lerValor(extraCtl.text) ?? 0) : 0;
  int get _fixas => fixas.where((f) => f.valido).fold(0, (a, f) => a + f.v);
  int get _diasMes => (dias.length * 30 / 7).round();
  int get _transporte => (lerValor(transpCtl.text) ?? 0) * _diasMes;
  int get _comida => ((lerValor(comidaCtl.text) ?? 0) * diasComidaFora * 30 / 7).round();
  int get _internet => lerValor(netMesCtl.text) ?? 0;
  int get _outrosTotal => outrosCtl.values.fold(0, (a, c) => a + (lerValor(c.text) ?? 0));
  int get _reserva => modoReserva == 'valor'
      ? (lerValor(reservaValorCtl.text) ?? 0)
      : (_salario * (lerValor(reservaPctCtl.text) ?? 0) / 100).round();
  int get _metasMes {
    var t = 0;
    for (final m in metas.where((m) => m.valido)) {
      if (m.data == null) continue;
      final meses = (m.data!.difference(DateTime.now()).inDays / 30).ceil();
      t += meses <= 0 ? m.v : (m.v / meses).ceil();
    }
    return t;
  }

  int get _sobra =>
      _salario +
      _extra -
      _fixas -
      _transporte -
      _comida -
      _internet -
      _outrosTotal -
      _reserva -
      _metasMes;

  // ───────────────────────── Navegação ─────────────────────────

  static const _total = 13;

  void _ir(int p) {
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    setState(() => passo = p);
    pagina.animateToPage(
      p,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _concluir() async {
    final s = context.read<AppState>();
    final repo = s.repo;
    final dia = (lerValor(diaCtl.text) ?? 30).clamp(1, 31);
    final transp = lerValor(transpCtl.text) ?? 0;
    final comidaValor = lerValor(comidaCtl.text) ?? 0;
    // Limite de comida por dia de aulas, tendo em conta os dias em que come fora.
    final comidaDia = dias.isEmpty ? 0 : (comidaValor * diasComidaFora / dias.length).round();
    final pacote = lerValor(pacoteCtl.text) ?? 0;

    await repo.gravarConfig({
      'nome': nomeCtl.text.trim(),
      'salario': '$_salario',
      'dia_salario': '$dia',
      'extra_medio': '$_extra',
      'extra_desc': extraDescCtl.text.trim(),
      'dias_aulas': (dias.toList()..sort()).join(','),
      'transporte_dia': '$transp',
      'comida_dia': '$comidaDia',
      'comida_valor_dia': '$comidaValor',
      'comida_dias_semana': '$diasComidaFora',
      'internet_dia_pacotes': '$pacotesDia',
      'internet_dia_valor': '${pacote * pacotesDia}',
      'internet_mes': '$_internet',
      'reserva_modo': modoReserva,
      'reserva_pct': '${(lerValor(reservaPctCtl.text) ?? 10).clamp(0, 100)}',
      'reserva_valor': '${lerValor(reservaValorCtl.text) ?? 0}',
      'reserva_meta': '${lerValor(reservaMetaCtl.text) ?? 0}',
      'hora_noite': _fmtHora(horaNoite),
      'hora_manha': _fmtHora(horaManha),
      'notif_noite': '1',
      'notif_manha': '1',
    });

    // Categorias de sistema e estimativas dos outros gastos.
    final cats = await repo.categorias();
    for (final c in cats) {
      if (c.sistema == Sistema.transporte) {
        await repo.atualizarCategoria(c.copyWith(limiteDiario: transp));
      }
      if (c.sistema == Sistema.comida) {
        await repo.atualizarCategoria(c.copyWith(limiteDiario: comidaDia));
      }
      if (c.sistema == Sistema.internet) {
        await repo.atualizarCategoria(
          c.copyWith(limiteDiario: pacote * pacotesDia, limiteMensal: _internet),
        );
      }
    }
    for (final o in _outros) {
      final v = lerValor(outrosCtl[o.$2]!.text) ?? 0;
      final existente = cats.where((k) => k.icone == o.$2 && k.sistema == null).firstOrNull;
      if (existente != null) {
        await repo.atualizarCategoria(existente.copyWith(limiteMensal: v, ativa: true, nome: o.$1));
      } else if (v > 0) {
        await repo.inserirCategoria(
          Categoria(
            nome: o.$1,
            icone: o.$2,
            cor: Cores.roxo.toARGB32(),
            tipo: TipoCategoria.variavel,
            limiteMensal: v,
          ),
        );
      }
    }

    // Despesas fixas mensais (substitui a lista).
    final casa = (await repo.categoriaSistema(Sistema.casa))!;
    for (final d in await repo.despesasFixas()) {
      await repo.apagarDespesaFixa(d.id!);
    }
    for (final f in fixas.where((f) => f.valido)) {
      await repo.inserirDespesaFixa(
        DespesaFixa(
          nome: f.nome.text.trim(),
          valor: f.v,
          categoriaId: casa.id!,
          prioritario: f.prioritario,
        ),
      );
    }

    if (primeiraVez) {
      // O mês atual começa no último dia de salário e com o dinheiro que tens agora.
      final inicio = ultimoSalario(s.agora, dia);
      await repo.db.update('mes', {
        'inicio': chaveData(inicio),
        'ano': inicio.year,
        'mes': inicio.month,
        'saldo_inicial': lerValor(agoraCtl.text) ?? 0,
      }, where: 'fechado = 0');
      // Reserva que já existia antes do app (não sai do saldo deste mês).
      final ja = lerValor(reservaJaCtl.text) ?? 0;
      if (ja > 0) {
        await repo.db.insert('movimento_reserva', {
          'mes_id': null,
          'valor': ja,
          'data': DateTime.now().toIso8601String(),
          'motivo': 'Reserva que já tinhas',
        });
      }
    }
    await s.carregar();
    if (!primeiraVez) {
      final agora = lerValor(agoraCtl.text);
      if (agora != null && agora != s.saldoAtual) await s.ajustarSaldo(agora, nota: 'Questionário');
    }
    for (final d in dividas.where((d) => d.valido)) {
      await s.adicionarPagamento(
        nome: d.nome.text.trim(),
        valor: d.v,
        prioritario: d.prioritario,
        data: d.data,
      );
    }
    for (final m in metas.where((m) => m.valido)) {
      await s.guardarMeta(Meta(nome: m.nome.text.trim(), valorAlvo: m.v, dataAlvo: m.data));
    }
    await Notificacoes.pedirPermissao();
    setState(() => resumo = true);
  }

  Future<void> _comecar() async {
    final s = context.read<AppState>();
    await s.gravarConfig({'onboarding_feito': '1', 'questionario_feito': '1'});
    widget.aoTerminar();
  }

  Future<void> _saltar() async {
    final s = context.read<AppState>();
    await s.gravarConfig({'onboarding_feito': '1', 'questionario_feito': '1'});
    widget.aoTerminar();
  }

  String _fmtHora(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  // ───────────────────────── Interface ─────────────────────────

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (resumo) return _ecraResumo(context);
    final passos = _passos(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(kGutter, 10, 8, 0),
              child: Row(
                children: [
                  if (passo > 0)
                    IconButton(
                      onPressed: () => _ir(passo - 1),
                      icon: const Icon(PhosphorIconsRegular.arrowLeft),
                    ),
                  Text(
                    'Pergunta ${passo + 1} de $_total',
                    style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w500),
                  ),
                  const Spacer(),
                  if (!widget.doPerfil)
                    TextButton(onPressed: _saltar, child: const Text('Saltar'))
                  else
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(PhosphorIconsRegular.x),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: kGutter),
              child: BarraProgresso((passo + 1) / _total, Cores.roxo, altura: 4),
            ),
            Expanded(
              child: PageView(
                controller: pagina,
                physics: const NeverScrollableScrollPhysics(),
                children: passos,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(kGutter, 8, kGutter, 16),
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                onPressed: passo < _total - 1 ? () => _ir(passo + 1) : _concluir,
                child: Text(passo < _total - 1 ? 'Continuar' : 'Ver o meu plano'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _p(IconData icone, String titulo, String texto, List<Widget> filhos) {
    final cs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(kGutter, 28, kGutter, 20),
      children: [
        Surgir(
          child: Align(
            alignment: Alignment.centerLeft,
            child: CirculoIcone(icone, tamanho: 60, fundo: Cores.lilas, cor: Cores.roxo),
          ),
        ),
        const SizedBox(height: 20),
        Surgir(indice: 1, child: Text(titulo, style: Theme.of(context).textTheme.headlineSmall)),
        const SizedBox(height: 8),
        Surgir(
          indice: 2,
          child: Text(
            texto,
            style: TextStyle(fontSize: 15, color: cs.onSurfaceVariant, height: 1.45),
          ),
        ),
        const SizedBox(height: 22),
        for (var i = 0; i < filhos.length; i++) Surgir(indice: i + 3, child: filhos[i]),
      ],
    );
  }

  Widget _contador(String rotulo, int valor, ValueChanged<int> mudar, {int min = 0, int max = 7}) {
    return Cartao(
      raio: 16,
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(rotulo, style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
          IconButton(
            onPressed: valor <= min ? null : () => mudar(valor - 1),
            icon: const Icon(PhosphorIconsRegular.minus),
          ),
          SizedBox(
            width: 30,
            child: Text(
              '$valor',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            onPressed: valor >= max ? null : () => mudar(valor + 1),
            icon: const Icon(PhosphorIconsRegular.plus),
          ),
        ],
      ),
    );
  }

  Widget _listaItens(
    List<_Item> itens,
    String rotuloNovo, {
    bool comData = false,
    bool comPrioridade = true,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final f in itens)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Cartao(
              raio: 18,
              padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: f.nome,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(labelText: 'Nome', fillColor: cs.surface),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: f.valor,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: InputDecoration(labelText: 'MT', fillColor: cs.surface),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      IconButton(
                        onPressed: () => setState(() => itens.remove(f)),
                        icon: const Icon(PhosphorIconsRegular.trash, size: 20),
                      ),
                    ],
                  ),
                  if (comPrioridade || comData) const SizedBox(height: 8),
                  if (comPrioridade || comData)
                    Row(
                      children: [
                        if (comPrioridade)
                          ChoiceChip(
                            selected: f.prioritario,
                            onSelected: (_) => setState(() => f.prioritario = !f.prioritario),
                            label: Text(f.prioritario ? 'Prioritário' : 'Pode esperar'),
                          ),
                        const SizedBox(width: 8),
                        if (comData)
                          ActionChip(
                            avatar: const Icon(PhosphorIconsRegular.calendarBlank, size: 16),
                            label: Text(f.data == null ? 'Data' : dataNumerica(f.data!)),
                            onPressed: () async {
                              final d = await showDatePicker(
                                context: context,
                                initialDate: f.data ?? DateTime.now().add(const Duration(days: 30)),
                                firstDate: DateTime.now().subtract(const Duration(days: 30)),
                                lastDate: DateTime.now().add(const Duration(days: 3650)),
                              );
                              if (d != null) setState(() => f.data = d);
                            },
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        OutlinedButton.icon(
          onPressed: () => setState(() => itens.add(_Item())),
          icon: const Icon(PhosphorIconsRegular.plus),
          label: Text(rotuloNovo),
        ),
      ],
    );
  }

  List<Widget> _passos(BuildContext context) => [
    // 1
    _p(
      PhosphorIconsRegular.handWaving,
      'Bem-vindo ao Saldo+',
      'Vou fazer-te algumas perguntas sobre o que recebes e o que gastas. Quanto mais respondes, melhor fica o teu plano. Como te chamas?',
      [
        TextField(
          controller: nomeCtl,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'O teu nome'),
        ),
      ],
    ),
    // 2
    _p(
      PhosphorIconsRegular.wallet,
      'Quanto tens agora?',
      'O dinheiro que tens disponível neste momento para usar (carteira, M-Pesa, e-Mola, conta), incluindo valores de outros negócios.',
      [
        CampoValor(controller: agoraCtl, rotulo: 'Disponível agora', grande: true),
        const SizedBox(height: 10),
        Text(
          'Podes atualizar este valor quando quiseres no botão + do cartão de saldo.',
          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 13),
        ),
      ],
    ),
    // 3
    _p(
      PhosphorIconsRegular.money,
      'O teu salário',
      'Quanto recebes por mês e em que dia. O mês no Saldo+ vai de um salário ao seguinte.',
      [
        CampoValor(controller: salarioCtl, rotulo: 'Salário mensal', grande: true),
        const SizedBox(height: 12),
        TextField(
          controller: diaCtl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(labelText: 'Dia do mês em que recebes (1–31)'),
        ),
      ],
    ),
    // 4
    _p(
      PhosphorIconsRegular.coins,
      'Outras entradas',
      'Recebes dinheiro de outras coisas (vendas, trabalhos extra, negócios)? Ajuda a prever o mês.',
      [
        PilulaSegmentos<bool>(
          opcoes: const [(false, 'Não'), (true, 'Sim')],
          selecionado: temExtra,
          onChanged: (v) => setState(() => temExtra = v),
        ),
        if (temExtra) ...[
          const SizedBox(height: 14),
          TextField(
            controller: extraDescCtl,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'De quê? (ex.: venda de websites)'),
          ),
          const SizedBox(height: 12),
          CampoValor(controller: extraCtl, rotulo: 'Em média, quanto por mês'),
        ],
      ],
    ),
    // 5
    _p(
      PhosphorIconsRegular.house,
      'Contas fixas do mês',
      'O que pagas todos os meses: casa (água, gás, energia), renda, propinas, mensalidades… Marca o que é prioritário.',
      [_listaItens(fixas, 'Adicionar conta fixa')],
    ),
    // 6
    _p(
      PhosphorIconsRegular.bus,
      'Transporte',
      'Em que dias vais às aulas ou ao trabalho, e quanto gastas em transporte nesses dias (ida e volta)?',
      [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var d = 1; d <= 7; d++)
              FilterChip(
                selected: dias.contains(d),
                label: Text(diasSemanaCurtos[d - 1]),
                onSelected: (v) => setState(() => v ? dias.add(d) : dias.remove(d)),
              ),
          ],
        ),
        const SizedBox(height: 16),
        CampoValor(controller: transpCtl, rotulo: 'Transporte por dia'),
      ],
    ),
    // 7
    _p(
      PhosphorIconsRegular.forkKnife,
      'Comida fora de casa',
      'Em quantos dias por semana comes fora (lanche, almoço, pão…) e quanto gastas nesses dias?',
      [
        _contador('Dias por semana', diasComidaFora, (v) => setState(() => diasComidaFora = v)),
        const SizedBox(height: 12),
        CampoValor(controller: comidaCtl, rotulo: 'Quanto por dia'),
      ],
    ),
    // 8
    _p(
      PhosphorIconsRegular.wifiHigh,
      'Internet',
      'Quantos pacotes compras por dia e quanto custa cada um? Define também o máximo que queres gastar por mês.',
      [
        _contador(
          'Pacotes por dia',
          pacotesDia,
          (v) => setState(() => pacotesDia = v),
          min: 1,
          max: 10,
        ),
        const SizedBox(height: 12),
        CampoValor(controller: pacoteCtl, rotulo: 'Preço de cada pacote'),
        const SizedBox(height: 12),
        CampoValor(controller: netMesCtl, rotulo: 'Máximo por mês'),
      ],
    ),
    // 9
    _p(
      PhosphorIconsRegular.shoppingBag,
      'Outros gastos do mês',
      'Quanto gastas, em média, por mês em cada uma destas coisas? Deixa em branco o que não se aplica.',
      [
        for (final o in _outros)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                CirculoIcone(o.$3, tamanho: 44, fundo: corCinza(context)),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: outrosCtl[o.$2],
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(labelText: o.$1, suffixText: 'MT'),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
    // 10
    _p(
      PhosphorIconsRegular.calendarCheck,
      'Dívidas e pagamentos pendentes',
      'Tens algo para pagar em breve (dívida, compra combinada, recarga, propina atrasada)? Ficam nos teus pagamentos previstos.',
      [_listaItens(dividas, 'Adicionar pagamento', comData: true)],
    ),
    // 11
    _p(
      PhosphorIconsRegular.piggyBank,
      'Reserva de emergência',
      'Uma reserva protege-te quando algo corre mal (saúde, família, transporte). Quanto já tens e quanto queres separar em cada salário?',
      [
        if (primeiraVez) ...[
          CampoValor(controller: reservaJaCtl, rotulo: 'Já tenho guardado (opcional)'),
          const SizedBox(height: 12),
        ],
        CampoValor(controller: reservaMetaCtl, rotulo: 'Quero chegar a'),
        const SizedBox(height: 14),
        PilulaSegmentos<String>(
          opcoes: const [('pct', 'Percentagem'), ('valor', 'Valor fixo')],
          selecionado: modoReserva,
          onChanged: (v) => setState(() => modoReserva = v),
        ),
        const SizedBox(height: 12),
        if (modoReserva == 'pct')
          TextField(
            controller: reservaPctCtl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Percentagem de cada salário',
              suffixText: '% = ${mt(_reserva, forcar: true)}',
            ),
          )
        else
          CampoValor(controller: reservaValorCtl, rotulo: 'Valor em cada salário'),
      ],
    ),
    // 12
    _p(
      PhosphorIconsRegular.flag,
      'Metas',
      'Para que queres poupar? (roupa, portátil, viagem…) Com uma data, o Saldo+ diz-te quanto guardar por mês.',
      [_listaItens(metas, 'Adicionar meta', comData: true, comPrioridade: false)],
    ),
    // 13
    _p(
      PhosphorIconsRegular.bell,
      'Lembretes',
      'Todos os dias, à noite, o Saldo+ pergunta se confirmaste os gastos do dia. De manhã diz quanto podes gastar.',
      [
        Cartao(
          raio: 16,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          onTap: () async {
            final t = await showTimePicker(context: context, initialTime: horaNoite);
            if (t != null) setState(() => horaNoite = t);
          },
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(PhosphorIconsRegular.moon),
            title: const Text('Confirmar o dia'),
            trailing: Text(
              _fmtHora(horaNoite),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Cartao(
          raio: 16,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          onTap: () async {
            final t = await showTimePicker(context: context, initialTime: horaManha);
            if (t != null) setState(() => horaManha = t);
          },
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(PhosphorIconsRegular.sun),
            title: const Text('Quanto podes gastar hoje'),
            trailing: Text(
              _fmtHora(horaManha),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    ),
  ];

  Widget _ecraResumo(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final linhas = [
      (PhosphorIconsRegular.money, 'Salário', _salario, true),
      if (_extra > 0) (PhosphorIconsRegular.coins, 'Outras entradas (média)', _extra, true),
      (PhosphorIconsRegular.house, 'Contas fixas', _fixas, false),
      (PhosphorIconsRegular.bus, 'Transporte ($_diasMes dias)', _transporte, false),
      (PhosphorIconsRegular.forkKnife, 'Comida fora', _comida, false),
      (PhosphorIconsRegular.wifiHigh, 'Internet (máximo)', _internet, false),
      (PhosphorIconsRegular.shoppingBag, 'Outros gastos', _outrosTotal, false),
      (PhosphorIconsRegular.piggyBank, 'Reserva de emergência', _reserva, false),
      if (_metasMes > 0) (PhosphorIconsRegular.flag, 'Metas', _metasMes, false),
    ];
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(kGutter, 24, kGutter, 24),
          children: [
            Surgir(child: Text('O teu plano, ${nomeCtl.text.trim()}', style: t.headlineMedium)),
            const SizedBox(height: 6),
            Surgir(
              indice: 1,
              child: Text(
                'Com base nas tuas respostas, este é o teu mês típico.',
                style: TextStyle(color: cs.onSurfaceVariant),
              ),
            ),
            const SizedBox(height: 18),
            Surgir(
              indice: 2,
              child: Cartao(
                gradiente: eEscuro(context) ? null : Cores.gradienteSaldo,
                raio: 26,
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sobra livre por mês', style: TextStyle(color: cs.onSurfaceVariant)),
                    const SizedBox(height: 4),
                    NumeroAnimado(
                      _sobra,
                      estilo: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: _sobra < 0 ? Cores.vermelho : null,
                      ),
                    ),
                    if (_sobra < 0)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'Os teus gastos estimados passam o que recebes. Revê os limites ou as metas.',
                          style: TextStyle(color: Cores.vermelho, fontSize: 13),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < linhas.length; i++)
              Surgir(
                indice: i + 3,
                child: LinhaMovimento(
                  icon: linhas[i].$1,
                  titulo: linhas[i].$2,
                  subtitulo: linhas[i].$4 ? 'Entrada' : 'Por mês',
                  valor: linhas[i].$3,
                  entrada: linhas[i].$4,
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              onPressed: _comecar,
              child: const Text('Começar'),
            ),
          ],
        ),
      ),
    );
  }
}
