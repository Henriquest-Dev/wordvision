// Repositório: todas as leituras e escritas na base de dados passam por aqui.
import 'package:sqflite/sqflite.dart';

import '../models/config.dart';
import '../models/models.dart';
import '../utils/formato.dart';
import 'db.dart';

class Repo {
  /// Base de dados (para operações de topo e transações).
  final Database db;

  /// Executor atual: a própria base de dados, ou a transação em curso.
  final DatabaseExecutor ex;

  /// Ação em curso: tudo o que for inserido fica marcado com este id,
  /// para poder ser desfeito de uma só vez.
  final String? acaoAtual;

  Repo(this.db) : ex = db, acaoAtual = null;
  Repo._emTransacao(this.db, Transaction t, [this.acaoAtual]) : ex = t;

  bool get emTransacao => ex is Transaction;

  /// Marca uma linha com a ação em curso.
  Map<String, Object?> _t(Map<String, Object?> m) =>
      acaoAtual == null ? m : {...m, 'acao_id': acaoAtual};

  /// Executa [f] numa transação atómica: ou tudo fica gravado, ou nada.
  /// Se já estivermos numa transação, reutiliza-a (sem transações aninhadas).
  Future<T> transacao<T>(Future<T> Function(Repo r) f) {
    if (emTransacao) return f(this);
    return db.transaction((t) => f(Repo._emTransacao(db, t)));
  }

  // ───────────────────────── Ações (desfazer) ─────────────────────────

  static int _seq = 0;
  static String _novoId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${(_seq++).toRadixString(36)}';

  /// Regista uma ação e executa [f] numa transação em que todas as linhas
  /// inseridas ficam ligadas a ela. Devolve (resultado, id da ação).
  Future<(T, String)> comAcao<T>(
    String tipo,
    String descricao,
    int valor,
    int? mesId,
    Future<T> Function(Repo r) f, {
    String? extra,
  }) {
    final id = _novoId();
    return db.transaction((t) async {
      await t.insert('acao', {
        'id': id,
        'tipo': tipo,
        'descricao': descricao,
        'valor': valor,
        'data': DateTime.now().toIso8601String(),
        'mes_id': mesId,
        'desfeita': 0,
        'extra': extra,
      });
      final r = await f(Repo._emTransacao(db, t, id));
      return (r, id);
    });
  }

  /// Desfaz uma ação: remove tudo o que ela gravou e recalcula o que depende disso.
  /// Devolve falso se a ação não existe ou já foi desfeita.
  Future<bool> desfazerAcao(String id) => transacao((r) async {
    final t = r.ex;
    final a = await t.query('acao', where: 'id = ?', whereArgs: [id]);
    if (a.isEmpty || (a.first['desfeita'] as int) == 1) return false;
    for (final tab in [
      'gasto',
      'entrada',
      'movimento_meta',
      'movimento_reserva',
      'emergencia',
      'separacao_salario',
      'pausa_internet',
    ]) {
      await t.delete(tab, where: 'acao_id = ?', whereArgs: [id]);
    }
    // Pagamentos criados por esta ação (ainda por pagar) desaparecem;
    // os que foram pagos com um gasto já apagado voltam a "por pagar".
    await t.delete('fixa_mes', where: 'acao_id = ? AND paga = 0', whereArgs: [id]);
    await t.rawUpdate(
      'UPDATE fixa_mes SET paga = 0, gasto_id = NULL '
      'WHERE paga = 1 AND gasto_id IS NOT NULL AND gasto_id NOT IN (SELECT id FROM gasto)',
    );
    final extra = a.first['extra'] as String?;
    if (extra != null && extra.startsWith('meta_concluida:')) {
      await t.update(
        'meta',
        {'concluida': 0},
        where: 'id = ?',
        whereArgs: [int.parse(extra.substring(15))],
      );
    }
    await r.recalcularMetas();
    await t.update('acao', {'desfeita': 1}, where: 'id = ?', whereArgs: [id]);
    return true;
  });

  /// Valor de cada meta ativa = soma dos seus movimentos (mínimo 0).
  Future<void> recalcularMetas() async {
    await ex.rawUpdate(
      'UPDATE meta SET valor_atual = MAX(0, COALESCE((SELECT SUM(valor) FROM movimento_meta m '
      'WHERE m.meta_id = meta.id), 0)) WHERE concluida = 0',
    );
  }

