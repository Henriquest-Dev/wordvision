// Estado global do app (ChangeNotifier). Carrega os dados da base de dados,
// calcula o painel do dia e expõe todas as ações (registar gasto, salário, metas…).
import 'package:flutter/foundation.dart';

import '../database/repo.dart';
import '../models/config.dart';
import '../models/models.dart';
import '../utils/formato.dart';
import 'calculo.dart';

/// Resultado de um alerta disparado ao registar um gasto.
class Alerta {
  final String titulo;
  final String texto;
  final bool grave;
  const Alerta(this.titulo, this.texto, {this.grave = false});
}

class AppState extends ChangeNotifier {
  final Repo repo;

  /// Relógio injetável (para testes).
  final DateTime Function() relogio;

  /// Chamado depois de cada recarga (notificações, widget...). Definido no main.
  Future<void> Function(AppState s)? aoAtualizar;

  /// Chamado quando um alerta deve ser mostrado como notificação.
  Future<void> Function(Alerta a)? aoAlertar;

  AppState(this.repo, {DateTime Function()? relogio}) : relogio = relogio ?? DateTime.now;

  bool carregado = false;
  late Config config;
  late Mes mes;
  late DateTime proxSalario;
  List<Categoria> categorias = [];
  Map<int, Categoria> catPorId = {};
  List<BotaoRapido> botoes = [];
  List<Meta> metas = [];
  List<Gasto> gastosHoje = [];
  List<Gasto> gastosMes = [];
  List<Entrada> entradasMes = [];
  List<FixaMes> fixasMes = [];
  int saldoReserva = 0;
  int livre = 0;
  int totalEntradas = 0;
  int totalGastosMes = 0;
  int enviadoReservaMetas = 0;
  int reservaMes = 0;
  int metasMes = 0;
  int fixasPorPagar = 0;
  late EntradaCalculo entradaCalc;
  ResultadoDia dia = const ResultadoDia(0, 0, 0, false);
  Map<String, Set<String>> marcados = {};

  // Internet
  int netHojePacotes = 0;
  int netHojeValor = 0;
  int netSemanaPacotes = 0;
  int netSemanaValor = 0;
  int netMesPacotes = 0;
  int netMesValor = 0;
  int poupadoPausa = 0;

  // Pontuação
  List<PontuacaoDia> semana = [];
  int pontosSemanaPassada = 0;

  /// Conquistas desbloqueadas na última ação (para a UI celebrar).
  final List<Conquista> novasConquistas = [];

  bool esconder = false;

  /// Mensagem a mostrar uma vez no arranque (ex.: dados recuperados/reparados).
  String? avisoArranque;

  DateTime get agora => relogio();
  DateTime get hoje => soData(agora);
  String get nome => config.nome.isEmpty ? 'amigo' : config.nome;

  Categoria? get catInternet => categorias.where((c) => c.sistema == Sistema.internet).firstOrNull;
  Categoria? get catTransporte =>
      categorias.where((c) => c.sistema == Sistema.transporte).firstOrNull;
  Categoria? get catComida => categorias.where((c) => c.sistema == Sistema.comida).firstOrNull;

  bool get hojeSemComida => marcados[TipoDia.semComidaFora]?.contains(chaveData(hoje)) ?? false;
  bool get hojeSemAulas => marcados[TipoDia.semAulas]?.contains(chaveData(hoje)) ?? false;
  bool get hojeSemGastos => marcados[TipoDia.semGastos]?.contains(chaveData(hoje)) ?? false;
  bool get hojeEDiaDeAulas => config.diasAulas.contains(hoje.weekday);

  /// O período atual já terminou (chegou o dia do salário seguinte).
  bool get periodoTerminou => !hoje.isBefore(proxSalario);
  int get diasAteSalario => soData(proxSalario).difference(hoje).inDays;
  bool get salarioRegistado => entradasMes.any((e) => e.tipo == TipoEntrada.salario);
  int get pontosSemana => semana.fold(0, (a, p) => a + p.total);

  int get limiteNetMes => catInternet?.limiteMensal ?? config.internetMes;

  // ───────────────────────── Carregamento ─────────────────────────

