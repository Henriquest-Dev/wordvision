// Criação e abertura da base de dados SQLite local.
// Tudo fica guardado apenas no telemóvel; não há servidor.
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/config.dart';
import '../models/models.dart';

/// Versão do esquema. Cada subida tem uma migração em [_migrar].
const versaoEsquema = 3;
const nomeFicheiroDb = 'saldo_mais.db';

/// Abre (ou cria) a base de dados do app, com gravação segura:
/// - WAL (journal_mode) protege contra cortes de energia a meio de uma escrita;
/// - synchronous=FULL garante que cada transação confirmada fica no disco.
Future<Database> abrirBaseDados({DatabaseFactory? fabrica, String? caminho}) async {
  final f = fabrica ?? databaseFactory;
  final path = caminho ?? await caminhoBaseDados(f);
  return f.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: versaoEsquema,
      singleInstance: caminho == null,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
        if (caminho != inMemoryDatabasePath) {
          await db.rawQuery('PRAGMA journal_mode = WAL');
        }
        await db.execute('PRAGMA synchronous = FULL');
      },
      onCreate: (db, v) async {
        await criarTabelas(db);
        await semearDados(db);
      },
      onUpgrade: (db, de, para) => _migrar(db, de, para),
    ),
  );
}

Future<String> caminhoBaseDados([DatabaseFactory? fabrica]) async =>
    p.join(await (fabrica ?? databaseFactory).getDatabasesPath(), nomeFicheiroDb);

/// Migrações de esquema, aplicadas por ordem dentro de uma transação.
Future<void> _migrar(Database db, int de, int para) async {
  await db.transaction((t) async {
    // v3: ações (desfazer), emergências, prioridade/data dos pagamentos.
    // A sincronização cria tabelas e colunas em falta a partir do esquema.
    await sincronizarEsquema(t);
    if (de < 2) {
      // v2: emojis em categorias, botões rápidos e metas.
      for (final tab in ['categoria', 'botao_rapido', 'meta']) {
        final cols = await colunasDe(t, tab);
        if (!cols.contains('emoji')) {
          await t.execute("ALTER TABLE $tab ADD COLUMN emoji TEXT NOT NULL DEFAULT ''");
        }
      }
      await preencherEmojis(t);
    }
  });
}

/// Nomes das colunas atuais de uma tabela.
Future<Set<String>> colunasDe(DatabaseExecutor db, String tabela) async {
  final r = await db.rawQuery('PRAGMA table_info($tabela)');
  return r.map((c) => c['name'] as String).toSet();
}

/// Emojis padrão para linhas antigas (sem emoji).
Future<void> preencherEmojis(DatabaseExecutor db) async {
  for (final e in emojiPorIcone.entries) {
    await db.update(
      'categoria',
      {'emoji': e.value},
      where: "icone = ? AND (emoji IS NULL OR emoji = '')",
      whereArgs: [e.key],
    );
    await db.update(
      'meta',
      {'emoji': e.value},
      where: "icone = ? AND (emoji IS NULL OR emoji = '')",
      whereArgs: [e.key],
    );
  }
  await db.rawUpdate("""UPDATE botao_rapido SET emoji = COALESCE(
      (SELECT c.emoji FROM categoria c WHERE c.id = botao_rapido.categoria_id), '📌')
      WHERE emoji IS NULL OR emoji = ''""");
  await db.rawUpdate("UPDATE meta SET emoji = '🎯' WHERE emoji IS NULL OR emoji = ''");
  await db.rawUpdate("UPDATE categoria SET emoji = '📦' WHERE emoji IS NULL OR emoji = ''");
}

