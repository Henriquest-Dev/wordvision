// Testes da proteção dos dados: verificação/reparação das tabelas,
// transações atómicas, migração de versão e importação de backups antigos.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:saldo_mais/database/db.dart';
import 'package:saldo_mais/database/repo.dart';
import 'package:saldo_mais/models/models.dart';
import 'package:saldo_mais/services/app_state.dart';
import 'package:saldo_mais/services/integridade.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<Database> _novaBd() =>
    abrirBaseDados(fabrica: databaseFactoryFfi, caminho: inMemoryDatabasePath);

void main() {
  sqfliteFfiInit();

  test('base de dados nova passa em todas as verificações', () async {
    final db = await _novaBd();
    final r = await verificarEReparar(db);
    expect(r.tudoOk, isTrue, reason: r.verificacoes.where((v) => !v.ok).map((v) => v.nome).join());
    expect(r.contagens.keys.toSet(), esquema.keys.toSet());
    expect(r.contagens['categoria'], 8);
    expect(r.contagens['botao_rapido'], 6);
    // Emojis preenchidos desde o início.
    final cats = await Repo(db).categorias();
    expect(cats.every((c) => c.emoji.isNotEmpty), isTrue);
    expect(cats.firstWhere((c) => c.sistema == Sistema.internet).emoji, '📶');
  });

  test('repara tabelas, colunas, ligações e valores danificados', () async {
    final db = await _novaBd();
    final s = AppState(Repo(db), relogio: () => DateTime(2026, 11, 30, 9));
    await s.carregar();
    await s.receberSalario(5000);
    await s.guardarMeta(Meta(nome: 'Roupa', valorAlvo: 5000));
    await s.depositarMeta(s.metas.first, 700);
    await s.alternarFixa(s.fixasMes.first); // paga a fixa (cria um gasto)

    // Danos:
    await db.execute('DROP TABLE conquista'); // tabela apagada
    await db.execute('ALTER TABLE botao_rapido DROP COLUMN emoji'); // coluna apagada
    await db.delete('config', where: "chave = 'salario'"); // definição em falta
    await db.delete('categoria', where: "sistema = 'internet'"); // categoria base apagada
    await db.insert('gasto', {
      'mes_id': s.mes.id,
      'categoria_id': 999, // categoria inexistente
      'valor': 30,
      'data_hora': DateTime(2026, 11, 30, 10).toIso8601String(),
    });
    await db.insert('gasto', {
      'mes_id': s.mes.id,
      'categoria_id': 1,
      'valor': 0, // valor inválido
      'data_hora': DateTime(2026, 11, 30, 10).toIso8601String(),
    });
    await db.insert('mes', {'ano': 2026, 'mes': 10, 'inicio': '2026-10-30', 'fechado': 0});
    await db.update('meta', {'valor_atual': 123}); // desvio do saldo da meta
    await db.delete('gasto', where: 'descricao LIKE ?', whereArgs: ['Casa%']); // gasto da fixa

    final r = await verificarEReparar(db);
    expect(r.tudoOk, isFalse);
    final reparadas = {for (final v in r.verificacoes.where((v) => !v.ok)) v.nome};
    expect(
      reparadas,
      containsAll([
        'Tabelas (${esquema.length})',
        'Colunas',
        'Definições',
        'Categorias base',
        'Ligações a categorias',
        'Mês aberto',
        'Saldos das metas',
        'Despesas fixas',
        'Valores',
        'Conquistas',
      ]),
    );

    // Tudo coerente depois da reparação.
    expect((await db.query('conquista')).length, conquistasBase.length);
    expect(await colunasDe(db, 'botao_rapido'), contains('emoji'));
    expect((await db.query('config', where: "chave = 'salario'")).single['valor'], '5000');
    expect(await Repo(db).categoriaSistema(Sistema.internet), isNotNull);
    expect((await db.query('mes', where: 'fechado = 0')).length, 1);
    expect((await db.query('meta')).single['valor_atual'], 700);
    expect((await db.query('fixa_mes')).single['paga'], 0);
    final idsCat = (await db.query('categoria')).map((c) => c['id']).toSet();
    final gastos = await db.query('gasto');
    expect(gastos.every((g) => idsCat.contains(g['categoria_id'])), isTrue);
    expect(gastos.every((g) => (g['valor'] as int) > 0), isTrue);

    // Uma segunda verificação já não encontra nada.
    expect((await verificarEReparar(db)).tudoOk, isTrue);

    // E o app volta a carregar normalmente.
    await s.carregar();
    expect(s.catInternet, isNotNull);
  });

  test('transação: se um passo falhar, nada fica gravado', () async {
    final db = await _novaBd();
    final repo = Repo(db);
    final antes = (await db.query('gasto')).length;
    await expectLater(
      repo.transacao((r) async {
        await r.inserirGasto(
          Gasto(mesId: 1, categoriaId: 1, descricao: 'x', valor: 50, dataHora: DateTime.now()),
        );
        throw StateError('falha a meio');
      }),
      throwsStateError,
    );
    expect((await db.query('gasto')).length, antes);
  });

  test('migração da versão 1 para a 2 acrescenta os emojis', () async {
    final dir = await Directory.systemTemp.createTemp('saldo_mig');
    final caminho = '${dir.path}/v1.db';
    // Cria uma base de dados "antiga" (versão 1, sem colunas de emoji).
    final v1 = await databaseFactoryFfi.openDatabase(
      caminho,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await criarTabelas(db);
          await semearDados(db);
          for (final t in ['categoria', 'botao_rapido', 'meta']) {
            await db.execute('ALTER TABLE $t DROP COLUMN emoji');
          }
        },
      ),
    );
    await v1.insert('meta', {'nome': 'Portátil', 'valor_alvo': 20000, 'icone': 'portatil'});
    await v1.close();

    final db = await abrirBaseDados(fabrica: databaseFactoryFfi, caminho: caminho);
    expect(await db.getVersion(), versaoEsquema);
    final repo = Repo(db);
    expect((await repo.categorias()).firstWhere((c) => c.nome == 'Casa').emoji, '🏠');
    expect((await repo.metas()).single.emoji, '💻');
    expect((await repo.botoes()).every((b) => b.emoji.isNotEmpty), isTrue);
    await db.close();
    await dir.delete(recursive: true);
  });

  test('importa backup antigo (sem emojis) e ignora colunas desconhecidas', () async {
    final db = await _novaBd();
    final repo = Repo(db);
    final dados = await repo.exportarTudo();
    final antigo = {
      for (final e in dados.entries)
        e.key: [
          for (final l in e.value)
            {
              ...Map.of(l)..remove('emoji'),
              if (e.key == 'gasto') 'coluna_do_futuro': 'x',
            },
        ],
    };
    await repo.importarTudo(antigo);
    expect((await repo.categorias()).every((c) => c.emoji.isNotEmpty), isTrue);
    expect((await verificarEReparar(db)).tudoOk, isTrue);
  });
}