  Future<void> carregar() async {
    config = await repo.lerConfig();
    esconderValores = esconder;
    mostrarDecimais = config.bool_('decimais');
    final inicioPadrao = ultimoSalario(agora, config.diaSalario);
    mes = await repo.mesAtual(inicioPadrao);
    proxSalario = proximoSalario(mes.inicio, config.diaSalario);

    categorias = await repo.categorias();
    catPorId = {for (final c in categorias) c.id!: c};
    botoes = await repo.botoes();
    metas = await repo.metas();
    gastosMes = await repo.gastosDoMes(mes.id);
    gastosHoje = await repo.gastosDoDia(hoje);
    entradasMes = await repo.entradasDoMes(mes.id);
    fixasMes = await repo.fixasDoMes(mes.id);
    saldoReserva = await repo.saldoReserva();

    totalEntradas = entradasMes.fold(0, (a, e) => a + e.valor);
    totalGastosMes = gastosMes.fold(0, (a, g) => a + g.valor);
    fixasPorPagar = fixasMes.where((f) => !f.paga).fold(0, (a, f) => a + f.valor);
    reservaMes = await repo.depositosReservaNoMes(mes.id);
    metasMes = await repo.liquidoMetasNoMes(mes.id);
    enviadoReservaMetas = reservaMes + metasMes;
    livre = dinheiroLivre(
      saldoTransitado: mes.saldoInicial,
      entradas: totalEntradas,
      fixasPorPagar: fixasPorPagar,
      reservaEMetas: enviadoReservaMetas,
      gastos: totalGastosMes,
    );

    marcados = await repo.diasMarcados(
      mes.inicio.subtract(const Duration(days: 7)),
      proxSalario.add(const Duration(days: 1)),
    );
    // Dias de transporte/comida: usam os limites diários das categorias, se existirem.
    final transp = catTransporte?.limiteDiario ?? config.transporteDia;
    final comida = catComida?.limiteDiario ?? config.comidaDia;
    // Os gastos de hoje que pertencem a outro mês (raro) não contam para o mês atual.
    final gastoHojeMes = gastosHoje.where((g) => g.mesId == mes.id).fold(0, (a, g) => a + g.valor);
    entradaCalc = EntradaCalculo(
      livre: livre,
      gastosHoje: gastoHojeMes,
      hoje: hoje,
      proximoSalario: proxSalario,
      diasAulas: config.diasAulas,
      transporteDia: transp,
      comidaDia: comida,
      semAulas: marcados[TipoDia.semAulas] ?? {},
      semComida: marcados[TipoDia.semComidaFora] ?? {},
    );
    dia = calcularDia(entradaCalc);

    _calcularInternet();
    poupadoPausa = await repo.poupadoComPausa();

    await _atualizarPontuacao();
    carregado = true;
    notifyListeners();
    if (aoAtualizar != null) {
      try {
        await aoAtualizar!(this);
      } catch (e) {
        debugPrint('aoAtualizar falhou: $e');
      }
    }
  }

  void _calcularInternet() {
    final net = catInternet?.id;
    bool eNet(Gasto g) => g.categoriaId == net;
    final h = gastosHoje.where(eNet);
    netHojePacotes = h.length;
    netHojeValor = h.fold(0, (a, g) => a + g.valor);
    final m = gastosMes.where(eNet);
    netMesPacotes = m.length;
    netMesValor = m.fold(0, (a, g) => a + g.valor);
    final ini = inicioSemana(hoje);
    final s = gastosMes.where((g) => eNet(g) && !g.dataHora.isBefore(ini));
    netSemanaPacotes = s.length;
    netSemanaValor = s.fold(0, (a, g) => a + g.valor);
  }

  void alternarEsconder() {
    esconder = !esconder;
    esconderValores = esconder;
    notifyListeners();
  }

  // ───────────────────────── Gastos ─────────────────────────

  /// O Modo Pausa aplica-se a este pacote de internet?
  bool pausaAplica() => config.pausaAtiva && netHojePacotes + 1 >= config.pausaAPartir;

