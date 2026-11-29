// Proteção dos dados (tudo fica APENAS na memória do telemóvel):
//  1. verificarEReparar(): confirma e repara as tabelas em cada arranque;
//  2. cópias automáticas diárias (.json) na pasta privada do app (últimas 7);
//  3. abrirBaseDadosSegura(): se a base de dados estiver corrompida,
//     guarda o ficheiro danificado à parte e recupera a cópia mais recente.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../database/db.dart';
import '../database/repo.dart';
import '../models/config.dart';
import '../models/models.dart';
import '../utils/formato.dart';

/// Resultado de uma verificação.
class Verificacao {
  final String nome;
  final bool ok;

  /// Descrição do que foi reparado (vazio se estava tudo bem).
  final String detalhe;
  const Verificacao(this.nome, this.ok, [this.detalhe = '']);
}

class RelatorioIntegridade {
  final List<Verificacao> verificacoes;
  final Map<String, int> contagens;
  final DateTime quando;
  RelatorioIntegridade(this.verificacoes, this.contagens, this.quando);

  int get reparacoes => verificacoes.where((v) => !v.ok).length;
  bool get tudoOk => reparacoes == 0;
}

/// Verifica a estrutura e a coerência dos dados e repara o que encontrar.
/// Corre numa transação: as reparações ficam todas gravadas ou nenhuma.
Future<RelatorioIntegridade> verificarEReparar(Database db) async {
  final v = <Verificacao>[];

  // 0. Integridade física do ficheiro SQLite.
  final ic = await db.rawQuery('PRAGMA integrity_check');
  final icOk = ic.isNotEmpty && ic.first.values.first == 'ok';
  v.add(Verificacao('Ficheiro da base de dados', icOk, icOk ? '' : 'integrity_check falhou'));

  await Repo(db).transacao((r) async {
    final t = r.ex;

    // 1. Tabelas, colunas e índices de acordo com o esquema.
    final existentes = (await t.rawQuery("SELECT name FROM sqlite_master WHERE type = 'table'"))
        .map((e) => e['name'] as String)
        .toSet();
    final criadas = <String>[];
    final colunasNovas = <String>[];
    for (final tab in esquema.keys) {
      if (!existentes.contains(tab)) {
        await t.execute(sqlCriarTabela(tab));
        criadas.add(tab);
        continue;
      }
      final cols = await colunasDe(t, tab);
      for (final (nome, def) in esquema[tab]!) {
        if (cols.contains(nome)) continue;
        await t.execute('ALTER TABLE $tab ADD COLUMN $nome ${_defParaAdicionar(def)}');
        colunasNovas.add('$tab.$nome');
      }
    }
    for (final e in indices.entries) {
      await t.execute('CREATE INDEX IF NOT EXISTS ${e.key} ON ${e.value}');
    }
    v.add(
      Verificacao(
        'Tabelas (${esquema.length})',
        criadas.isEmpty,
        criadas.isEmpty ? '' : 'Recriadas: ${criadas.join(', ')}',
      ),
    );
    v.add(
      Verificacao(
        'Colunas',
        colunasNovas.isEmpty,
        colunasNovas.isEmpty ? '' : 'Adicionadas: ${colunasNovas.join(', ')}',
      ),
    );

    // 2. Configurações em falta.
    final chaves = (await t.query('config', columns: ['chave'])).map((e) => e['chave']).toSet();
    final faltam = Config.padrao.keys.where((k) => !chaves.contains(k)).toList();
    for (final k in faltam) {
      await t.insert('config', {'chave': k, 'valor': Config.padrao[k]});
    }
    v.add(
      Verificacao(
        'Definições',
        faltam.isEmpty,
        faltam.isEmpty ? '' : '${faltam.length} definição(ões) repostas com o valor padrão',
      ),
    );

    // 3. Categorias de sistema (Casa, Transporte, Comida, Internet) e "Outros".
    const sistema = {
      Sistema.casa: ('Casa', 'casa', 0xFF2A1A66, TipoCategoria.fixa),
      Sistema.transporte: ('Transporte', 'transporte', 0xFF1E88E5, TipoCategoria.diaria),
      Sistema.comida: ('Comida', 'comida', 0xFFEF6C00, TipoCategoria.diaria),
      Sistema.internet: ('Internet', 'internet', 0xFF6C3DF4, TipoCategoria.variavel),
    };
    final repostas = <String>[];
    for (final e in sistema.entries) {
      final ex = await t.query('categoria', where: 'sistema = ?', whereArgs: [e.key], limit: 1);
      if (ex.isNotEmpty) continue;
      final (nome, ic, cor, tipo) = e.value;
      await t.insert('categoria', {
        'nome': nome,
        'icone': ic,
        'emoji': emojiPorIcone[ic] ?? '📦',
        'cor': cor,
        'tipo': tipo,
        'ativa': 1,
        'sistema': e.key,
      });
      repostas.add(nome);
    }
    v.add(
      Verificacao(
        'Categorias base',
        repostas.isEmpty,
        repostas.isEmpty ? '' : 'Repostas: ${repostas.join(', ')}',
      ),
    );

    // 4. Registos que apontam para categorias que já não existem → "Outros".
    final idsCat = (await t.query('categoria', columns: ['id'])).map((e) => e['id']).toSet();
    final outros = await _categoriaOutros(t);
    var orfaos = 0;
    for (final tab in ['gasto', 'botao_rapido', 'despesa_fixa', 'fixa_mes']) {
      final linhas = await t.query(tab, columns: ['id', 'categoria_id']);
      for (final l in linhas) {
        if (!idsCat.contains(l['categoria_id'])) {
          await t.update(tab, {'categoria_id': outros}, where: 'id = ?', whereArgs: [l['id']]);
          orfaos++;
        }
      }
    }
    v.add(
      Verificacao(
        'Ligações a categorias',
        orfaos == 0,
        orfaos == 0 ? '' : '$orfaos registo(s) movidos para "Outros"',
      ),
    );

    // 5. Exatamente um mês aberto.
    final abertos = await t.query('mes', where: 'fechado = 0', orderBy: 'id DESC');
    var detalheMes = '';
    if (abertos.length > 1) {
      for (final m in abertos.skip(1)) {
        await t.update('mes', {'fechado': 1}, where: 'id = ?', whereArgs: [m['id']]);
      }
      detalheMes = '${abertos.length - 1} mês(es) antigo(s) fechado(s)';
    }
    v.add(Verificacao('Mês aberto', abertos.length <= 1, detalheMes));

    // 6. Movimentos de metas apagadas.
    final semMeta = await t.rawDelete(
      'DELETE FROM movimento_meta WHERE meta_id NOT IN (SELECT id FROM meta)',
    );
    v.add(
      Verificacao(
        'Movimentos de metas',
        semMeta == 0,
        semMeta == 0 ? '' : '$semMeta movimento(s) sem meta removidos',
      ),
    );

    // 7. Valor de cada meta = soma dos seus movimentos (corrige desvios).
    final metas = await t.query('meta');
    var corrigidas = 0;
    for (final m in metas) {
      if ((m['concluida'] as int) == 1) continue;
      final soma =
          (await t.rawQuery(
                'SELECT COALESCE(SUM(valor),0) s FROM movimento_meta WHERE meta_id = ?',
                [m['id']],
              )).first['s']
              as int;
      final certo = soma < 0 ? 0 : soma;
      if (certo != m['valor_atual']) {
        await t.update('meta', {'valor_atual': certo}, where: 'id = ?', whereArgs: [m['id']]);
        corrigidas++;
      }
    }
    v.add(
      Verificacao(
        'Saldos das metas',
        corrigidas == 0,
        corrigidas == 0 ? '' : '$corrigidas meta(s) recalculadas',
      ),
    );

    // 8. Despesas fixas marcadas "pagas" cujo gasto foi apagado.
    final fixasSemGasto = await t.rawUpdate(
      'UPDATE fixa_mes SET paga = 0, gasto_id = NULL '
      'WHERE paga = 1 AND gasto_id IS NOT NULL AND gasto_id NOT IN (SELECT id FROM gasto)',
    );
    v.add(
      Verificacao(
        'Despesas fixas',
        fixasSemGasto == 0,
        fixasSemGasto == 0 ? '' : '$fixasSemGasto voltaram a "por pagar"',
      ),
    );

    // 9. Valores inválidos (negativos ou zero) em gastos e entradas.
    final invalidos =
        await t.rawDelete('DELETE FROM gasto WHERE valor <= 0') +
        await t.rawDelete('DELETE FROM entrada WHERE valor <= 0');
    v.add(
      Verificacao(
        'Valores',
        invalidos == 0,
        invalidos == 0 ? '' : '$invalidos registo(s) com valor inválido removidos',
      ),
    );

    // 10. Conquistas e emojis.
    final conq = (await t.query('conquista', columns: ['id'])).map((e) => e['id']).toSet();
    var novas = 0;
    for (final c in conquistasBase) {
      if (!conq.contains(c.$1)) {
        await t.insert('conquista', {'id': c.$1, 'nome': c.$2, 'descricao': c.$3});
        novas++;
      }
    }
    v.add(Verificacao('Conquistas', novas == 0, novas == 0 ? '' : '$novas reposta(s)'));
    await preencherEmojis(t);

    await t.insert('config', {
      'chave': 'ultima_verificacao',
      'valor': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  });

  return RelatorioIntegridade(v, await Repo(db).contagens(), DateTime.now());
}

/// Ao adicionar uma coluna em falta, o SQLite não aceita NOT NULL sem DEFAULT
/// nem PRIMARY KEY: relaxa a definição nesses casos.
String _defParaAdicionar(String def) {
  var d = def.replaceAll('PRIMARY KEY', '').replaceAll('AUTOINCREMENT', '');
  if (d.contains('NOT NULL') && !d.contains('DEFAULT')) {
    d = d.replaceAll('NOT NULL', d.contains('TEXT') ? "NOT NULL DEFAULT ''" : 'NOT NULL DEFAULT 0');
  }
  return d.trim();
}

Future<int> _categoriaOutros(DatabaseExecutor t) async {
  final r = await t.query('categoria', where: "icone = 'outros'", limit: 1);
  if (r.isNotEmpty) return r.first['id'] as int;
  return t.insert('categoria', {
    'nome': 'Outros',
    'icone': 'outros',
    'emoji': '📦',
    'cor': 0xFF6D4C41,
    'tipo': TipoCategoria.variavel,
    'ativa': 1,
  });
}

// ───────────────────────── Cópias automáticas locais ─────────────────────────

class CopiasLocais {
  CopiasLocais._();

  static const maxCopias = 7;

  /// Pasta privada do app (não aparece na galeria nem noutras apps).
  static Future<Directory> pasta() async {
    final base = await getApplicationSupportDirectory();
    final d = Directory(p.join(base.path, 'copias'));
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  /// Cópias existentes, da mais recente para a mais antiga.
  static Future<List<File>> listar() async {
    final d = await pasta();
    final f = d.listSync().whereType<File>().where((e) => e.path.endsWith('.json')).toList()
      ..sort((a, b) => b.path.compareTo(a.path));
    return f;
  }

  /// Guarda uma cópia (no máximo uma por dia, salvo [forcar]) e apaga as antigas.
  static Future<File?> guardar(Repo repo, {bool forcar = false}) async {
    try {
      final d = await pasta();
      final hoje = chaveData(DateTime.now());
      final ficheiro = File(p.join(d.path, 'saldo_auto_$hoje.json'));
      if (ficheiro.existsSync() && !forcar) return null;
      final dados = await repo.exportarTudo();
      final json = jsonEncode({
        'app': 'saldo_mais',
        'versao': versaoEsquema,
        'exportado_em': DateTime.now().toIso8601String(),
        'tabelas': dados,
      });
      // Escreve primeiro num temporário e só depois substitui (escrita atómica).
      final tmp = File('${ficheiro.path}.tmp');
      await tmp.writeAsString(json, flush: true);
      await tmp.rename(ficheiro.path);
      final todas = await listar();
      for (final velha in todas.skip(maxCopias)) {
        await velha.delete();
      }
      return ficheiro;
    } catch (e) {
      debugPrint('Cópia automática falhou: $e');
      return null;
    }
  }

  static Future<Map<String, dynamic>> ler(File f) async {
    final raiz = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
    if (raiz['app'] != 'saldo_mais') throw const FormatException('Não é uma cópia do Saldo+');
    return raiz['tabelas'] as Map<String, dynamic>;
  }
}

/// Abre a base de dados com proteção contra corrupção:
/// se não abrir ou falhar o integrity_check, o ficheiro danificado é
/// guardado como "saldo_mais.db.danificado-<data>" e os dados são
/// recuperados da cópia automática mais recente.
Future<(Database, String?)> abrirBaseDadosSegura() async {
  final caminho = await caminhoBaseDados();
  try {
    final db = await abrirBaseDados();
    final ic = await db.rawQuery('PRAGMA integrity_check');
    if (ic.isNotEmpty && ic.first.values.first == 'ok') return (db, null);
    await db.close();
  } catch (e) {
    debugPrint('Base de dados não abriu: $e');
  }

  // Recuperação.
  final carimbo = DateTime.now().millisecondsSinceEpoch;
  for (final suf in ['', '-wal', '-shm']) {
    final f = File('$caminho$suf');
    if (f.existsSync()) await f.rename('$caminho$suf.danificado-$carimbo');
  }
  final db = await abrirBaseDados();
  final copias = await CopiasLocais.listar();
  for (final c in copias) {
    try {
      await Repo(db).importarTudo(await CopiasLocais.ler(c));
      return (db, 'Recuperámos os teus dados da cópia de ${p.basename(c.path).substring(11, 21)}.');
    } catch (e) {
      debugPrint('Cópia ${c.path} inválida: $e');
    }
  }
  return (db, 'A base de dados estava danificada e não havia cópias. Começámos de novo.');
}
