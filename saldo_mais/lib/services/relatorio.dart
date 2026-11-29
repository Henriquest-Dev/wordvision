// Relatório mensal: junta os dados de um mês financeiro e gera o PDF (offline).
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/models.dart';
import '../utils/formato.dart';
import 'app_state.dart';
import 'calculo.dart';

class Relatorio {
  final Mes mes;
  final DateTime inicio;
  final DateTime fim; // último dia do mês financeiro (inclusive)
  final List<Gasto> gastos;
  final List<Entrada> entradas;
  final List<Emergencia> emergencias;
  final int guardadoReserva;
  final int guardadoMetas;
  final Map<int, Categoria> categorias;

  Relatorio({
    required this.mes,
    required this.inicio,
    required this.fim,
    required this.gastos,
    required this.entradas,
    required this.emergencias,
    required this.guardadoReserva,
    required this.guardadoMetas,
    required this.categorias,
  });

  int get totalGasto => gastos.fold(0, (a, g) => a + g.valor);
  int get totalRecebido => mes.saldoInicial + entradas.fold(0, (a, e) => a + e.valor);
  int get totalGuardado => guardadoReserva + guardadoMetas;
  int get sobra => totalRecebido - totalGasto - totalGuardado;
  int get dias => fim.difference(inicio).inDays + 1;

  /// Total por categoria, do maior para o menor.
  List<(Categoria?, int)> get porCategoria {
    final m = <int, int>{};
    for (final g in gastos) {
      m[g.categoriaId] = (m[g.categoriaId] ?? 0) + g.valor;
    }
    final l = m.entries.map((e) => (categorias[e.key], e.value)).toList()
      ..sort((a, b) => b.$2.compareTo(a.$2));
    return l;
  }

  /// Total gasto em cada dia do mês (índice 0 = primeiro dia).
  List<int> get porDia {
    final l = List<int>.filled(dias.clamp(1, 45), 0);
    for (final g in gastos) {
      final i = soData(g.dataHora).difference(inicio).inDays;
      if (i >= 0 && i < l.length) l[i] += g.valor;
    }
    return l;
  }

  /// Dia da semana em que mais se gastou (0 = segunda).
  int? get diaSemanaMaisGasto {
    if (gastos.isEmpty) return null;
    final l = List<int>.filled(7, 0);
    for (final g in gastos) {
      l[g.dataHora.weekday - 1] += g.valor;
    }
    var m = 0;
    for (var i = 1; i < 7; i++) {
      if (l[i] > l[m]) m = i;
    }
    return m;
  }

  /// O mês "de referência" é aquele onde cai a maior parte do período
  /// (ex.: 30 out – 29 nov é "novembro").
  String get titulo {
    final r = inicio.add(Duration(days: dias ~/ 2));
    return '${nomeMes(r.month)} ${r.year}';
  }
}

/// Carrega o relatório de um mês (o atual ou um já fechado).
Future<Relatorio> carregarRelatorio(AppState s, Mes m) async {
  final repo = s.repo;
  final meses = await repo.meses(limite: 60);
  // O fim é a véspera do início do mês seguinte (ou do próximo salário).
  final seguinte = meses.where((x) => x.id > m.id).toList()..sort((a, b) => a.id.compareTo(b.id));
  final proximo = seguinte.isNotEmpty
      ? seguinte.first.inicio
      : proximoSalario(m.inicio, s.config.diaSalario);
  final fim = soData(proximo).subtract(const Duration(days: 1));
  final mov = await repo.db.rawQuery(
    'SELECT '
    '(SELECT COALESCE(SUM(valor),0) FROM movimento_reserva WHERE mes_id = ? AND valor > 0) r, '
    '(SELECT COALESCE(SUM(valor),0) FROM movimento_meta WHERE mes_id = ?) m',
    [m.id, m.id],
  );
  return Relatorio(
    mes: m,
    inicio: soData(m.inicio),
    fim: fim.isBefore(m.inicio) ? soData(m.inicio) : fim,
    gastos: await repo.gastosDoMes(m.id),
    entradas: await repo.entradasDoMes(m.id),
    emergencias: await repo.emergencias(mesId: m.id),
    guardadoReserva: mov.first['r'] as int,
    guardadoMetas: mov.first['m'] as int,
    categorias: s.catPorId,
  );
}