/// Emoji sugerido para cada ícone antigo.
const emojiPorIcone = {
  'casa': '🏠',
  'transporte': '🚌',
  'comida': '🍔',
  'internet': '📶',
  'lazer': '🎮',
  'roupa': '👕',
  'escola': '📚',
  'outros': '📦',
  'pao': '🥖',
  'bebida': '🧃',
  'saude': '💊',
  'telefone': '📱',
  'presente': '🎁',
  'compras': '🛍️',
  'energia': '⚡',
  'agua': '💧',
  'trabalho': '💼',
  'portatil': '💻',
  'viagem': '✈️',
  'estrela': '⭐',
  'cofre': '🐷',
  'moto': '🏍️',
  'cabelo': '💈',
  'musica': '🎧',
  'emergencia': '🚨',
};

/// Esquema declarativo: tabela → colunas (nome, definição) e restrições extra.
/// É a fonte única usada para criar as tabelas e para as verificar/reparar.
const esquema = <String, List<(String, String)>>{
  'config': [('chave', 'TEXT PRIMARY KEY'), ('valor', 'TEXT')],
  'mes': [
    ('id', 'INTEGER PRIMARY KEY AUTOINCREMENT'),
    ('ano', 'INTEGER NOT NULL'),
    ('mes', 'INTEGER NOT NULL'),
    ('inicio', 'TEXT NOT NULL'),
    ('saldo_inicial', 'INTEGER NOT NULL DEFAULT 0'),
    ('fechado', 'INTEGER NOT NULL DEFAULT 0'),
  ],
  'entrada': [
    ('id', 'INTEGER PRIMARY KEY AUTOINCREMENT'),
    ('mes_id', 'INTEGER NOT NULL'),
    ('tipo', 'TEXT NOT NULL'),
    ('descricao', 'TEXT'),
    ('valor', 'INTEGER NOT NULL'),
    ('data', 'TEXT NOT NULL'),
    ('acao_id', 'TEXT'),
  ],
  'categoria': [
    ('id', 'INTEGER PRIMARY KEY AUTOINCREMENT'),
    ('nome', 'TEXT NOT NULL'),
    ('icone', 'TEXT NOT NULL'),
    ('cor', 'INTEGER NOT NULL'),
    ('tipo', 'TEXT NOT NULL'),
    ('limite_mensal', 'INTEGER NOT NULL DEFAULT 0'),
    ('limite_diario', 'INTEGER NOT NULL DEFAULT 0'),
    ('ativa', 'INTEGER NOT NULL DEFAULT 1'),
    ('sistema', 'TEXT'),
    ('emoji', "TEXT NOT NULL DEFAULT ''"),
  ],
  'gasto': [
    ('id', 'INTEGER PRIMARY KEY AUTOINCREMENT'),
    ('mes_id', 'INTEGER NOT NULL'),
    ('categoria_id', 'INTEGER NOT NULL'),
    ('descricao', 'TEXT'),
    ('valor', 'INTEGER NOT NULL'),
    ('data_hora', 'TEXT NOT NULL'),
    ('origem', "TEXT NOT NULL DEFAULT 'manual'"),
    ('motivo', 'TEXT'),
    ('mb', 'INTEGER'),
    ('acao_id', 'TEXT'),
  ],
  'botao_rapido': [
    ('id', 'INTEGER PRIMARY KEY AUTOINCREMENT'),
    ('rotulo', 'TEXT NOT NULL'),
    ('valor', 'INTEGER NOT NULL'),
    ('categoria_id', 'INTEGER NOT NULL'),
    ('ordem', 'INTEGER NOT NULL'),
    ('cor', 'INTEGER NOT NULL'),
    ('emoji', "TEXT NOT NULL DEFAULT ''"),
  ],
  'meta': [
    ('id', 'INTEGER PRIMARY KEY AUTOINCREMENT'),
    ('nome', 'TEXT NOT NULL'),
    ('valor_alvo', 'INTEGER NOT NULL'),
    ('valor_atual', 'INTEGER NOT NULL DEFAULT 0'),
    ('data_alvo', 'TEXT'),
    ('icone', 'TEXT'),
    ('concluida', 'INTEGER NOT NULL DEFAULT 0'),
    ('emoji', "TEXT NOT NULL DEFAULT ''"),
  ],
  'movimento_meta': [
    ('id', 'INTEGER PRIMARY KEY AUTOINCREMENT'),
    ('meta_id', 'INTEGER NOT NULL'),
    ('mes_id', 'INTEGER'),
    ('valor', 'INTEGER NOT NULL'),
    ('data', 'TEXT NOT NULL'),
    ('motivo', 'TEXT'),
    ('acao_id', 'TEXT'),
  ],
  'movimento_reserva': [
    ('id', 'INTEGER PRIMARY KEY AUTOINCREMENT'),
    ('mes_id', 'INTEGER'),
    ('valor', 'INTEGER NOT NULL'),
    ('data', 'TEXT NOT NULL'),
    ('motivo', 'TEXT'),
    ('acao_id', 'TEXT'),
  ],
  'despesa_fixa': [
    ('id', 'INTEGER PRIMARY KEY AUTOINCREMENT'),
    ('nome', 'TEXT NOT NULL'),
    ('valor', 'INTEGER NOT NULL'),
    ('dia_vencimento', 'INTEGER NOT NULL DEFAULT 0'),
    ('categoria_id', 'INTEGER NOT NULL'),
    ('ativa', 'INTEGER NOT NULL DEFAULT 1'),
    ('prioridade', 'INTEGER NOT NULL DEFAULT 1'),
  ],
  'fixa_mes': [
    ('id', 'INTEGER PRIMARY KEY AUTOINCREMENT'),
    ('mes_id', 'INTEGER NOT NULL'),
    ('despesa_fixa_id', 'INTEGER'),
    ('nome', 'TEXT NOT NULL'),
    ('valor', 'INTEGER NOT NULL'),
    ('paga', 'INTEGER NOT NULL DEFAULT 0'),
    ('gasto_id', 'INTEGER'),
    ('categoria_id', 'INTEGER NOT NULL'),
    ('dia_vencimento', 'INTEGER NOT NULL DEFAULT 0'),
    ('prioridade', 'INTEGER NOT NULL DEFAULT 1'),
    ('data_prevista', 'TEXT'),
    ('acao_id', 'TEXT'),
  ],
  'dia_marcado': [('data', 'TEXT NOT NULL'), ('tipo', 'TEXT NOT NULL')],
  'pausa_internet': [
    ('id', 'INTEGER PRIMARY KEY AUTOINCREMENT'),
    ('data_hora', 'TEXT NOT NULL'),
    ('valor', 'INTEGER NOT NULL'),
    ('resultado', 'TEXT NOT NULL'),
    ('motivo', 'TEXT'),
    ('acao_id', 'TEXT'),
  ],
  'pontuacao_dia': [
    ('data', 'TEXT PRIMARY KEY'),
    ('pontos_internet', 'INTEGER NOT NULL'),
    ('pontos_orcamento', 'INTEGER NOT NULL'),
    ('pontos_registo', 'INTEGER NOT NULL'),
    ('pontos_pausa', 'INTEGER NOT NULL'),
    ('total', 'INTEGER NOT NULL'),
    ('limite_dia', 'INTEGER'),
  ],
  'conquista': [
    ('id', 'TEXT PRIMARY KEY'),
    ('nome', 'TEXT NOT NULL'),
    ('descricao', 'TEXT NOT NULL'),
    ('desbloqueada_em', 'TEXT'),
  ],
  'separacao_salario': [
    ('id', 'INTEGER PRIMARY KEY AUTOINCREMENT'),
    ('mes_id', 'INTEGER NOT NULL'),
    ('data', 'TEXT NOT NULL'),
    ('reserva', 'INTEGER NOT NULL DEFAULT 0'),
    ('metas', 'INTEGER NOT NULL DEFAULT 0'),
    ('nao_consegui', 'INTEGER NOT NULL DEFAULT 0'),
    ('acao_id', 'TEXT'),
  ],
  // Registo de cada ação do utilizador, para a poder desfazer.
  'acao': [
    ('id', 'TEXT PRIMARY KEY'),
    ('tipo', 'TEXT NOT NULL'),
    ('descricao', 'TEXT NOT NULL'),
    ('valor', 'INTEGER NOT NULL DEFAULT 0'),
    ('data', 'TEXT NOT NULL'),
    ('mes_id', 'INTEGER'),
    ('desfeita', 'INTEGER NOT NULL DEFAULT 0'),
    ('extra', 'TEXT'),
  ],
  // Emergências declaradas (pagas da reserva e/ou do saldo).
  'emergencia': [
    ('id', 'INTEGER PRIMARY KEY AUTOINCREMENT'),
    ('data', 'TEXT NOT NULL'),
    ('tipo', 'TEXT NOT NULL'),
    ('descricao', 'TEXT'),
    ('valor', 'INTEGER NOT NULL'),
    ('da_reserva', 'INTEGER NOT NULL DEFAULT 0'),
    ('mes_id', 'INTEGER'),
    ('acao_id', 'TEXT'),
  ],
};

