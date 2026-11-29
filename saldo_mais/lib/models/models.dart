// Modelos de dados do Saldo+. Cada classe corresponde a uma tabela SQLite.
// Todos os valores em dinheiro são inteiros (Meticais), sem casas decimais.

/// Emoji guardado ou o padrão, se estiver vazio.
String _emoji(Object? v, String padrao) {
  final t = (v as String?)?.trim() ?? '';
  return t.isEmpty ? padrao : t;
}

/// Tipos de categoria.
class TipoCategoria {
  static const fixa = 'fixa';
  static const diaria = 'diaria';
  static const variavel = 'variavel';
  static const meta = 'meta';
  static const reserva = 'reserva';
}

/// Chaves de categorias especiais criadas pelo sistema.
class Sistema {
  static const casa = 'casa';
  static const transporte = 'transporte';
  static const comida = 'comida';
  static const internet = 'internet';
  static const emergencia = 'emergencia';
}

class Mes {
  final int id;
  final int ano;
  final int mes;
  final DateTime inicio; // dia do salário que abriu o mês financeiro
  final int saldoInicial; // transitado do mês anterior
  final bool fechado;

  Mes({
    required this.id,
    required this.ano,
    required this.mes,
    required this.inicio,
    required this.saldoInicial,
    required this.fechado,
  });

  factory Mes.fromMap(Map<String, Object?> m) => Mes(
    id: m['id'] as int,
    ano: m['ano'] as int,
    mes: m['mes'] as int,
    inicio: DateTime.parse(m['inicio'] as String),
    saldoInicial: m['saldo_inicial'] as int,
    fechado: (m['fechado'] as int) == 1,
  );
}

class TipoEntrada {
  static const salario = 'salario';
  static const extra = 'extra';
  static const reservaRetirada = 'reserva_retirada';

  /// Correção manual do saldo ("tenho agora X"); pode ser negativa.
  static const ajuste = 'ajuste';
}

class Entrada {
  final int? id;
  final int mesId;
  final String tipo;
  final String descricao;
  final int valor;
  final DateTime data;

  Entrada({
    this.id,
    required this.mesId,
    required this.tipo,
    required this.descricao,
    required this.valor,
    required this.data,
  });

  factory Entrada.fromMap(Map<String, Object?> m) => Entrada(
    id: m['id'] as int,
    mesId: m['mes_id'] as int,
    tipo: m['tipo'] as String,
    descricao: (m['descricao'] as String?) ?? '',
    valor: m['valor'] as int,
    data: DateTime.parse(m['data'] as String),
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'mes_id': mesId,
    'tipo': tipo,
    'descricao': descricao,
    'valor': valor,
    'data': data.toIso8601String(),
  };
}

class Categoria {
  final int? id;
  final String nome;
  final String icone;
  final int cor;
  final String tipo;
  final int limiteMensal; // 0 = sem limite
  final int limiteDiario; // 0 = sem limite
  final bool ativa;
  final String? sistema;
  final String emoji;

  Categoria({
    this.id,
    required this.nome,
    required this.icone,
    required this.cor,
    required this.tipo,
    this.limiteMensal = 0,
    this.limiteDiario = 0,
    this.ativa = true,
    this.sistema,
    this.emoji = '📦',
  });

  bool get isInternet => sistema == Sistema.internet;

  factory Categoria.fromMap(Map<String, Object?> m) => Categoria(
    id: m['id'] as int,
    nome: m['nome'] as String,
    icone: m['icone'] as String,
    cor: m['cor'] as int,
    tipo: m['tipo'] as String,
    limiteMensal: (m['limite_mensal'] as int?) ?? 0,
    limiteDiario: (m['limite_diario'] as int?) ?? 0,
    ativa: (m['ativa'] as int) == 1,
    sistema: m['sistema'] as String?,
    emoji: _emoji(m['emoji'], '📦'),
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'nome': nome,
    'icone': icone,
    'cor': cor,
    'tipo': tipo,
    'limite_mensal': limiteMensal,
    'limite_diario': limiteDiario,
    'ativa': ativa ? 1 : 0,
    'sistema': sistema,
    'emoji': emoji,
  };