  /// Avisos antes de registar (saldo negativo ou limite da categoria).
  List<String> avisosAntes(int categoriaId, int valor) {
    final avisos = <String>[];
    if (livre - valor < 0) {
      avisos.add(
        'Este gasto deixa o teu saldo do mês negativo (${mt(livre - valor, forcar: true)}).',
      );
    }
    final c = catPorId[categoriaId];
    if (c != null) {
      final gastoCat = gastosMes
          .where((g) => g.categoriaId == categoriaId)
          .fold(0, (a, g) => a + g.valor);
      final lim = limiteMensalEfetivo(c);
      if (lim > 0 && gastoCat + valor > lim) {
        avisos.add('Passas o limite mensal de ${c.nome} (${mt(lim, forcar: true)}).');
      }
      if (c.limiteDiario > 0 && !c.isInternet) {
        final hojeCat = gastosHoje
            .where((g) => g.categoriaId == categoriaId)
            .fold(0, (a, g) => a + g.valor);
        if (hojeCat + valor > c.limiteDiario) {
          avisos.add('Passas o limite diário de ${c.nome} (${mt(c.limiteDiario, forcar: true)}).');
        }
      }
    }
    return avisos;
  }

  /// Limite mensal efetivo: para categorias diárias é limite_diário × dias de aulas do mês.
  int limiteMensalEfetivo(Categoria c) {
    if (c.tipo == TipoCategoria.diaria && c.limiteDiario > 0) {
      return c.limiteDiario * diasAulasNoMes();
    }
    return c.limiteMensal;
  }

  int diasAulasNoMes() {
    var n = 0;
    var d = soData(mes.inicio);
    final semAulas = marcados[TipoDia.semAulas] ?? {};
    while (d.isBefore(proxSalario)) {
      if (config.diasAulas.contains(d.weekday) && !semAulas.contains(chaveData(d))) n++;
      d = DateTime(d.year, d.month, d.day + 1);
    }
    return n;
  }

  /// Regista um gasto. Devolve o id criado.
  Future<int> registarGasto({
    required int categoriaId,
    required int valor,
    String descricao = '',
    DateTime? dataHora,
    String origem = 'manual',
    String? motivo,
    int? mb,
    Future<void> Function(Repo r)? antesDeGravar,
  }) async {
    final antesNetMes = netMesValor;
    final antesHoje = dia.gastoHoje;
    final id = await repo.transacao((r) async {
      final id = await r.inserirGasto(
        Gasto(
          mesId: mes.id,
          categoriaId: categoriaId,
          descricao: descricao,
          valor: valor,
          dataHora: dataHora ?? agora,
          origem: origem,
          motivo: motivo,
          mb: mb,
        ),
      );
      // Registar algo desfaz a marca "hoje não gastei".
      if (hojeSemGastos) await r.marcarDia(hoje, TipoDia.semGastos, false);
      if (antesDeGravar != null) await antesDeGravar(r);
      return id;
    });
    await carregar();
    await _verificarAlertas(categoriaId, antesNetMes, antesHoje);
    return id;
  }

  Future<void> _verificarAlertas(int categoriaId, int antesNetMes, int antesHoje) async {
    if (aoAlertar == null || !config.bool_('notif_limites')) return;
    final c = catPorId[categoriaId];
    if (c == null) return;
    if (c.isInternet && limiteNetMes > 0) {
      final lim = limiteNetMes;
      if (antesNetMes <= lim && netMesValor > lim) {
        await aoAlertar!(
          Alerta(
            'Limite de internet ultrapassado',
            'Já gastaste ${mt(netMesValor, forcar: true)} em internet este mês (limite ${mt(lim, forcar: true)}).',
            grave: true,
          ),
        );
      } else if (antesNetMes < lim * 0.8 && netMesValor >= lim * 0.8) {
        await aoAlertar!(
          Alerta(
            '80% do limite de internet',
            'Já usaste ${mt(netMesValor, forcar: true)} de ${mt(lim, forcar: true)} este mês.',
          ),
        );
      }
    } else {
      final lim = limiteMensalEfetivo(c);
      final total = gastosMes
          .where((g) => g.categoriaId == categoriaId)
          .fold(0, (a, g) => a + g.valor);
      final ultimo = gastosMes.where((g) => g.categoriaId == categoriaId).firstOrNull?.valor ?? 0;
      if (lim > 0 && total > lim && total - ultimo <= lim) {
        await aoAlertar!(
          Alerta(
            'Limite de ${c.nome}',
            'Já gastaste ${mt(total, forcar: true)} em ${c.nome} (limite ${mt(lim, forcar: true)}).',
            grave: true,
          ),
        );
      }
    }
    if (antesHoje <= dia.limite && dia.gastoHoje > dia.limite) {
      await aoAlertar!(
        Alerta(
          'Passaste o limite de hoje',
          'Hoje já gastaste ${mt(dia.gastoHoje, forcar: true)} (podias ${mt(dia.limite, forcar: true)}).',
        ),
      );
    }
  }