/// Restrições extra por tabela.
const _restricoes = {'dia_marcado': 'PRIMARY KEY (data, tipo)'};

/// Índices (para consultas rápidas em telemóveis simples).
const indices = {
  'idx_gasto_data': 'gasto(data_hora)',
  'idx_gasto_mes': 'gasto(mes_id)',
  'idx_entrada_mes': 'entrada(mes_id)',
  'idx_mov_meta': 'movimento_meta(meta_id)',
  'idx_fixa_mes': 'fixa_mes(mes_id)',
  'idx_gasto_acao': 'gasto(acao_id)',
  'idx_entrada_acao': 'entrada(acao_id)',
  'idx_acao_data': 'acao(data)',
};

/// Lista de tabelas (usada também no backup).
final tabelas = esquema.keys.toList();

/// SQL de criação de uma tabela a partir do esquema.
String sqlCriarTabela(String t) {
  final cols = esquema[t]!.map((c) => '${c.$1} ${c.$2}').toList();
  if (_restricoes[t] != null) cols.add(_restricoes[t]!);
  return 'CREATE TABLE IF NOT EXISTS $t (${cols.join(', ')})';
}

/// Cria as tabelas e acrescenta as colunas em falta de acordo com [esquema].
/// Devolve (tabelas criadas, colunas acrescentadas).
Future<(List<String>, List<String>)> sincronizarEsquema(DatabaseExecutor t) async {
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
      await t.execute('ALTER TABLE $tab ADD COLUMN $nome ${defParaAdicionar(def)}');
      colunasNovas.add('$tab.$nome');
    }
  }
  for (final e in indices.entries) {
    await t.execute('CREATE INDEX IF NOT EXISTS ${e.key} ON ${e.value}');
  }
  return (criadas, colunasNovas);
}

