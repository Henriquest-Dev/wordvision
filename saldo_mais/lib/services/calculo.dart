// Regras de cálculo do Saldo+ (secção 6 do enunciado).
// Funções puras, sem acesso à base de dados, para poderem ser testadas.
import '../utils/formato.dart';

/// Data do dia [dia] no mês indicado, ajustada ao último dia do mês
/// (ex.: dia 30 em fevereiro passa a 28/29).
DateTime diaNoMes(int ano, int mes, int dia) {
  final ultimo = DateTime(ano, mes + 1, 0).day;
  return DateTime(ano, mes, dia > ultimo ? ultimo : dia);
}

/// Último dia de salário igual ou anterior a [hoje].
DateTime ultimoSalario(DateTime hoje, int dia) {
  final h = soData(hoje);
  final c = diaNoMes(h.year, h.month, dia);
  if (!c.isAfter(h)) return c;
  return diaNoMes(h.year, h.month - 1, dia);
}

/// Primeiro dia de salário estritamente depois de [inicio].
/// O mês financeiro vai de [inicio] até à véspera deste dia.
DateTime proximoSalario(DateTime inicio, int dia) {
  final i = soData(inicio);
  final c = diaNoMes(i.year, i.month, dia);
  if (c.isAfter(i)) return c;
  return diaNoMes(i.year, i.month + 1, dia);
}

/// Dados necessários para calcular o "Podes gastar hoje".
class EntradaCalculo {
  /// Dinheiro livre do mês, já descontados os gastos feitos até agora.
  final int livre;

  /// Gastos já feitos hoje.
  final int gastosHoje;
  final DateTime hoje;
  final DateTime proximoSalario;
  final Set<int> diasAulas;
  final int transporteDia;
  final int comidaDia;

  /// Chaves de data (aaaa-mm-dd) marcadas "sem aulas".
  final Set<String> semAulas;

  /// Chaves de data marcadas "não comi fora".
  final Set<String> semComida;

  const EntradaCalculo({
    required this.livre,
    required this.gastosHoje,
    required this.hoje,
    required this.proximoSalario,
    required this.diasAulas,
    required this.transporteDia,
    required this.comidaDia,
    this.semAulas = const {},
    this.semComida = const {},
  });

  bool eDiaDeAulas(DateTime d) => diasAulas.contains(d.weekday) && !semAulas.contains(chaveData(d));

  /// Transporte + comida previstos para um dia.
  int previstoDia(DateTime d) {
    if (!eDiaDeAulas(d)) return 0;
    final comida = semComida.contains(chaveData(d)) ? 0 : comidaDia;
    return transporteDia + comida;
  }

  /// Dias que faltam até ao próximo salário, incluindo hoje (mínimo 1).
  int get diasRestantes {
    final n = soData(proximoSalario).difference(soData(hoje)).inDays;
    return n < 1 ? 1 : n;
  }

  /// Dias de aulas desde amanhã até à véspera do salário.
  int get diasAulasFuturos {
    var n = 0;
    var d = soData(hoje).add(const Duration(days: 1));
    final fim = soData(proximoSalario);
    while (d.isBefore(fim)) {
      if (eDiaDeAulas(d)) n++;
      d = DateTime(d.year, d.month, d.day + 1);
    }
    return n;
  }

  /// Gastos previstos (transporte + comida) de amanhã até à véspera do salário.
  int get previstosFuturos {
    var total = 0;
    var d = soData(hoje).add(const Duration(days: 1));
    final fim = soData(proximoSalario);
    while (d.isBefore(fim)) {
      total += previstoDia(d);
      d = DateTime(d.year, d.month, d.day + 1);
    }
    return total;
  }

  int get previstoHoje => previstoDia(soData(hoje));
}

/// Resultado do cálculo diário.
class ResultadoDia {
  /// Quanto pode gastar no total hoje (fixo durante o dia).
  final int limite;

  /// Quanto ainda pode gastar hoje (limite − já gasto, mínimo 0).
  final int restante;
  final int gastoHoje;

  /// Verdadeiro se o cálculo deu negativo (acima do orçamento).
  final bool acimaDoOrcamento;