  Future<void> atualizarGasto(Gasto g) async {
    await repo.atualizarGasto(g);
    await carregar();
  }

  Future<void> apagarGasto(int id) async {
    await repo.apagarGasto(id);
    await carregar();
  }

  /// Marca/desmarca um tipo de dia para hoje (sem aulas, não comi fora, não gastei).
  Future<void> marcarHoje(String tipo, bool valor) async {
    await repo.marcarDia(hoje, tipo, valor);
    await carregar();
  }

  // ───────────────────────── Modo Pausa ─────────────────────────

  Future<void> desistirPacote(int valor, String? motivo) async {
    await repo.registarPausa(valor, 'desistiu', motivo);
    await carregar();
  }

  Future<int> comprarPacoteAposPausa(BotaoRapido? b, int valor, String motivo) async {
    // A pausa e o gasto ficam gravados juntos (mesma transação).
    return registarGasto(
      categoriaId: b?.categoriaId ?? catInternet!.id!,
      valor: valor,
      descricao: b?.rotulo ?? 'Pacote de internet',
      origem: b != null ? 'rapido' : 'manual',
      motivo: motivo,
      antesDeGravar: (r) => r.registarPausa(valor, 'comprou', motivo),
    );
  }

  // ───────────────────────── Entradas ─────────────────────────

  /// Regista o salário e separa as despesas fixas. Devolve o total das fixas.
  Future<int> receberSalario(int valor) async {
    await repo.transacao((r) async {
      await r.inserirEntrada(
        Entrada(
          mesId: mes.id,
          tipo: TipoEntrada.salario,
          descricao: 'Salário',
          valor: valor,
          data: agora,
        ),
      );
      await r.gerarFixasDoMes(mes.id);
    });
    await carregar();
    return fixasMes.fold<int>(0, (a, f) => a + f.valor);
  }

  /// Passo "Separar para mim".
  Future<void> separarParaMim({
    required int reserva,
    required Map<int, int> metasValores,
    required bool naoConsegui,
  }) async {
    await repo.transacao((r) async {
      if (!naoConsegui) {
        if (reserva > 0) await r.movimentarReserva(reserva, 'Paga-te primeiro', mes.id);
        for (final e in metasValores.entries) {
          if (e.value > 0) await r.movimentarMeta(e.key, e.value, 'Paga-te primeiro', mes.id);
        }
      }
      await r.registarSeparacao(
        mes.id,
        naoConsegui ? 0 : reserva,
        naoConsegui ? 0 : metasValores.values.fold(0, (a, b) => a + b),
        naoConsegui,
      );
    });
    await carregar();
  }

  /// Dinheiro extra: regista a entrada e distribui pelos destinos.
  Future<void> receberExtra({
    required String descricao,
    required int valor,
    int paraReserva = 0,
    Map<int, int> paraMetas = const {},
  }) async {
    await repo.transacao((r) async {
      await r.inserirEntrada(
        Entrada(
          mesId: mes.id,
          tipo: TipoEntrada.extra,
          descricao: descricao,
          valor: valor,
          data: agora,
        ),
      );
      if (paraReserva > 0) await r.movimentarReserva(paraReserva, 'Extra: $descricao', mes.id);
      for (final e in paraMetas.entries) {
        if (e.value > 0) await r.movimentarMeta(e.key, e.value, 'Extra: $descricao', mes.id);
      }
    });
    await carregar();
    await _verificarMetas();
  }

