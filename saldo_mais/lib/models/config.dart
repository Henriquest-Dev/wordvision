// Configurações do utilizador (tabela config: chave/valor) com leitura tipada.

class Config {
  final Map<String, String> valores;
  Config(this.valores);

  /// Valores iniciais (perfil descrito no enunciado). Todos editáveis.
  static const padrao = <String, String>{
    'nome': '',
    'salario': '5000',
    'extra_medio': '0', // outras entradas, média por mês (questionário)
    'extra_desc': '',
    'comida_valor_dia': '45', // quanto gasta num dia em que come fora
    'comida_dias_semana': '5', // em quantos dias por semana come fora
    'dia_salario': '30',
    'dias_aulas': '1,2,3,4,5', // 1 = segunda ... 7 = domingo
    'transporte_dia': '60',
    'comida_dia': '45',
    'internet_dia_pacotes': '1',
    'internet_dia_valor': '25',
    'internet_mes': '500',
    'reserva_modo': 'pct', // pct | valor
    'reserva_pct': '10',
    'reserva_valor': '500',
    'reserva_meta': '3000',
    'tema': 'auto', // auto | claro | escuro
    'decimais': '0', // mostrar ",00" nos valores
    'pin': '',
    'biometria': '0',
    'esconder_ao_abrir': '0',
    'pausa_ativa': '1',
    'pausa_a_partir': '2', // a partir do 2.º pacote do dia
    'pausa_segundos': '10',
    'notif_noite': '1',
    'hora_noite': '21:00',
    'notif_manha': '1',
    'hora_manha': '06:30',
    'notif_limites': '1',
    'notif_fixas': '1',
    'fixas_dias_antes': '2',
    'notif_salario': '1',
    'notif_semana': '1',
    'notif_backup': '1',
    'onboarding_feito': '0',
    'questionario_feito': '0', // questionário longo (aparece uma vez, também após atualizar)
    'ultimo_backup': '',
    'recorde_streak': '0',
  };

  String texto(String k) => valores[k] ?? padrao[k] ?? '';
  int inteiro(String k) => int.tryParse(texto(k)) ?? int.tryParse(padrao[k] ?? '') ?? 0;
  bool bool_(String k) => texto(k) == '1';

  String get nome => texto('nome');
  int get salario => inteiro('salario');
  int get diaSalario => inteiro('dia_salario').clamp(1, 31);
  int get transporteDia => inteiro('transporte_dia');
  int get comidaDia => inteiro('comida_dia');
  int get internetDiaPacotes => inteiro('internet_dia_pacotes');
  int get internetDiaValor => inteiro('internet_dia_valor');
  int get internetMes => inteiro('internet_mes');
  bool get onboardingFeito => bool_('onboarding_feito');
  bool get pausaAtiva => bool_('pausa_ativa');
  int get pausaAPartir => inteiro('pausa_a_partir').clamp(1, 20);
  int get pausaSegundos => inteiro('pausa_segundos').clamp(0, 30);
  String get pin => texto('pin');
  bool get temPin => pin.isNotEmpty;
  bool get biometria => bool_('biometria');
  String get tema => texto('tema');

  /// Dias de aulas/trabalho (1 = segunda ... 7 = domingo).
  Set<int> get diasAulas =>
      texto('dias_aulas').split(',').map((e) => int.tryParse(e.trim())).whereType<int>().toSet();

  /// Valor sugerido para a reserva em cada salário.
  int reservaSugerida(int salario) {
    if (texto('reserva_modo') == 'valor') return inteiro('reserva_valor');
    return (salario * inteiro('reserva_pct') / 100).round();
  }

  /// Converte "21:00" em (hora, minuto).
  (int, int) horaDe(String k) {
    final p = texto(k).split(':');
    final h = int.tryParse(p.first) ?? 21;
    final m = p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0;
    return (h.clamp(0, 23), m.clamp(0, 59));
  }
}