/// Ao adicionar uma coluna em falta, o SQLite não aceita NOT NULL sem DEFAULT
/// nem PRIMARY KEY: relaxa a definição nesses casos.
String defParaAdicionar(String def) {
  var d = def.replaceAll('PRIMARY KEY', '').replaceAll('AUTOINCREMENT', '');
  if (d.contains('NOT NULL') && !d.contains('DEFAULT')) {
    d = d.replaceAll('NOT NULL', d.contains('TEXT') ? "NOT NULL DEFAULT ''" : 'NOT NULL DEFAULT 0');
  }
  return d.trim();
}

Future<void> criarTabelas(DatabaseExecutor db) async {
  final b = db.batch();
  for (final t in esquema.keys) {
    b.execute(sqlCriarTabela(t));
  }
  for (final e in indices.entries) {
    b.execute('CREATE INDEX IF NOT EXISTS ${e.key} ON ${e.value}');
  }
  await b.commit(noResult: true);
}

/// Dados iniciais: configurações, categorias, botões rápidos, despesa fixa e conquistas.
Future<void> semearDados(DatabaseExecutor db) async {
  for (final e in Config.padrao.entries) {
    await db.insert('config', {'chave': e.key, 'valor': e.value});
  }

  Future<int> cat(
    String nome,
    String icone,
    int cor,
    String tipo, {
    int mensal = 0,
    int diario = 0,
    String? sistema,
  }) {
    return db.insert('categoria', {
      'nome': nome,
      'icone': icone,
      'emoji': emojiPorIcone[icone] ?? '📦',
      'cor': cor,
      'tipo': tipo,
      'limite_mensal': mensal,
      'limite_diario': diario,
      'ativa': 1,
      'sistema': sistema,
    });
  }

  final casa = await cat(
    'Casa',
    'casa',
    0xFF2A1A66,
    TipoCategoria.fixa,
    mensal: 1000,
    sistema: Sistema.casa,
  );
  final transp = await cat(
    'Transporte',
    'transporte',
    0xFF1E88E5,
    TipoCategoria.diaria,
    diario: 60,
    sistema: Sistema.transporte,
  );
  final comida = await cat(
    'Comida',
    'comida',
    0xFFEF6C00,
    TipoCategoria.diaria,
    diario: 45,
    sistema: Sistema.comida,
  );
  final net = await cat(
    'Internet',
    'internet',
    0xFF6C3DF4,
    TipoCategoria.variavel,
    mensal: 500,
    diario: 25,
    sistema: Sistema.internet,
  );
  await cat('Lazer', 'lazer', 0xFFD81B60, TipoCategoria.variavel, mensal: 300);
  await cat('Roupa/Compras', 'roupa', 0xFF00897B, TipoCategoria.variavel);
  await cat('Escola', 'escola', 0xFF546E7A, TipoCategoria.variavel);
  await cat('Outros', 'outros', 0xFF6D4C41, TipoCategoria.variavel);
  await cat(
    'Emergências',
    'emergencia',
    0xFFE5484D,
    TipoCategoria.variavel,
    sistema: Sistema.emergencia,
  );

  await db.insert('despesa_fixa', {
    'nome': 'Casa (água, gás, energia)',
    'valor': 1000,
    'dia_vencimento': 0,
    'categoria_id': casa,
    'ativa': 1,
  });

  final botoes = [
    ('Internet 25', 25, net, 0xFF6C3DF4, '📶'),
    ('Transporte 60', 60, transp, 0xFF1E88E5, '🚌'),
    ('Pão 26', 26, comida, 0xFFEF6C00, '🥖'),
    ('Sumo 20', 20, comida, 0xFFF9A825, '🧃'),
    ('Chapa ida 30', 30, transp, 0xFF00897B, '🚐'),
    ('Chapa volta 30', 30, transp, 0xFF2A1A66, '🏡'),
  ];
  for (var i = 0; i < botoes.length; i++) {
    final (r, v, c, cor, emoji) = botoes[i];
    await db.insert('botao_rapido', {
      'emoji': emoji,
      'rotulo': r,
      'valor': v,
      'categoria_id': c,
      'ordem': i,
      'cor': cor,
    });
  }

  for (final c in conquistasBase) {
    await db.insert('conquista', {'id': c.$1, 'nome': c.$2, 'descricao': c.$3});
  }
}

/// Conquistas desbloqueáveis (id, nome, descrição).
const conquistasBase = [
  ('net7', 'Internet sob controlo', '7 dias seguidos dentro do limite de internet'),
  ('meta1', 'Primeira meta', 'Concluíste a tua primeira meta'),
  ('mes_sobra', 'Mês com sobra', 'Fechaste um mês com dinheiro a sobrar'),
  ('pausa1000', 'Mestre da pausa', '1.000 MT poupados com o Modo Pausa'),
  ('semanas4', 'Disciplina', '4 semanas seguidas "Controlado" ou melhor'),
];