  Future<void> apagarEntrada(int id) async {
    await repo.apagarEntrada(id);
    await carregar();
  }

  Future<void> atualizarEntrada(Entrada e) async {
    await repo.atualizarEntrada(e);
    await carregar();
  }

  // ───────────────────────── Despesas fixas ─────────────────────────

  Future<void> alternarFixa(FixaMes f) async {
    await repo.transacao((r) async {
      if (f.paga) {
        if (f.gastoId != null) await r.apagarGasto(f.gastoId!);
        await r.marcarFixa(f.id, paga: false);
      } else {
        final id = await r.inserirGasto(
          Gasto(
            mesId: mes.id,
            categoriaId: f.categoriaId,
            descricao: f.nome,
            valor: f.valor,
            dataHora: agora,
          ),
        );
        await r.marcarFixa(f.id, paga: true, gastoId: id);
      }
    });
    await carregar();
  }

  /// Gera as fixas do mês sem registar salário (ex.: quando o utilizador quer vê-las).
  Future<void> gerarFixas() async {
    await repo.gerarFixasDoMes(mes.id);
    await carregar();
  }

  // ───────────────────────── Metas ─────────────────────────

  Future<void> guardarMeta(Meta m) async {
    if (m.id == null) {
      await repo.inserirMeta(m);
    } else {
      await repo.atualizarMeta(m);
    }
    await carregar();
  }

  Future<void> apagarMeta(int id) async {
    await repo.apagarMeta(id);
    await carregar();
  }

  /// Devolve a meta se ficou atingida com este depósito.
  Future<Meta?> depositarMeta(Meta m, int valor) async {
    await repo.movimentarMeta(m.id!, valor, 'Depósito', mes.id);
    await carregar();
    final atual = metas.firstWhere((x) => x.id == m.id);
    await _verificarMetas();
    return (!m.atingida && atual.atingida) ? atual : null;
  }

  Future<void> retirarMeta(Meta m, int valor, String motivo) async {
    await repo.movimentarMeta(m.id!, -valor, motivo, mes.id);
    await carregar();
  }

  /// Regista a compra de uma meta atingida: o dinheiro sai da meta e vira gasto.
  Future<void> comprarMeta(Meta m, int categoriaId) async {
    await repo.transacao((r) async {
      await r.movimentarMeta(m.id!, -m.valorAtual, 'Compra: ${m.nome}', mes.id);
      await r.inserirGasto(
        Gasto(
          mesId: mes.id,
          categoriaId: categoriaId,
          descricao: m.nome,
          valor: m.valorAtual,
          dataHora: agora,
        ),
      );
      await r.atualizarMeta(
        Meta(
          id: m.id,
          nome: m.nome,
          valorAlvo: m.valorAlvo,
          valorAtual: 0,
          dataAlvo: m.dataAlvo,
          icone: m.icone,
          concluida: true,
        ),
      );
    });
    await carregar();
  }

  Future<void> _verificarMetas() async {
    if (metas.any((m) => m.atingida && m.valorAlvo > 0)) {
      await _desbloquear('meta1');
    }
  }

  // ───────────────────────── Reserva ─────────────────────────

  Future<void> depositarReserva(int valor, String motivo) async {
    await repo.movimentarReserva(valor, motivo, mes.id);
    await carregar();
  }

  /// Retirar da reserva: o valor volta para o mês como entrada.
  Future<void> retirarReserva(int valor, String motivo) async {
    await repo.transacao((r) async {
      await r.movimentarReserva(-valor, motivo, mes.id);
      await r.inserirEntrada(
        Entrada(
          mesId: mes.id,
          tipo: TipoEntrada.reservaRetirada,
          descricao: 'Da reserva: $motivo',
          valor: valor,
          data: agora,
        ),
      );
    });
    await carregar();
  }

  // ───────────────────────── Fechar mês ─────────────────────────