/// Gera o relatório em PDF (A4).
Future<Uint8List> gerarPdf(Relatorio r, {required String nome}) async {
  final normal = pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans.ttf'));
  final negrito = pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'));
  final roxo = PdfColor.fromInt(0xFF6B3DF5);
  final cinza = PdfColor.fromInt(0xFF8B8A96);
  final fundo = PdfColor.fromInt(0xFFF5F5F8);
  String v(int x) => '${milhares(x)} MT';

  final doc = pw.Document(
    title: 'Relatório Saldo+ ${r.titulo}',
    theme: pw.ThemeData.withFont(base: normal, bold: negrito),
  );

  pw.Widget caixa(String rotulo, int valor) => pw.Expanded(
    child: pw.Container(
      margin: const pw.EdgeInsets.only(right: 8),
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(color: fundo, borderRadius: pw.BorderRadius.circular(8)),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(rotulo, style: pw.TextStyle(color: cinza, fontSize: 9)),
          pw.SizedBox(height: 3),
          pw.Text(v(valor), style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13)),
        ],
      ),
    ),
  );

  pw.Widget titulo(String t) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 16, bottom: 6),
    child: pw.Text(t, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
  );

  final porDia = r.porDia;
  final maxDia = porDia.fold(1, (a, b) => a > b ? a : b);

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      header: (c) => pw.Row(
        children: [
          pw.Text('Saldo', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          pw.Text(
            '+',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: roxo),
          ),
          pw.Spacer(),
          pw.Text('Relatório de ${r.titulo}', style: pw.TextStyle(color: cinza, fontSize: 10)),
        ],
      ),
      footer: (c) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          '$nome · gerado em ${dataNumerica(DateTime.now())} · página ${c.pageNumber}/${c.pagesCount}',
          style: pw.TextStyle(color: cinza, fontSize: 8),
        ),
      ),
      build: (c) => [
        pw.SizedBox(height: 10),
        pw.Text(
          'Período: ${dataNumerica(r.inicio)} a ${dataNumerica(r.fim)} (${r.dias} dias)',
          style: pw.TextStyle(color: cinza, fontSize: 10),
        ),
        pw.SizedBox(height: 12),
        pw.Row(
          children: [
            caixa('Recebido', r.totalRecebido),
            caixa('Gasto', r.totalGasto),
            caixa('Guardado', r.totalGuardado),
            caixa('Sobra', r.sobra),
          ],
        ),
        titulo('Onde gastaste'),
        pw.TableHelper.fromTextArray(
          headers: ['Categoria', 'Total', '%'],
          data: [
            for (final (c, t) in r.porCategoria)
              [
                c?.nome ?? '?',
                v(t),
                '${r.totalGasto == 0 ? 0 : (t * 100 / r.totalGasto).round()}%',
              ],
          ],
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
          cellStyle: const pw.TextStyle(fontSize: 10),
          headerDecoration: pw.BoxDecoration(color: fundo),
          cellAlignments: {1: pw.Alignment.centerRight, 2: pw.Alignment.centerRight},
          border: null,
        ),
        titulo('Quando gastaste'),
        pw.SizedBox(
          height: 90,
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              for (final d in porDia)
                pw.Expanded(
                  child: pw.Container(
                    margin: const pw.EdgeInsets.symmetric(horizontal: 1),
                    height: 2 + 85 * d / maxDia,
                    color: roxo,
                  ),
                ),
            ],
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          r.diaSemanaMaisGasto == null
              ? 'Sem gastos neste mês.'
              : 'Gastas mais à ${diasSemana[r.diaSemanaMaisGasto!]}. Média por dia: ${v((r.totalGasto / r.dias).round())}.',
          style: pw.TextStyle(color: cinza, fontSize: 9),
        ),
        if (r.emergencias.isNotEmpty) ...[
          titulo('Emergências'),
          pw.TableHelper.fromTextArray(
            headers: ['Data', 'Tipo', 'Descrição', 'Valor', 'Da reserva'],
            data: [
              for (final e in r.emergencias)
                [
                  dataNumerica(e.data),
                  tiposEmergencia[e.tipo] ?? e.tipo,
                  e.descricao,
                  v(e.valor),
                  v(e.daReserva),
                ],
            ],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerDecoration: pw.BoxDecoration(color: fundo),
            border: null,
          ),
        ],
        titulo('Todos os movimentos'),
        pw.TableHelper.fromTextArray(
          headers: ['Data', 'Descrição', 'Categoria', 'Valor'],
          data: [
            for (final x in [
              ...r.gastos.map(
                (g) => (g.dataHora, g.descricao, r.categorias[g.categoriaId]?.nome ?? '', -g.valor),
              ),
              ...r.entradas.map((e) => (e.data, e.descricao, 'Entrada', e.valor)),
            ]..sort((a, b) => a.$1.compareTo(b.$1)))
              [
                '${dataNumerica(x.$1)} ${hora(x.$1)}',
                x.$2,
                x.$3,
                '${x.$4 > 0 ? '+' : ''}${v(x.$4)}',
              ],
          ],
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
          cellStyle: const pw.TextStyle(fontSize: 8.5),
          headerDecoration: pw.BoxDecoration(color: fundo),
          cellAlignments: {3: pw.Alignment.centerRight},
          border: null,
        ),
      ],
    ),
  );
  return doc.save();
}