  Future<List<Acao>> acoes({int limite = 60}) async {
    final rows = await ex.query('acao', orderBy: 'data DESC', limit: limite);
    return rows.map(Acao.fromMap).toList();
  }

  // ───────────────────────── Emergências ─────────────────────────

  Future<int> inserirEmergencia({
    required String tipo,
    required String descricao,
    required int valor,
    required int daReserva,
    required int mesId,
  }) => ex.insert(
    'emergencia',
    _t({
      'data': DateTime.now().toIso8601String(),
      'tipo': tipo,
      'descricao': descricao,
      'valor': valor,
      'da_reserva': daReserva,
      'mes_id': mesId,
    }),
  );

  Future<List<Emergencia>> emergencias({int? mesId}) async {
    final rows = await ex.query(
      'emergencia',
      where: mesId == null ? null : 'mes_id = ?',
      whereArgs: mesId == null ? null : [mesId],
      orderBy: 'data DESC',
    );
    return rows.map(Emergencia.fromMap).toList();
  }

  // ───────────────────────── Pagamentos previstos ─────────────────────────

  /// Pagamento pontual planeado (não recorrente).
  Future<int> inserirPagamento({
    required int mesId,
    required String nome,
    required int valor,
    required int categoriaId,
    required bool prioritario,
    DateTime? data,
  }) => ex.insert(
    'fixa_mes',
    _t({
      'mes_id': mesId,
      'nome': nome,
      'valor': valor,
      'paga': 0,
      'categoria_id': categoriaId,
      'dia_vencimento': data?.day ?? 0,
      'prioridade': prioritario ? 1 : 0,
      'data_prevista': data == null ? null : chaveData(data),
    }),
  );

