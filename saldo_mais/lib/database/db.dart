// Criação e abertura da base de dados SQLite local.
// Tudo fica guardado apenas no telemóvel; não há servidor.
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/config.dart';
import '../models/models.dart';

const _versao = 1;
const nomeFicheiroDb = 'saldo_mais.db';

/// Abre (ou cria) a base de dados do app.
Future<Database> abrirBaseDados({DatabaseFactory? fabrica, String? caminho}) async {
  final f = fabrica ?? databaseFactory;
  final path = caminho ?? p.join(await f.getDatabasesPath(), nomeFicheiroDb);
  return f.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: _versao,
      singleInstance: caminho == null,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, v) async {
        await criarTabelas(db);
        await semearDados(db);
      },
    ),
  );
}

/// Lista de tabelas (usada também no backup).
const tabelas = [
  'config',
  'mes',
  'entrada',
  'categoria',
  'gasto',
  'botao_rapido',
  'meta',
  'movimento_meta',
  'movimento_reserva',
  'despesa_fixa',
  'fixa_mes',
  'dia_marcado',
  'pausa_internet',
  'pontuacao_dia',
  'conquista',
  'separacao_salario',
];

Future<void> criarTabelas(DatabaseExecutor db) async {
  final b = db.batch();
  b.execute('CREATE TABLE config (chave TEXT PRIMARY KEY, valor TEXT)');
  b.execute('''CREATE TABLE mes (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    ano INTEGER NOT NULL, mes INTEGER NOT NULL,
    inicio TEXT NOT NULL,
    saldo_inicial INTEGER NOT NULL DEFAULT 0,
    fechado INTEGER NOT NULL DEFAULT 0)''');
  b.execute('''CREATE TABLE entrada (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    mes_id INTEGER NOT NULL, tipo TEXT NOT NULL, descricao TEXT,
    valor INTEGER NOT NULL, data TEXT NOT NULL)''');
  b.execute('''CREATE TABLE categoria (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nome TEXT NOT NULL, icone TEXT NOT NULL, cor INTEGER NOT NULL,
    tipo TEXT NOT NULL, limite_mensal INTEGER NOT NULL DEFAULT 0,
    limite_diario INTEGER NOT NULL DEFAULT 0, ativa INTEGER NOT NULL DEFAULT 1,
    sistema TEXT)''');
  b.execute('''CREATE TABLE gasto (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    mes_id INTEGER NOT NULL, categoria_id INTEGER NOT NULL,
    descricao TEXT, valor INTEGER NOT NULL, data_hora TEXT NOT NULL,
    origem TEXT NOT NULL DEFAULT 'manual', motivo TEXT, mb INTEGER)''');
  b.execute('CREATE INDEX idx_gasto_data ON gasto(data_hora)');
  b.execute('CREATE INDEX idx_gasto_mes ON gasto(mes_id)');
  b.execute('''CREATE TABLE botao_rapido (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    rotulo TEXT NOT NULL, valor INTEGER NOT NULL, categoria_id INTEGER NOT NULL,
    ordem INTEGER NOT NULL, cor INTEGER NOT NULL)''');
  b.execute('''CREATE TABLE meta (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nome TEXT NOT NULL, valor_alvo INTEGER NOT NULL,
    valor_atual INTEGER NOT NULL DEFAULT 0, data_alvo TEXT,
    icone TEXT, concluida INTEGER NOT NULL DEFAULT 0)''');
  b.execute('''CREATE TABLE movimento_meta (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    meta_id INTEGER NOT NULL, mes_id INTEGER, valor INTEGER NOT NULL,
    data TEXT NOT NULL, motivo TEXT)''');
  b.execute('''CREATE TABLE movimento_reserva (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    mes_id INTEGER, valor INTEGER NOT NULL, data TEXT NOT NULL, motivo TEXT)''');
  b.execute('''CREATE TABLE despesa_fixa (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nome TEXT NOT NULL, valor INTEGER NOT NULL,
    dia_vencimento INTEGER NOT NULL DEFAULT 0,
    categoria_id INTEGER NOT NULL, ativa INTEGER NOT NULL DEFAULT 1)''');
  b.execute('''CREATE TABLE fixa_mes (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    mes_id INTEGER NOT NULL, despesa_fixa_id INTEGER, nome TEXT NOT NULL,
    valor INTEGER NOT NULL, paga INTEGER NOT NULL DEFAULT 0, gasto_id INTEGER,
    categoria_id INTEGER NOT NULL, dia_vencimento INTEGER NOT NULL DEFAULT 0)''');
  b.execute('''CREATE TABLE dia_marcado (
    data TEXT NOT NULL, tipo TEXT NOT NULL, PRIMARY KEY (data, tipo))''');
  b.execute('''CREATE TABLE pausa_internet (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    data_hora TEXT NOT NULL, valor INTEGER NOT NULL,
    resultado TEXT NOT NULL, motivo TEXT)''');
  b.execute('''CREATE TABLE pontuacao_dia (
    data TEXT PRIMARY KEY,
    pontos_internet INTEGER NOT NULL, pontos_orcamento INTEGER NOT NULL,
    pontos_registo INTEGER NOT NULL, pontos_pausa INTEGER NOT NULL,
    total INTEGER NOT NULL, limite_dia INTEGER)''');
  b.execute('''CREATE TABLE conquista (
    id TEXT PRIMARY KEY, nome TEXT NOT NULL, descricao TEXT NOT NULL,
    desbloqueada_em TEXT)''');
  b.execute('''CREATE TABLE separacao_salario (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    mes_id INTEGER NOT NULL, data TEXT NOT NULL,
    reserva INTEGER NOT NULL DEFAULT 0, metas INTEGER NOT NULL DEFAULT 0,
    nao_consegui INTEGER NOT NULL DEFAULT 0)''');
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

  await db.insert('despesa_fixa', {
    'nome': 'Casa (água, gás, energia)',
    'valor': 1000,
    'dia_vencimento': 0,
    'categoria_id': casa,
    'ativa': 1,
  });

  final botoes = [
    ('Internet 25', 25, net, 0xFF6C3DF4),
    ('Transporte 60', 60, transp, 0xFF1E88E5),
    ('Pão 26', 26, comida, 0xFFEF6C00),
    ('Sumo 20', 20, comida, 0xFFF9A825),
    ('Chapa ida 30', 30, transp, 0xFF00897B),
    ('Chapa volta 30', 30, transp, 0xFF2A1A66),
  ];
  for (var i = 0; i < botoes.length; i++) {
    final (r, v, c, cor) = botoes[i];
    await db.insert('botao_rapido', {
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