  const ResultadoDia(this.limite, this.restante, this.gastoHoje, this.acimaDoOrcamento);

  /// Fração gasto/limite (para a cor do cartão).
  double get fracao {
    if (limite <= 0) return gastoHoje > 0 ? 2 : 0;
    return gastoHoje / limite;
  }
}

/// Podes gastar hoje =
///   (dinheiro livre − gastos previstos restantes) ÷ dias até ao salário (incl. hoje)
///   + transporte e comida previstos para hoje (se for dia de aulas).
///
/// O "dinheiro livre" usado é o do início do dia (livre + gastos de hoje),
/// para que o limite fique estável durante o dia e os gastos de hoje
/// apareçam como consumo desse limite.
ResultadoDia calcularDia(EntradaCalculo e) {
  final livreInicioDia = e.livre + e.gastosHoje;
  final restantesPrevistos = e.previstosFuturos + e.previstoHoje;
  final base = (livreInicioDia - restantesPrevistos) / e.diasRestantes;
  final bruto = (base + e.previstoHoje).floor();
  final acima = bruto < 0;
  final limite = acima ? 0 : bruto;
  final restante = (limite - e.gastosHoje).clamp(0, 1 << 31);
  return ResultadoDia(limite, restante, e.gastosHoje, acima);
}

/// Estimativa do limite de um dia futuro (para o aviso da manhã),
/// supondo que hoje se gasta exatamente o limite de hoje.
int estimarLimite(EntradaCalculo e, DateTime dia) {
  final hoje = calcularDia(e);
  final gastoAteLa = hoje.limite > e.gastosHoje ? hoje.limite - e.gastosHoje : 0;
  final f = EntradaCalculo(
    livre: e.livre - gastoAteLa,
    gastosHoje: 0,
    hoje: dia,
    proximoSalario: e.proximoSalario,
    diasAulas: e.diasAulas,
    transporteDia: e.transporteDia,
    comidaDia: e.comidaDia,
    semAulas: e.semAulas,
    semComida: e.semComida,
  );
  return calcularDia(f).limite;
}

/// Dinheiro livre do mês = saldo transitado + entradas − despesas fixas
/// (pagas e por pagar) − enviado para reserva e metas − gastos já feitos.
/// As fixas pagas já estão incluídas nos gastos, por isso só se descontam
/// aqui as que estão por pagar.
int dinheiroLivre({
  required int saldoTransitado,
  required int entradas,
  required int fixasPorPagar,
  required int reservaEMetas,
  required int gastos,
}) => saldoTransitado + entradas - fixasPorPagar - reservaEMetas - gastos;

// ───────────────────────── Pontuação ─────────────────────────

/// Pontos de um dia (máximo 10).
({int internet, int orcamento, int registo, int pausa}) pontosDoDia({
  required int pacotesInternet,
  required int valorInternet,
  required int limitePacotes,
  required int limiteValorInternet,
  required int gastoDia,
  required int limiteDia,
  required bool registou,
  required bool desistiuPausa,
}) {
  final dentroNet =
      pacotesInternet <= limitePacotes &&
      (limiteValorInternet <= 0 || valorInternet <= limiteValorInternet);
  return (
    internet: dentroNet ? 4 : 0,
    orcamento: gastoDia <= limiteDia ? 3 : 0,
    registo: registou ? 2 : 0,
    pausa: desistiuPausa ? 1 : 0,
  );
}

/// Nível da semana a partir dos pontos (0–70).
({String nome, int cor}) nivelSemana(int pontos) {
  if (pontos >= 65) return (nome: 'Mestre do Saldo+', cor: 0xFFC9A227);
  if (pontos >= 50) return (nome: 'Controlado', cor: 0xFF2E7D32);
  if (pontos >= 30) return (nome: 'No caminho', cor: 0xFFF9A825);
  return (nome: 'A recomeçar', cor: 0xFFC62828);
}

/// Segunda-feira da semana de [d].
DateTime inicioSemana(DateTime d) {
  final s = soData(d);
  return DateTime(s.year, s.month, s.day - (s.weekday - 1));
}