  Categoria copyWith({
    String? nome,
    String? icone,
    int? cor,
    String? tipo,
    int? limiteMensal,
    int? limiteDiario,
    bool? ativa,
    String? emoji,
  }) => Categoria(
    id: id,
    nome: nome ?? this.nome,
    icone: icone ?? this.icone,
    cor: cor ?? this.cor,
    tipo: tipo ?? this.tipo,
    limiteMensal: limiteMensal ?? this.limiteMensal,
    limiteDiario: limiteDiario ?? this.limiteDiario,
    ativa: ativa ?? this.ativa,
    sistema: sistema,
    emoji: emoji ?? this.emoji,
  );
}

class Gasto {
  final int? id;
  final int mesId;
  final int categoriaId;
  final String descricao;
  final int valor;
  final DateTime dataHora;
  final String origem; // rapido | manual
  final String? motivo; // trabalho | lazer
  final int? mb; // MB do pacote de internet (opcional)

  Gasto({
    this.id,
    required this.mesId,
    required this.categoriaId,
    required this.descricao,
    required this.valor,
    required this.dataHora,
    this.origem = 'manual',
    this.motivo,
    this.mb,
  });

  factory Gasto.fromMap(Map<String, Object?> m) => Gasto(
    id: m['id'] as int,
    mesId: m['mes_id'] as int,
    categoriaId: m['categoria_id'] as int,
    descricao: (m['descricao'] as String?) ?? '',
    valor: m['valor'] as int,
    dataHora: DateTime.parse(m['data_hora'] as String),
    origem: (m['origem'] as String?) ?? 'manual',
    motivo: m['motivo'] as String?,
    mb: m['mb'] as int?,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'mes_id': mesId,
    'categoria_id': categoriaId,
    'descricao': descricao,
    'valor': valor,
    'data_hora': dataHora.toIso8601String(),
    'origem': origem,
    'motivo': motivo,
    'mb': mb,
  };

  Gasto copyWith({
    int? categoriaId,
    String? descricao,
    int? valor,
    DateTime? dataHora,
    String? motivo,
    int? mb,
  }) => Gasto(
    id: id,
    mesId: mesId,
    categoriaId: categoriaId ?? this.categoriaId,
    descricao: descricao ?? this.descricao,
    valor: valor ?? this.valor,
    dataHora: dataHora ?? this.dataHora,
    origem: origem,
    motivo: motivo ?? this.motivo,
    mb: mb ?? this.mb,
  );
}

class BotaoRapido {
  final int? id;
  final String rotulo;
  final int valor;
  final int categoriaId;
  final int ordem;
  final int cor;
  final String emoji;

  BotaoRapido({
    this.id,
    required this.rotulo,
    required this.valor,
    required this.categoriaId,
    required this.ordem,
    required this.cor,
    this.emoji = '📌',
  });

  factory BotaoRapido.fromMap(Map<String, Object?> m) => BotaoRapido(
    id: m['id'] as int,
    rotulo: m['rotulo'] as String,
    valor: m['valor'] as int,
    categoriaId: m['categoria_id'] as int,
    ordem: m['ordem'] as int,
    cor: m['cor'] as int,
    emoji: _emoji(m['emoji'], '📌'),
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'rotulo': rotulo,
    'valor': valor,
    'categoria_id': categoriaId,
    'ordem': ordem,
    'cor': cor,
    'emoji': emoji,
  };
}

class Meta {
  final int? id;
  final String nome;
  final int valorAlvo;
  final int valorAtual;
  final DateTime? dataAlvo;
  final String icone;
  final bool concluida;
  final String emoji;

  Meta({
    this.id,
    required this.nome,
    required this.valorAlvo,
    this.valorAtual = 0,
    this.dataAlvo,
    this.icone = 'estrela',
    this.concluida = false,
    this.emoji = '🎯',
  });

  int get falta => (valorAlvo - valorAtual).clamp(0, valorAlvo);
  double get fracao => valorAlvo == 0 ? 0 : (valorAtual / valorAlvo).clamp(0, 1);
  bool get atingida => valorAtual >= valorAlvo;