  Future<void> atualizarPagamento(
    int id, {
    required String nome,
    required int valor,
    required bool prioritario,
    DateTime? data,
  }) => ex.update(
    'fixa_mes',
    {
      'nome': nome,
      'valor': valor,
      'prioridade': prioritario ? 1 : 0,
      'data_prevista': data == null ? null : chaveData(data),
      if (data != null) 'dia_vencimento': data.day,
    },
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<void> apagarPagamento(int id) =>
      ex.delete('fixa_mes', where: 'id = ? AND paga = 0', whereArgs: [id]);

  // ───────────────────────── Configurações ─────────────────────────

  Future<Config> lerConfig() async {
    final rows = await ex.query('config');
    return Config({for (final r in rows) r['chave'] as String: (r['valor'] as String?) ?? ''});
  }

  Future<void> gravarConfig(Map<String, String> valores) async {
    final b = ex.batch();
    for (final e in valores.entries) {
      b.insert('config', {
        'chave': e.key,
        'valor': e.value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await b.commit(noResult: true);
  }

  // ───────────────────────── Meses ─────────────────────────

  /// Mês financeiro aberto. Se não existir nenhum, cria um a começar em [inicio].
  Future<Mes> mesAtual(DateTime inicio) async {
    final rows = await ex.query('mes', where: 'fechado = 0', orderBy: 'id DESC', limit: 1);
    if (rows.isNotEmpty) return Mes.fromMap(rows.first);
    final id = await criarMes(inicio, 0);
    return (await mesPorId(id))!;
  }

  Future<Mes?> mesPorId(int id) async {
    final rows = await ex.query('mes', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Mes.fromMap(rows.first);
  }

  Future<int> criarMes(DateTime inicio, int saldoInicial) => ex.insert('mes', {
    'ano': inicio.year,
    'mes': inicio.month,
    'inicio': chaveData(inicio),
    'saldo_inicial': saldoInicial,
    'fechado': 0,
  });

  Future<void> fecharMes(int id) =>
      ex.update('mes', {'fechado': 1}, where: 'id = ?', whereArgs: [id]);

  Future<List<Mes>> meses({int limite = 24}) async {
    final rows = await ex.query('mes', orderBy: 'id DESC', limit: limite);
    return rows.map(Mes.fromMap).toList();
  }

  // ───────────────────────── Entradas ─────────────────────────

  Future<int> inserirEntrada(Entrada e) => ex.insert('entrada', _t(e.toMap()));

  Future<void> apagarEntrada(int id) => ex.delete('entrada', where: 'id = ?', whereArgs: [id]);

  Future<void> atualizarEntrada(Entrada e) =>
      ex.update('entrada', e.toMap(), where: 'id = ?', whereArgs: [e.id]);

  Future<List<Entrada>> entradasDoMes(int mesId) async {
    final rows = await ex.query(
      'entrada',
      where: 'mes_id = ?',
      whereArgs: [mesId],
      orderBy: 'data DESC',
    );
    return rows.map(Entrada.fromMap).toList();
  }

  Future<List<Entrada>> todasEntradas() async {
    final rows = await ex.query('entrada', orderBy: 'data DESC');
    return rows.map(Entrada.fromMap).toList();
  }

  Future<int> somaEntradas(int mesId, {String? tipo}) async {
    final r = await ex.rawQuery(
      'SELECT COALESCE(SUM(valor),0) s FROM entrada WHERE mes_id = ?${tipo != null ? ' AND tipo = ?' : ''}',
      [mesId, ?tipo],
    );
    return r.first['s'] as int;
  }

  // ───────────────────────── Categorias ─────────────────────────

  Future<List<Categoria>> categorias({bool soAtivas = false}) async {
    final rows = await ex.query('categoria', where: soAtivas ? 'ativa = 1' : null, orderBy: 'id');
    return rows.map(Categoria.fromMap).toList();
  }

  Future<Categoria?> categoriaSistema(String chave) async {
    final rows = await ex.query('categoria', where: 'sistema = ?', whereArgs: [chave], limit: 1);
    return rows.isEmpty ? null : Categoria.fromMap(rows.first);
  }

  Future<int> inserirCategoria(Categoria c) => ex.insert('categoria', c.toMap());

  Future<void> atualizarCategoria(Categoria c) =>
      ex.update('categoria', c.toMap(), where: 'id = ?', whereArgs: [c.id]);

  // ───────────────────────── Gastos ─────────────────────────

  Future<int> inserirGasto(Gasto g) => ex.insert('gasto', _t(g.toMap()));

  Future<void> atualizarGasto(Gasto g) =>
      ex.update('gasto', g.toMap(), where: 'id = ?', whereArgs: [g.id]);

  Future<void> apagarGasto(int id) async {
    await ex.delete('gasto', where: 'id = ?', whereArgs: [id]);
    // Se era o pagamento de uma despesa fixa, volta a ficar "por pagar".
    await ex.update(
      'fixa_mes',
      {'paga': 0, 'gasto_id': null},
      where: 'gasto_id = ?',
      whereArgs: [id],
    );
  }

  Future<Gasto?> gastoPorId(int id) async {
    final rows = await ex.query('gasto', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Gasto.fromMap(rows.first);
  }

  /// Gastos entre duas datas: [de] incluída, [ate] excluída.
  Future<List<Gasto>> gastosEntre(DateTime de, DateTime ate, {int? categoriaId}) async {
    final rows = await ex.query(
      'gasto',
      where:
          'data_hora >= ? AND data_hora < ?${categoriaId != null ? ' AND categoria_id = ?' : ''}',
      whereArgs: [de.toIso8601String(), ate.toIso8601String(), ?categoriaId],
      orderBy: 'data_hora DESC',
    );
    return rows.map(Gasto.fromMap).toList();
  }

  Future<List<Gasto>> gastosDoDia(DateTime dia) {
    final d = soData(dia);
    return gastosEntre(d, d.add(const Duration(days: 1)));
  }

  Future<List<Gasto>> gastosDoMes(int mesId) async {
    final rows = await ex.query(
      'gasto',
      where: 'mes_id = ?',
      whereArgs: [mesId],
      orderBy: 'data_hora DESC',
    );
    return rows.map(Gasto.fromMap).toList();
  }

  Future<List<Gasto>> todosGastos() async {
    final rows = await ex.query('gasto', orderBy: 'data_hora DESC');
    return rows.map(Gasto.fromMap).toList();
  }

  Future<int> somaGastosDoMes(int mesId) async {
    final r = await ex.rawQuery('SELECT COALESCE(SUM(valor),0) s FROM gasto WHERE mes_id = ?', [
      mesId,
    ]);
    return r.first['s'] as int;
  }

  /// Total gasto por categoria num mês: {categoriaId: total}.
  Future<Map<int, int>> totaisPorCategoria(int mesId) async {
    final r = await ex.rawQuery(
      'SELECT categoria_id c, SUM(valor) s FROM gasto WHERE mes_id = ? GROUP BY categoria_id',
      [mesId],
    );
    return {for (final x in r) x['c'] as int: x['s'] as int};
  }

  // ───────────────────────── Botões rápidos ─────────────────────────

  Future<List<BotaoRapido>> botoes() async {
    final rows = await ex.query('botao_rapido', orderBy: 'ordem');
    return rows.map(BotaoRapido.fromMap).toList();
  }

  Future<BotaoRapido?> botaoPorId(int id) async {
    final rows = await ex.query('botao_rapido', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : BotaoRapido.fromMap(rows.first);
  }

  Future<int> inserirBotao(BotaoRapido b) => ex.insert('botao_rapido', b.toMap());

  Future<void> atualizarBotao(BotaoRapido b) =>
      ex.update('botao_rapido', b.toMap(), where: 'id = ?', whereArgs: [b.id]);

  Future<void> apagarBotao(int id) => ex.delete('botao_rapido', where: 'id = ?', whereArgs: [id]);

  Future<void> reordenarBotoes(List<int> ids) async {
    final b = ex.batch();
    for (var i = 0; i < ids.length; i++) {
      b.update('botao_rapido', {'ordem': i}, where: 'id = ?', whereArgs: [ids[i]]);
    }
    await b.commit(noResult: true);
  }

  // ───────────────────────── Metas ─────────────────────────

  Future<List<Meta>> metas() async {
    final rows = await ex.query('meta', orderBy: 'concluida, id');
    return rows.map(Meta.fromMap).toList();
  }

  Future<int> inserirMeta(Meta m) => ex.insert('meta', m.toMap());

  Future<void> atualizarMeta(Meta m) =>
      ex.update('meta', m.toMap(), where: 'id = ?', whereArgs: [m.id]);

  Future<void> apagarMeta(int id) async {
    await ex.delete('movimento_meta', where: 'meta_id = ?', whereArgs: [id]);
    await ex.delete('meta', where: 'id = ?', whereArgs: [id]);
  }

  /// Depósito (valor positivo) ou retirada (negativo) numa meta.
  Future<void> movimentarMeta(int metaId, int valor, String motivo, int mesId) async {
    await transacao((r) async {
      final t = r.ex;
      await t.insert(
        'movimento_meta',
        r._t({
          'meta_id': metaId,
          'mes_id': mesId,
          'valor': valor,
          'data': DateTime.now().toIso8601String(),
          'motivo': motivo,
        }),
      );
      await t.rawUpdate('UPDATE meta SET valor_atual = MAX(0, valor_atual + ?) WHERE id = ?', [
        valor,
        metaId,
      ]);
    });
  }

  Future<List<Movimento>> movimentosMeta(int metaId) async {
    final rows = await ex.query(
      'movimento_meta',
      where: 'meta_id = ?',
      whereArgs: [metaId],
      orderBy: 'data DESC',
    );
    return rows.map(Movimento.fromMap).toList();
  }

  /// Saldo líquido enviado para metas num mês (depósitos − retiradas).
  Future<int> liquidoMetasNoMes(int mesId) async {
    final r = await ex.rawQuery(
      'SELECT COALESCE(SUM(valor),0) s FROM movimento_meta WHERE mes_id = ?',
      [mesId],
    );
    return r.first['s'] as int;
  }

  // ───────────────────────── Reserva ─────────────────────────

  Future<int> saldoReserva() async {
    final r = await ex.rawQuery('SELECT COALESCE(SUM(valor),0) s FROM movimento_reserva');
    return r.first['s'] as int;
  }

  Future<void> movimentarReserva(int valor, String motivo, int mesId) => ex.insert(
    'movimento_reserva',
    _t({
      'mes_id': mesId,
      'valor': valor,
      'data': DateTime.now().toIso8601String(),
      'motivo': motivo,
    }),
  );

  Future<List<Movimento>> movimentosReserva() async {
    final rows = await ex.query('movimento_reserva', orderBy: 'data DESC');
    return rows.map(Movimento.fromMap).toList();
  }

  /// Depósitos na reserva feitos num mês (só os positivos: as retiradas
  /// entram no mês como "entrada" do tipo reserva_retirada).
  Future<int> depositosReservaNoMes(int mesId) async {
    final r = await ex.rawQuery(
      'SELECT COALESCE(SUM(valor),0) s FROM movimento_reserva WHERE mes_id = ? AND valor > 0',
      [mesId],
    );
    return r.first['s'] as int;
  }

  // ───────────────────────── Despesas fixas ─────────────────────────

  Future<List<DespesaFixa>> despesasFixas() async {
    final rows = await ex.query('despesa_fixa', where: 'ativa = 1', orderBy: 'id');
    return rows.map(DespesaFixa.fromMap).toList();
  }

  Future<int> inserirDespesaFixa(DespesaFixa d) => ex.insert('despesa_fixa', d.toMap());

  Future<void> atualizarDespesaFixa(DespesaFixa d) =>
      ex.update('despesa_fixa', d.toMap(), where: 'id = ?', whereArgs: [d.id]);

  Future<void> apagarDespesaFixa(int id) =>
      ex.update('despesa_fixa', {'ativa': 0}, where: 'id = ?', whereArgs: [id]);

  Future<List<FixaMes>> fixasDoMes(int mesId) async {
    final rows = await ex.query('fixa_mes', where: 'mes_id = ?', whereArgs: [mesId], orderBy: 'id');
    return rows.map(FixaMes.fromMap).toList();
  }

  /// Cria as despesas fixas do mês (a partir das despesas configuradas),
  /// se ainda não existirem. Devolve o total separado.
  Future<int> gerarFixasDoMes(int mesId) async {
    final existentes = await fixasDoMes(mesId);
    final ids = existentes.map((e) => e.despesaFixaId).toSet();
    var total = 0;
    for (final d in await despesasFixas()) {
      if (ids.contains(d.id)) continue;
      await ex.insert(
        'fixa_mes',
        _t({
          'mes_id': mesId,
          'despesa_fixa_id': d.id,
          'nome': d.nome,
          'valor': d.valor,
          'paga': 0,
          'categoria_id': d.categoriaId,
          'dia_vencimento': d.diaVencimento,
          'prioridade': d.prioritario ? 1 : 0,
        }),
      );
      total += d.valor;
    }
    return total;
  }

  Future<void> marcarFixa(int fixaId, {required bool paga, int? gastoId}) => ex.update(
    'fixa_mes',
    {'paga': paga ? 1 : 0, 'gasto_id': gastoId},
    where: 'id = ?',
    whereArgs: [fixaId],
  );

  /// Total das fixas por pagar no mês (as pagas já estão nos gastos).
  Future<int> fixasPorPagar(int mesId) async {
    final r = await ex.rawQuery(
      'SELECT COALESCE(SUM(valor),0) s FROM fixa_mes WHERE mes_id = ? AND paga = 0',
      [mesId],
    );
    return r.first['s'] as int;
  }

  // ───────────────────────── Dias marcados ─────────────────────────

  Future<void> marcarDia(DateTime d, String tipo, bool marcado) async {
    if (marcado) {
      await ex.insert('dia_marcado', {
        'data': chaveData(d),
        'tipo': tipo,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await ex.delete(
        'dia_marcado',
        where: 'data = ? AND tipo = ?',
        whereArgs: [chaveData(d), tipo],
      );
    }
  }

  /// {tipo: {chaves de data}} entre duas datas.
  Future<Map<String, Set<String>>> diasMarcados(DateTime de, DateTime ate) async {
    final rows = await ex.query(
      'dia_marcado',
      where: 'data >= ? AND data <= ?',
      whereArgs: [chaveData(de), chaveData(ate)],
    );
    final m = <String, Set<String>>{};
    for (final r in rows) {
      m.putIfAbsent(r['tipo'] as String, () => {}).add(r['data'] as String);
    }
    return m;
  }

  // ───────────────────────── Modo Pausa ─────────────────────────

  Future<void> registarPausa(int valor, String resultado, String? motivo) => ex.insert(
    'pausa_internet',
    _t({
      'data_hora': DateTime.now().toIso8601String(),
      'valor': valor,
      'resultado': resultado,
      'motivo': motivo,
    }),
  );

  Future<int> poupadoComPausa({DateTime? de, DateTime? ate}) async {
    final r = await ex.rawQuery(
      "SELECT COALESCE(SUM(valor),0) s FROM pausa_internet WHERE resultado = 'desistiu'"
      "${de != null ? ' AND data_hora >= ? AND data_hora < ?' : ''}",
      [if (de != null) de.toIso8601String(), if (de != null) ate!.toIso8601String()],
    );
    return r.first['s'] as int;
  }

  Future<int> desistenciasEntre(DateTime de, DateTime ate) async {
    final r = await ex.rawQuery(
      "SELECT COUNT(*) n FROM pausa_internet WHERE resultado = 'desistiu' AND data_hora >= ? AND data_hora < ?",
      [de.toIso8601String(), ate.toIso8601String()],
    );
    return r.first['n'] as int;
  }

  // ───────────────────────── Pontuação e conquistas ─────────────────────────

  Future<void> gravarPontuacao(PontuacaoDia p, int limiteDia) => ex.insert('pontuacao_dia', {
    'data': chaveData(p.data),
    'pontos_internet': p.internet,
    'pontos_orcamento': p.orcamento,
    'pontos_registo': p.registo,
    'pontos_pausa': p.pausa,
    'total': p.total,
    'limite_dia': limiteDia,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<List<PontuacaoDia>> pontuacoes(DateTime de, DateTime ate) async {
    final rows = await ex.query(
      'pontuacao_dia',
      where: 'data >= ? AND data <= ?',
      whereArgs: [chaveData(de), chaveData(ate)],
      orderBy: 'data',
    );
    return rows.map(PontuacaoDia.fromMap).toList();
  }

  Future<String?> ultimaPontuacao() async {
    final r = await ex.rawQuery('SELECT MAX(data) d FROM pontuacao_dia');
    return r.first['d'] as String?;
  }

  Future<int?> ultimoLimiteDia() async {
    final r = await ex.query(
      'pontuacao_dia',
      columns: ['limite_dia'],
      orderBy: 'data DESC',
      limit: 1,
    );
    return r.isEmpty ? null : r.first['limite_dia'] as int?;
  }

  Future<List<Conquista>> conquistas() async {
    final rows = await ex.query('conquista');
    return rows.map(Conquista.fromMap).toList();
  }

  /// Desbloqueia uma conquista. Devolve verdadeiro se foi desbloqueada agora.
  Future<bool> desbloquear(String id) async {
    final n = await ex.update(
      'conquista',
      {'desbloqueada_em': DateTime.now().toIso8601String()},
      where: 'id = ? AND desbloqueada_em IS NULL',
      whereArgs: [id],
    );
    return n > 0;
  }

  // ───────────────────────── "Separar para mim" ─────────────────────────

  Future<void> registarSeparacao(int mesId, int reserva, int metas, bool naoConsegui) => ex.insert(
    'separacao_salario',
    _t({
      'mes_id': mesId,
      'data': DateTime.now().toIso8601String(),
      'reserva': reserva,
      'metas': metas,
      'nao_consegui': naoConsegui ? 1 : 0,
    }),
  );

  Future<int> mesesSemSeparar() async {
    final r = await ex.rawQuery(
      'SELECT COUNT(DISTINCT mes_id) n FROM separacao_salario WHERE nao_consegui = 1',
    );
    return r.first['n'] as int;
  }

  // ───────────────────────── Backup ─────────────────────────

  Future<Map<String, List<Map<String, Object?>>>> exportarTudo() async {
    final out = <String, List<Map<String, Object?>>>{};
    for (final t in tabelas) {
      out[t] = await ex.query(t);
    }
    return out;
  }

  /// Substitui TODOS os dados pelos do backup, numa só transação:
  /// se alguma linha falhar, nada é alterado. Colunas desconhecidas
  /// (de versões futuras) são ignoradas e as que faltam recebem o padrão.
  Future<void> importarTudo(Map<String, dynamic> dados) async {
    await transacao((r) async {
      final t = r.ex;
      for (final tab in tabelas) {
        final conhecidas = esquema[tab]!.map((c) => c.$1).toSet();
        await t.delete(tab);
        final linhas = (dados[tab] as List?) ?? const [];
        for (final l in linhas) {
          final linha = Map<String, Object?>.from(l as Map)
            ..removeWhere((k, _) => !conhecidas.contains(k));
          await t.insert(tab, linha, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
      await preencherEmojis(t);
    });
  }

  /// Apaga tudo e volta aos dados iniciais.
  Future<void> apagarTudo() async {
    await transacao((r) async {
      final t = r.ex;
      for (final tab in tabelas) {
        await t.delete(tab);
      }
      await t.execute("DELETE FROM sqlite_sequence");
      await semearDados(t);
    });
  }

  /// Número de linhas por tabela.
  Future<Map<String, int>> contagens() async {
    final out = <String, int>{};
    for (final t in tabelas) {
      final r = await ex.rawQuery('SELECT COUNT(*) n FROM $t');
      out[t] = r.first['n'] as int;
    }
    return out;
  }
}