  /// Fecha o mês atual e abre o seguinte.
  /// [destino]: 'transitar' | 'reserva' | 'meta'.
  Future<void> fecharMes(String destino, {int? metaId}) async {
    final sobra = livre;
    var transita = sobra;
    await repo.transacao((r) async {
      var t = transita;
      if (sobra > 0 && destino == 'reserva') {
        await r.movimentarReserva(sobra, 'Sobra do mês', mes.id);
        t = 0;
      } else if (sobra > 0 && destino == 'meta' && metaId != null) {
        await r.movimentarMeta(metaId, sobra, 'Sobra do mês', mes.id);
        t = 0;
      }
      await r.fecharMes(mes.id);
      var inicio = ultimoSalario(agora, config.diaSalario);
      if (!inicio.isAfter(mes.inicio)) inicio = hoje;
      await r.criarMes(inicio, t);
    });
    if (sobra > 0) await _desbloquear('mes_sobra');
    await carregar();
  }

  // ───────────────────────── Configurações e cadastros ─────────────────────────

  Future<void> gravarConfig(Map<String, String> v) async {
    await repo.gravarConfig(v);
    await carregar();
  }

  Future<void> guardarCategoria(Categoria c) async {
    if (c.id == null) {
      await repo.inserirCategoria(c);
    } else {
      await repo.atualizarCategoria(c);
    }
    // Mantém as configurações sincronizadas com as categorias de sistema.
    final extra = <String, String>{};
    if (c.sistema == Sistema.transporte) extra['transporte_dia'] = '${c.limiteDiario}';
    if (c.sistema == Sistema.comida) extra['comida_dia'] = '${c.limiteDiario}';
    if (c.sistema == Sistema.internet) {
      extra['internet_mes'] = '${c.limiteMensal}';
      extra['internet_dia_valor'] = '${c.limiteDiario}';
    }
    if (extra.isNotEmpty) await repo.gravarConfig(extra);
    await carregar();
  }

  Future<void> guardarBotao(BotaoRapido b) async {
    if (b.id == null) {
      await repo.inserirBotao(b);
    } else {
      await repo.atualizarBotao(b);
    }
    await carregar();
  }

  Future<void> apagarBotao(int id) async {
    await repo.apagarBotao(id);
    await carregar();
  }

  Future<void> reordenarBotoes(List<int> ids) async {
    await repo.reordenarBotoes(ids);
    await carregar();
  }

  Future<void> guardarDespesaFixa(DespesaFixa d) async {
    if (d.id == null) {
      await repo.inserirDespesaFixa(d);
    } else {
      await repo.atualizarDespesaFixa(d);
    }
    await carregar();
  }

  Future<void> apagarDespesaFixa(int id) async {
    await repo.apagarDespesaFixa(id);
    await carregar();
  }

  /// Ajusta o saldo inicial do mês atual (usado no primeiro arranque).
  Future<void> definirSaldoInicial(int valor) async {
    await repo.db.update('mes', {'saldo_inicial': valor}, where: 'id = ?', whereArgs: [mes.id]);
    await carregar();
  }

  // ───────────────────────── Pontuação e conquistas ─────────────────────────

