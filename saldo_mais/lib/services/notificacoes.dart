// Notificações locais (4.12): lembretes agendados e alertas imediatos.
// Funciona offline: tudo é agendado no próprio telemóvel.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/models.dart';
import '../utils/formato.dart';
import 'app_state.dart';
import 'calculo.dart';

class Notificacoes {
  Notificacoes._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _iniciado = false;
  static Timer? _debounce;
  static int _idAlerta = 100;

  // Ids fixos dos lembretes agendados.
  static const _idNoite = 1; // 1..8 (um por dia, para saltar os dias confirmados)
  static const _idManha = 10; // 10..16
  static const _idFixas = 20; // 20..39
  static const _idSalario = 40;
  static const _idSalarioAtraso = 41;
  static const _idSemana = 50;
  static const _idBackup = 60;

  static const _lembretes = NotificationDetails(
    android: AndroidNotificationDetails(
      'lembretes',
      'Lembretes',
      channelDescription: 'Lembretes diários, salário, despesas fixas e pontuação',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
  );

  static const _alertas = NotificationDetails(
    android: AndroidNotificationDetails(
      'alertas',
      'Alertas de limite',
      channelDescription: 'Avisos quando passas os limites de gastos',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static Future<void> iniciar() async {
    if (_iniciado) return;
    try {
      tzdata.initializeTimeZones();
      try {
        final tzInfo = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Africa/Maputo'));
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      _iniciado = true;
    } catch (e) {
      debugPrint('Notificações indisponíveis: $e');
    }
  }

  /// Pede autorização para notificações (Android 13+).
  static Future<void> pedirPermissao() async {
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  /// Alerta imediato (limites).
  static Future<void> alertar(Alerta a) async {
    if (!_iniciado) return;
    await _plugin.show(
      id: _idAlerta++,
      title: a.titulo,
      body: a.texto,
      notificationDetails: _alertas,
    );
  }

  /// "Repetir este gasto amanhã": lembrete às 8h do dia seguinte.
  static Future<void> lembrarAmanha(String descricao, int valor) async {
    if (!_iniciado) return;
    final agora = tz.TZDateTime.now(tz.local);
    final quando = tz.TZDateTime(tz.local, agora.year, agora.month, agora.day + 1, 8);
    await _plugin.zonedSchedule(
      id: 1000 + (agora.millisecondsSinceEpoch ~/ 1000) % 100000,
      scheduledDate: quando,
      notificationDetails: _lembretes,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: 'Lembrete de gasto',
      body: 'Ontem marcaste para repetir: $descricao (${mt(valor, forcar: true)}). Já registaste?',
    );
  }

  /// Reagenda todos os lembretes a partir do estado atual (com atraso, para
  /// não repetir o trabalho em cada pequena alteração).
  static void reagendarEmBreve(AppState s) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () => reagendar(s));
  }

  static Future<void> reagendar(AppState s) async {
    if (!_iniciado) return;
    try {
      await _reagendar(s);
    } catch (e) {
      debugPrint('Falha a agendar notificações: $e');
    }
  }

  static tz.TZDateTime _em(DateTime dia, (int, int) h) =>
      tz.TZDateTime(tz.local, dia.year, dia.month, dia.day, h.$1, h.$2);

  static Future<void> _agendar(
    int id,
    tz.TZDateTime quando,
    String titulo,
    String corpo, {
    DateTimeComponents? repetir,
  }) async {
    if (quando.isBefore(tz.TZDateTime.now(tz.local)) && repetir == null) return;
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: quando,
      notificationDetails: _lembretes,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: titulo,
      body: corpo,
      matchDateTimeComponents: repetir,
    );
  }

  static Future<void> _reagendar(AppState s) async {
    final c = s.config;
    for (final id in [
      for (var i = 0; i < 8; i++) _idNoite + i,
      for (var i = 0; i < 7; i++) _idManha + i,
      for (var i = 0; i < 20; i++) _idFixas + i,
      _idSalario,
      _idSalarioAtraso,
      _idSemana,
      _idBackup,
    ]) {
      await _plugin.cancel(id: id);
    }
    final agora = tz.TZDateTime.now(tz.local);
    final hoje = soData(s.agora);

    // 1. Todas as noites: "Confirmaste os gastos de hoje?" (salta os dias já confirmados).
    if (c.bool_('notif_noite')) {
      final confirmados = s.marcados[TipoDia.confirmado] ?? const <String>{};
      for (var i = 0; i < 8; i++) {
        final d = DateTime(hoje.year, hoje.month, hoje.day + i);
        if (confirmados.contains(chaveData(d))) continue;
        final q = _em(d, c.horaDe('hora_noite'));
        if (q.isBefore(agora)) continue;
        await _agendar(
          _idNoite + i,
          q,
          'Confirmaste os gastos de hoje?',
          i == 0 && s.gastosHoje.isNotEmpty
              ? 'Registaste ${s.gastosHoje.length} gasto(s) hoje. Falta alguma coisa?'
              : 'Abre o Saldo+ e confirma o teu dia em 10 segundos.',
        );
      }
    }

    // 2. Aviso de manhã nos próximos dias de aulas, com o valor estimado.
    if (c.bool_('notif_manha')) {
      var n = 0;
      for (var i = 0; i < 8 && n < 7; i++) {
        final d = DateTime(hoje.year, hoje.month, hoje.day + i);
        if (!s.entradaCalc.eDiaDeAulas(d) || !d.isBefore(s.proxSalario)) continue;
        final q = _em(d, c.horaDe('hora_manha'));
        if (q.isBefore(agora)) continue;
        final valor = i == 0 ? s.dia.limite : estimarLimite(s.entradaCalc, d);
        // Pagamentos prioritários previstos para esse dia.
        final pagar = s.pagamentosPendentes
            .where((f) => f.prioritario && chaveData(s.dataPagamento(f)) == chaveData(d))
            .toList();
        await _agendar(
          _idManha + n,
          q,
          'Bom dia',
          'Hoje podes gastar ${mt(valor, forcar: true)}.'
              '${pagar.isEmpty ? '' : ' A pagar hoje: ${pagar.map((f) => f.nome).join(', ')}.'}',
        );
        n++;
      }
    }

    // 3. Despesas fixas por pagar: X dias antes do vencimento.
    if (c.bool_('notif_fixas')) {
      final antes = c.inteiro('fixas_dias_antes');
      var i = 0;
      for (final f in s.fixasMes.where((f) => !f.paga)) {
        if (i >= 20) break;
        final venc = _vencimento(s, f);
        final q = _em(venc.subtract(Duration(days: antes)), (9, 0));
        await _agendar(
          _idFixas + i,
          q.isBefore(agora) ? agora.add(const Duration(hours: 3)) : q,
          'Despesa por pagar',
          '${f.nome}: ${mt(f.valor, forcar: true)} vence a ${dataCurta(venc)}.',
        );
        i++;
      }
    }

    // 4 e 5. Dia do salário e salário em atraso.
    if (c.bool_('notif_salario')) {
      await _agendar(
        _idSalario,
        _em(s.proxSalario, (7, 0)),
        'Hoje é dia de salário!',
        'Separa já a tua reserva antes de gastar.',
      );
      final atraso = s.salarioRegistado ? s.proxSalario : s.mes.inicio;
      await _agendar(
        _idSalarioAtraso,
        _em(atraso.add(const Duration(days: 2)), (19, 0)),
        'Saldo+',
        'Ainda não registaste o salário deste mês.',
      );
    }

    // 6. Domingo à noite: pontuação da semana.
    if (c.bool_('notif_semana')) {
      final dom = inicioSemana(hoje).add(const Duration(days: 6));
      final dif = s.pontosSemana - s.pontosSemanaPassada;
      final nivel = nivelSemana(s.pontosSemana).nome;
      await _agendar(
        _idSemana,
        _em(dom, (20, 0)),
        'Pontuação da semana',
        '${s.pontosSemana} pontos ($nivel), ${dif >= 0 ? '+' : ''}$dif que a semana passada.',
      );
    }

    // 7. Lembrete mensal de backup.
    if (c.bool_('notif_backup')) {
      final ultimo = DateTime.tryParse(c.texto('ultimo_backup'));
      final base = ultimo ?? hoje;
      var q = _em(base.add(const Duration(days: 30)), (18, 0));
      if (q.isBefore(agora)) q = _em(hoje.add(const Duration(days: 1)), (18, 0));
      await _agendar(_idBackup, q, 'Faz um backup', 'Guarda uma cópia dos teus dados do Saldo+.');
    }
  }

  static DateTime _vencimento(AppState s, FixaMes f) {
    if (f.diaVencimento <= 0) return s.mes.inicio;
    final ini = s.mes.inicio;
    var d = diaNoMes(ini.year, ini.month, f.diaVencimento);
    if (d.isBefore(ini)) d = diaNoMes(ini.year, ini.month + 1, f.diaVencimento);
    return d;
  }
}