  /// Valor a guardar por semana para chegar à data alvo a tempo.
  int? porSemana(DateTime hoje) {
    if (dataAlvo == null || falta == 0) return null;
    final dias = dataAlvo!.difference(DateTime(hoje.year, hoje.month, hoje.day)).inDays;
    final semanas = (dias / 7).ceil();
    if (semanas <= 0) return falta;
    return (falta / semanas).ceil();
  }

  factory Meta.fromMap(Map<String, Object?> m) => Meta(
    id: m['id'] as int,
    nome: m['nome'] as String,
    valorAlvo: m['valor_alvo'] as int,
    valorAtual: m['valor_atual'] as int,
    dataAlvo: m['data_alvo'] == null ? null : DateTime.parse(m['data_alvo'] as String),
    icone: (m['icone'] as String?) ?? 'estrela',
    concluida: (m['concluida'] as int) == 1,
    emoji: _emoji(m['emoji'], '🎯'),
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'nome': nome,
    'valor_alvo': valorAlvo,
    'valor_atual': valorAtual,
    'data_alvo': dataAlvo?.toIso8601String(),
    'icone': icone,
    'concluida': concluida ? 1 : 0,
    'emoji': emoji,
  };
}

/// Movimento de meta ou de reserva (positivo = depósito, negativo = retirada).
class Movimento {
  final int id;
  final int? metaId;
  final int? mesId;
  final int valor;
  final DateTime data;
  final String motivo;

  Movimento({
    required this.id,
    this.metaId,
    this.mesId,
    required this.valor,
    required this.data,
    required this.motivo,
  });

  factory Movimento.fromMap(Map<String, Object?> m) => Movimento(
    id: m['id'] as int,
    metaId: m['meta_id'] as int?,
    mesId: m['mes_id'] as int?,
    valor: m['valor'] as int,
    data: DateTime.parse(m['data'] as String),
    motivo: (m['motivo'] as String?) ?? '',
  );
}

class DespesaFixa {
  final int? id;
  final String nome;
  final int valor;
  final int diaVencimento; // 0 = no dia do salário
  final int categoriaId;
  final bool ativa;

  /// Prioritário (true) ou "pode esperar" (false).
  final bool prioritario;

  DespesaFixa({
    this.id,
    required this.nome,
    required this.valor,
    this.diaVencimento = 0,
    required this.categoriaId,
    this.ativa = true,
    this.prioritario = true,
  });

  factory DespesaFixa.fromMap(Map<String, Object?> m) => DespesaFixa(
    id: m['id'] as int,
    nome: m['nome'] as String,
    valor: m['valor'] as int,
    diaVencimento: (m['dia_vencimento'] as int?) ?? 0,
    categoriaId: m['categoria_id'] as int,
    ativa: (m['ativa'] as int) == 1,
    prioritario: ((m['prioridade'] as int?) ?? 1) == 1,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'nome': nome,
    'valor': valor,
    'dia_vencimento': diaVencimento,
    'categoria_id': categoriaId,
    'ativa': ativa ? 1 : 0,
    'prioridade': prioritario ? 1 : 0,
  };
}

/// Pagamento previsto num mês: uma despesa fixa (recorrente) ou um pagamento
/// pontual que o utilizador planeou. Tem estado pago/por pagar e prioridade.
class FixaMes {
  final int id;
  final int mesId;
  final int? despesaFixaId;
  final String nome;
  final int valor;
  final bool paga;
  final int? gastoId;
  final int categoriaId;
  final int diaVencimento;
  final bool prioritario;

  /// Data prevista (pagamentos pontuais); nas fixas usa-se o dia de vencimento.
  final DateTime? dataPrevista;

  bool get recorrente => despesaFixaId != null;

  FixaMes({
    required this.id,
    required this.mesId,
    this.despesaFixaId,
    required this.nome,
    required this.valor,
    required this.paga,
    this.gastoId,
    required this.categoriaId,
    required this.diaVencimento,
    this.prioritario = true,
    this.dataPrevista,
  });

