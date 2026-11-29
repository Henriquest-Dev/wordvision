// Funções de formatação: moeda (Metical), datas e textos em português de Moçambique.

/// Valor global: quando verdadeiro, os valores são mostrados como "••••".
/// É controlado pelo AppState (opção "esconder valores").
bool esconderValores = false;

/// Quando verdadeiro, os valores mostram ",00" (formato de moeda nas Definições).
bool mostrarDecimais = false;

/// Formata um inteiro com ponto nos milhares: 1250 -> "1.250".
String milhares(int v) {
  final neg = v < 0;
  final s = v.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '${neg ? '-' : ''}$buf';
}

/// Formata um valor em Meticais: 1250 -> "1.250 MT".
/// Respeita a opção "esconder valores" salvo se [forcar] for verdadeiro.
String mt(int v, {bool forcar = false, bool sinal = false}) {
  if (esconderValores && !forcar) return '•••• MT';
  final prefixo = sinal && v > 0 ? '+' : '';
  return '$prefixo${milhares(v)}${mostrarDecimais ? ',00' : ''} MT';
}

/// Converte texto digitado ("1.250", "1250", "1 250") em inteiro.
int? lerValor(String texto) {
  final limpo = texto.replaceAll(RegExp(r'[^0-9]'), '');
  if (limpo.isEmpty) return null;
  return int.tryParse(limpo);
}

const _meses = [
  'janeiro',
  'fevereiro',
  'março',
  'abril',
  'maio',
  'junho',
  'julho',
  'agosto',
  'setembro',
  'outubro',
  'novembro',
  'dezembro',
];
const _mesesCurtos = [
  'jan',
  'fev',
  'mar',
  'abr',
  'mai',
  'jun',
  'jul',
  'ago',
  'set',
  'out',
  'nov',
  'dez',
];
const diasSemana = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'];
const diasSemanaCurtos = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

String nomeMes(int m) => _meses[m - 1];
String nomeMesCurto(int m) => _mesesCurtos[m - 1];

/// "sexta-feira, 29 de novembro" (forma longa usada no cabeçalho).
String dataLonga(DateTime d) {
  final dia = diasSemana[d.weekday - 1];
  final sufixo = d.weekday <= 5 ? '-feira' : '';
  return '$dia$sufixo, ${d.day} de ${nomeMes(d.month)}';
}

/// "29 nov".
String dataCurta(DateTime d) => '${d.day} ${nomeMesCurto(d.month)}';

/// "29/11/2026".
String dataNumerica(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// "14:05".
String hora(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// Data sem horas (meia-noite local).
DateTime soData(DateTime d) => DateTime(d.year, d.month, d.day);

/// Chave de data "2026-11-29" usada na base de dados.
String chaveData(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime lerChaveData(String s) => DateTime.parse(s);

/// Saudação de acordo com a hora do dia.
String saudacao(DateTime agora) {
  if (agora.hour < 12) return 'Bom dia';
  if (agora.hour < 18) return 'Boa tarde';
  return 'Boa noite';
}

/// Texto relativo para listas: "Hoje", "Ontem" ou "29 nov".
String diaRelativo(DateTime d, DateTime hoje) {
  final a = soData(d);
  final h = soData(hoje);
  final dif = h.difference(a).inDays;
  if (dif == 0) return 'Hoje';
  if (dif == 1) return 'Ontem';
  return '${diasSemanaCurtos[a.weekday - 1]}, ${dataCurta(a)}';
}

/// Plural simples: plural(1, 'dia', 'dias') -> "1 dia".
String plural(int n, String um, String varios) => '$n ${n == 1 ? um : varios}';

/// Número com vírgula decimal (1 casa só quando é menor que 10): 0.4 -> "0,4".
String decimal(double v) =>
    v.toStringAsFixed(v < 10 && v != v.roundToDouble() ? 1 : 0).replaceAll('.', ',');