  Future<void> _atualizarPontuacao() async {
    final net = catInternet?.id;
    final ultima = await repo.ultimaPontuacao();
    var ultimoLimite = await repo.ultimoLimiteDia();
    // Recalcula desde o último dia registado (no máximo 14 dias para trás) até hoje.
    var d = ultima == null ? hoje : lerChaveData(ultima);
    final limiteRecuo = hoje.subtract(const Duration(days: 14));
    if (d.isBefore(limiteRecuo)) d = limiteRecuo;

    final existentes = {for (final p in await repo.pontuacoes(d, hoje)) chaveData(p.data): p};
    final limitesGuardados = {
      for (final r in await repo.db.query(
        'pontuacao_dia',
        where: 'data >= ?',
        whereArgs: [chaveData(d)],
      ))
        r['data'] as String: r['limite_dia'] as int?,
    };

    while (!d.isAfter(hoje)) {
      final k = chaveData(d);
      final eHoje = k == chaveData(hoje);
      final gastos = eHoje ? gastosHoje : await repo.gastosDoDia(d);
      final netG = gastos.where((g) => g.categoriaId == net);
      final limiteDia = eHoje ? dia.limite : (limitesGuardados[k] ?? ultimoLimite ?? 0);
      final marcSemGastos = (await repo.diasMarcados(d, d))[TipoDia.semGastos]?.isNotEmpty ?? false;
      final fim = DateTime(d.year, d.month, d.day + 1);
      final desist = await repo.desistenciasEntre(d, fim);
      final p = pontosDoDia(
        pacotesInternet: netG.length,
        valorInternet: netG.fold(0, (a, g) => a + g.valor),
        limitePacotes: config.internetDiaPacotes,
        limiteValorInternet: catInternet?.limiteDiario ?? config.internetDiaValor,
        gastoDia: gastos.fold(0, (a, g) => a + g.valor),
        limiteDia: limiteDia,
        registou: gastos.isNotEmpty || marcSemGastos,
        desistiuPausa: desist > 0,
      );
      final nova = PontuacaoDia(
        data: d,
        internet: p.internet,
        orcamento: p.orcamento,
        registo: p.registo,
        pausa: p.pausa,
      );
      final antiga = existentes[k];
      if (antiga == null || antiga.total != nova.total || eHoje) {
        await repo.gravarPontuacao(nova, limiteDia);
      }
      ultimoLimite = limiteDia;
      d = fim;
    }

    final ini = inicioSemana(hoje);
    semana = await repo.pontuacoes(ini, ini.add(const Duration(days: 6)));
    final passada = await repo.pontuacoes(
      ini.subtract(const Duration(days: 7)),
      ini.subtract(const Duration(days: 1)),
    );
    pontosSemanaPassada = passada.fold(0, (a, p) => a + p.total);

    await _verificarConquistas();
  }

  /// Sequência de dias seguidos dentro do limite de internet (até hoje).
  Future<int> sequenciaInternet() async {
    final rows = await repo.pontuacoes(hoje.subtract(const Duration(days: 400)), hoje);
    var n = 0;
    for (final p in rows.reversed) {
      if (p.internet == 4) {
        n++;
      } else {
        break;
      }
    }
    return n;
  }

  Future<void> _verificarConquistas() async {
    final seq = await sequenciaInternet();
    final recorde = config.inteiro('recorde_streak');
    if (seq > recorde) await repo.gravarConfig({'recorde_streak': '$seq'});
    if (seq >= 7) await _desbloquear('net7');
    if (poupadoPausa >= 1000) await _desbloquear('pausa1000');
    if (metas.any((m) => m.concluida)) await _desbloquear('meta1');

    // 4 semanas completas seguidas com 50+ pontos.
    final ini = inicioSemana(hoje);
    var ok = true;
    for (var i = 1; i <= 4; i++) {
      final s = ini.subtract(Duration(days: 7 * i));
      final pts = (await repo.pontuacoes(
        s,
        s.add(const Duration(days: 6)),
      )).fold(0, (a, p) => a + p.total);
      if (pts < 50) {
        ok = false;
        break;
      }
    }
    if (ok) await _desbloquear('semanas4');
  }

  Future<void> _desbloquear(String id) async {
    if (await repo.desbloquear(id)) {
      final c = (await repo.conquistas()).firstWhere((c) => c.id == id);
      novasConquistas.add(c);
    }
  }

  /// Retira e devolve as conquistas novas (a UI mostra-as uma vez).
  List<Conquista> consumirConquistas() {
    final l = List<Conquista>.from(novasConquistas);
    novasConquistas.clear();
    return l;
  }

  /// Pontos totais por semana nas últimas [n] semanas (mais antiga primeiro).
  Future<List<(DateTime, int)>> pontosUltimasSemanas(int n) async {
    final ini = inicioSemana(hoje);
    final out = <(DateTime, int)>[];
    for (var i = n - 1; i >= 0; i--) {
      final s = ini.subtract(Duration(days: 7 * i));
      final pts = (await repo.pontuacoes(
        s,
        s.add(const Duration(days: 6)),
      )).fold(0, (a, p) => a + p.total);
      out.add((s, pts));
    }
    return out;
  }
}