  factory FixaMes.fromMap(Map<String, Object?> m) => FixaMes(
    id: m['id'] as int,
    mesId: m['mes_id'] as int,
    despesaFixaId: m['despesa_fixa_id'] as int?,
    nome: m['nome'] as String,
    valor: m['valor'] as int,
    paga: (m['paga'] as int) == 1,
    gastoId: m['gasto_id'] as int?,
    categoriaId: m['categoria_id'] as int,
    diaVencimento: (m['dia_vencimento'] as int?) ?? 0,
    prioritario: ((m['prioridade'] as int?) ?? 1) == 1,
    dataPrevista: m['data_prevista'] == null ? null : DateTime.parse(m['data_prevista'] as String),
  );
}

/// Ação feita pelo utilizador (para poder ser desfeita).
class Acao {
  final String id;
  final String tipo;
  final String descricao;
  final int valor;
  final DateTime data;
  final bool desfeita;

  Acao({
    required this.id,
    required this.tipo,
    required this.descricao,
    required this.valor,
    required this.data,
    required this.desfeita,
  });

  factory Acao.fromMap(Map<String, Object?> m) => Acao(
    id: m['id'] as String,
    tipo: m['tipo'] as String,
    descricao: m['descricao'] as String,
    valor: (m['valor'] as int?) ?? 0,
    data: DateTime.parse(m['data'] as String),
    desfeita: (m['desfeita'] as int) == 1,
  );
}

/// Tipos de ação (para ícones e textos).
class TipoAcao {
  static const gasto = 'gasto';
  static const salario = 'salario';
  static const extra = 'extra';
  static const ajuste = 'ajuste';
  static const separar = 'separar';
  static const pagamento = 'pagamento';
  static const meta = 'meta';
  static const reserva = 'reserva';
  static const emergencia = 'emergencia';
}

/// Emergência declarada.
class Emergencia {
  final int id;
  final DateTime data;
  final String tipo;
  final String descricao;
  final int valor;

  /// Quanto saiu da reserva (o resto saiu do saldo do mês).
  final int daReserva;

  Emergencia({
    required this.id,
    required this.data,
    required this.tipo,
    required this.descricao,
    required this.valor,
    required this.daReserva,
  });

  factory Emergencia.fromMap(Map<String, Object?> m) => Emergencia(
    id: m['id'] as int,
    data: DateTime.parse(m['data'] as String),
    tipo: m['tipo'] as String,
    descricao: (m['descricao'] as String?) ?? '',
    valor: m['valor'] as int,
    daReserva: (m['da_reserva'] as int?) ?? 0,
  );
}

/// Tipos de emergência.
const tiposEmergencia = {
  'saude': 'Saúde',
  'familia': 'Família',
  'casa': 'Casa',
  'transporte': 'Transporte',
  'estudos': 'Estudos/Trabalho',
  'telefone': 'Telefone',
  'outro': 'Outro',
};

class TipoDia {
  /// O utilizador confirmou os gastos do dia.
  static const confirmado = 'confirmado';
  static const semComidaFora = 'sem_comida_fora';
  static const semAulas = 'sem_aulas';
  static const semGastos = 'sem_gastos';
}

class PontuacaoDia {
  final DateTime data;
  final int internet;
  final int orcamento;
  final int registo;
  final int pausa;

  PontuacaoDia({
    required this.data,
    required this.internet,
    required this.orcamento,
    required this.registo,
    required this.pausa,
  });

  int get total => internet + orcamento + registo + pausa;

  factory PontuacaoDia.fromMap(Map<String, Object?> m) => PontuacaoDia(
    data: DateTime.parse(m['data'] as String),
    internet: m['pontos_internet'] as int,
    orcamento: m['pontos_orcamento'] as int,
    registo: m['pontos_registo'] as int,
    pausa: m['pontos_pausa'] as int,
  );
}

class Conquista {
  final String id;
  final String nome;
  final String descricao;
  final DateTime? desbloqueadaEm;

  Conquista({required this.id, required this.nome, required this.descricao, this.desbloqueadaEm});

  bool get desbloqueada => desbloqueadaEm != null;

  factory Conquista.fromMap(Map<String, Object?> m) => Conquista(
    id: m['id'] as String,
    nome: m['nome'] as String,
    descricao: m['descricao'] as String,
    desbloqueadaEm: m['desbloqueada_em'] == null
        ? null
        : DateTime.parse(m['desbloqueada_em'] as String),
  );
}
