// Primeira abertura (secção 2): assistente em 6 passos + resumo do plano do mês.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../services/calculo.dart';
import '../services/notificacoes.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';
import 'bloqueio_screen.dart';
import 'entradas_screen.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback aoTerminar;
  const OnboardingScreen({super.key, required this.aoTerminar});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _FixaTmp {
  final TextEditingController nome;
  final TextEditingController valor;
  _FixaTmp(String n, String v)
    : nome = TextEditingController(text: n),
      valor = TextEditingController(text: v);
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final pagina = PageController();
  int passo = 0;
  bool resumo = false;

  final nomeCtl = TextEditingController();
  final salarioCtl = TextEditingController(text: '5000');
  final diaCtl = TextEditingController(text: '30');
  final saldoAgoraCtl = TextEditingController();
  final fixas = [_FixaTmp('Casa (água, gás, energia)', '1000')];
  Set<int> dias = {1, 2, 3, 4, 5};
  final transpCtl = TextEditingController(text: '60');
  final comidaCtl = TextEditingController(text: '45');
  int pacotesDia = 1;
  final netDiaCtl = TextEditingController(text: '25');
  final netMesCtl = TextEditingController(text: '500');
  String modoReserva = 'pct';
  final pctCtl = TextEditingController(text: '10');
  final reservaValorCtl = TextEditingController(text: '500');

  static const total = 6;

  void _ir(int p) {
    FocusScope.of(context).unfocus();
    setState(() => passo = p);
    pagina.animateToPage(p, duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
  }

  Future<void> _concluir() async {
    final s = context.read<AppState>();
    final dia = (lerValor(diaCtl.text) ?? 30).clamp(1, 31);
    await s.repo.gravarConfig({
      'nome': nomeCtl.text.trim(),
      'salario': '${lerValor(salarioCtl.text) ?? 5000}',
      'dia_salario': '$dia',
      'dias_aulas': (dias.toList()..sort()).join(','),
      'transporte_dia': '${lerValor(transpCtl.text) ?? 0}',
      'comida_dia': '${lerValor(comidaCtl.text) ?? 0}',
      'internet_dia_pacotes': '$pacotesDia',
      'internet_dia_valor': '${lerValor(netDiaCtl.text) ?? 0}',
      'internet_mes': '${lerValor(netMesCtl.text) ?? 0}',
      'reserva_modo': modoReserva,
      'reserva_pct': '${(lerValor(pctCtl.text) ?? 10).clamp(0, 100)}',
      'reserva_valor': '${lerValor(reservaValorCtl.text) ?? 0}',
    });
    // Limites nas categorias de sistema.
    for (final c in await s.repo.categorias()) {
      Categoria? nova;
      if (c.sistema == Sistema.transporte) {
        nova = c.copyWith(limiteDiario: lerValor(transpCtl.text) ?? 0);
      }
      if (c.sistema == Sistema.comida) {
        nova = c.copyWith(limiteDiario: lerValor(comidaCtl.text) ?? 0);
      }
      if (c.sistema == Sistema.internet) {
        nova = c.copyWith(
          limiteDiario: lerValor(netDiaCtl.text) ?? 0,
          limiteMensal: lerValor(netMesCtl.text) ?? 0,
        );
      }
      if (nova != null) await s.repo.atualizarCategoria(nova);
    }
    // Despesas fixas.
    final casa = (await s.repo.categoriaSistema(Sistema.casa))!;
    for (final d in await s.repo.despesasFixas()) {
      await s.repo.apagarDespesaFixa(d.id!);
    }
    for (final f in fixas) {
      final v = lerValor(f.valor.text);
      if (f.nome.text.trim().isEmpty || v == null || v <= 0) continue;
      await s.repo.inserirDespesaFixa(
        DespesaFixa(nome: f.nome.text.trim(), valor: v, categoriaId: casa.id!),
      );
    }
    // O mês atual passa a começar no último dia de salário configurado.
    final inicio = ultimoSalario(s.agora, dia);
    await s.repo.db.update('mes', {
      'inicio': chaveData(inicio),
      'ano': inicio.year,
      'mes': inicio.month,
      'saldo_inicial': lerValor(saldoAgoraCtl.text) ?? 0,
    }, where: 'fechado = 0');
    await s.carregar();
    await Notificacoes.pedirPermissao();
    setState(() => resumo = true);
  }

  Future<void> _saltar() async {
    final s = context.read<AppState>();
    await s.repo.gravarConfig({'onboarding_feito': '1'});
    await s.carregar();
    widget.aoTerminar();
  }

  Future<void> _comecar() async {
    final s = context.read<AppState>();
    await s.gravarConfig({'onboarding_feito': '1'});
    widget.aoTerminar();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (resumo) {
      return Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              Text(
                'Pronto, ${s.nome}!',
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                s.salarioRegistado || s.mes.saldoInicial > 0
                    ? 'Este é o teu plano até ao próximo salário (${dataCurta(s.proxSalario)}).'
                    : 'Quando receberes o salário, toca em "Salário" e o plano do mês fica completo.',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 18),
              _PlanoPrevisto(
                salario: s.config.salario,
                fixas: fixas.fold(0, (a, f) => a + (lerValor(f.valor.text) ?? 0)),
                reserva: s.config.reservaSugerida(s.config.salario),
                s: s,
              ),
              const SizedBox(height: 24),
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

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
              child: Row(
                children: [
                  Text(
                    'Passo ${passo + 1} de $total',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  TextButton(onPressed: _saltar, child: const Text('Saltar')),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: BarraProgresso((passo + 1) / total, Cores.roxo, altura: 6),
            ),
            Expanded(
              child: PageView(
                controller: pagina,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _p(
                    icone: null,
                    titulo: 'Bem-vindo ao Saldo+',
                    texto: 'Vamos preparar o teu mês em 6 passos rápidos. Como te chamas?',
                    filhos: [
                      TextField(
                        controller: nomeCtl,
                        autofocus: false,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'O teu nome'),
                      ),
                    ],
                  ),
                  _p(
                    icone: '💰',
                    titulo: 'Salário',
                    texto: 'Quanto recebes por mês e em que dia?',
                    filhos: [
                      CampoValor(controller: salarioCtl, rotulo: 'Salário fixo', grande: true),
                      const SizedBox(height: 12),
                      TextField(
                        controller: diaCtl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                          labelText: 'Dia do mês em que recebes (1–31)',
                        ),
                      ),
                      const SizedBox(height: 12),
                      CampoValor(
                        controller: saldoAgoraCtl,
                        rotulo: 'Quanto tens agora até ao próximo salário? (opcional)',
                      ),
                    ],
                  ),
                  _p(
                    icone: '🏠',
                    titulo: 'Despesas fixas',
                    texto: 'O que pagas todos os meses? (água, gás, energia…)',
                    filhos: [
                      for (final f in fixas)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: TextField(
                                  controller: f.nome,
                                  decoration: const InputDecoration(labelText: 'Nome'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(flex: 2, child: CampoValor(controller: f.valor)),
                              IconButton(
                                onPressed: () => setState(() => fixas.remove(f)),
                                icon: const Icon(PhosphorIconsBold.x),
                              ),
                            ],
                          ),
                        ),
                      OutlinedButton.icon(
                        onPressed: () => setState(() => fixas.add(_FixaTmp('', ''))),
                        icon: const Icon(PhosphorIconsBold.plus),
                        label: const Text('Adicionar despesa'),
                      ),
                    ],
                  ),
                  _p(
                    icone: '🎓',
                    titulo: 'Aulas e transporte',
                    texto: 'Em que dias tens aulas ou trabalho?',
                    filhos: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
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
                      CampoValor(controller: transpCtl, rotulo: 'Transporte por dia (ida e volta)'),
                    ],
                  ),
                  _p(
                    icone: '🎚️',
                    titulo: 'Limites',
                    texto: 'Limites diários para manter o controlo.',
                    filhos: [
                      CampoValor(controller: comidaCtl, rotulo: 'Comida fora por dia'),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Pacotes de internet por dia',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          IconButton.filledTonal(
                            onPressed: () =>
                                setState(() => pacotesDia = (pacotesDia - 1).clamp(1, 10)),
                            icon: const Icon(PhosphorIconsBold.minus),
                          ),
                          SizedBox(
                            width: 32,
                            child: Text(
                              '$pacotesDia',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                            ),
                          ),
                          IconButton.filledTonal(
                            onPressed: () =>
                                setState(() => pacotesDia = (pacotesDia + 1).clamp(1, 10)),
                            icon: const Icon(PhosphorIconsBold.plus),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      CampoValor(controller: netDiaCtl, rotulo: 'Internet por dia'),
                      const SizedBox(height: 12),
                      CampoValor(controller: netMesCtl, rotulo: 'Internet por mês (sugestão 500)'),
                    ],
                  ),
                  _p(
                    icone: '🐷',
                    titulo: 'Paga-te primeiro',
                    texto: 'Quanto separas para a reserva em cada salário?',
                    filhos: [
                      PilulaSegmentos<String>(
                        opcoes: const [('pct', 'Percentagem'), ('valor', 'Valor fixo')],
                        selecionado: modoReserva,
                        onChanged: (v) => setState(() => modoReserva = v),
                      ),
                      const SizedBox(height: 14),
                      if (modoReserva == 'pct')
                        TextField(
                          controller: pctCtl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            labelText: 'Percentagem do salário',
                            suffixText:
                                '% = ${mt(((lerValor(salarioCtl.text) ?? 0) * (lerValor(pctCtl.text) ?? 0) / 100).round(), forcar: true)}',
                          ),
                        )
                      else
                        CampoValor(controller: reservaValorCtl, rotulo: 'Valor por salário'),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                children: [
                  if (passo > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _ir(passo - 1),
                        child: const Text('Voltar'),
                      ),
                    ),
                  if (passo > 0) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: passo < total - 1 ? () => _ir(passo + 1) : _concluir,
                      child: Text(passo < total - 1 ? 'Continuar' : 'Ver o meu plano'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _p({
    required String? icone,
    required String titulo,
    required String texto,
    required List<Widget> filhos,
  }) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
      children: [
        if (icone == null)
          const Align(
            alignment: Alignment.centerLeft,
            child: Flutuar(child: _LogoPequeno()),
          )
        else
          Align(
            alignment: Alignment.centerLeft,
            child: Flutuar(
              child: Container(
                width: 84,
                height: 84,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    colors: [Cores.lilas, Cores.lilasMedio],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Text(icone, style: const TextStyle(fontSize: 44)),
              ),
            ),
          ),
        const SizedBox(height: 18),
        Text(titulo, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text(
          texto,
          style: TextStyle(
            fontSize: 15.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 22),
        for (var i = 0; i < filhos.length; i++) Surgir(indice: i + 1, child: filhos[i]),
      ],
    );
  }
}

class _LogoPequeno extends StatelessWidget {
  const _LogoPequeno();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Cores.roxoProfundo, borderRadius: BorderRadius.circular(24)),
    child: const LogoSaldo(tamanho: 54),
  );
}

/// Plano do mês previsto a partir das respostas do assistente.
class _PlanoPrevisto extends StatelessWidget {
  final int salario;
  final int fixas;
  final int reserva;
  final AppState s;
  const _PlanoPrevisto({
    required this.salario,
    required this.fixas,
    required this.reserva,
    required this.s,
  });

  @override
  Widget build(BuildContext context) {
    // Se já há dinheiro no mês, mostra o plano real.
    if (s.salarioRegistado || s.mes.saldoInicial > 0) return PlanoMes(s: s);
    // Caso contrário, mostra a previsão para um mês completo.
    final diasAulas = _diasAulasNumMes(s.config.diasAulas);
    final transp = (s.catTransporte?.limiteDiario ?? s.config.transporteDia) * diasAulas;
    final comida = (s.catComida?.limiteDiario ?? s.config.comidaDia) * diasAulas;
    final net = s.limiteNetMes;
    final sobra = salario - fixas - reserva - transp - comida - net;
    final linhas = [
      (PhosphorIconsFill.house, 'Casa e fixas', fixas),
      (PhosphorIconsBold.piggyBank, 'Reserva', reserva),
      (PhosphorIconsBold.bus, 'Transporte ($diasAulas dias)', transp),
      (PhosphorIconsBold.forkKnife, 'Comida', comida),
      (PhosphorIconsBold.wifiHigh, 'Internet (máximo)', net),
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
              Text(
                'De um salário de ${mt(salario, forcar: true)} sobram livres',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 4),
              Text(
                mt(sobra, forcar: true),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                ),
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
                      Text(
                        mt(l.$3, forcar: true),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  int _diasAulasNumMes(Set<int> dias) {
    // Média: 30 dias ≈ 4,3 semanas.
    return (dias.length * 30 / 7).round();
  }
}
