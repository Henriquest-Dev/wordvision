// Backup e dados (4.15): exportar/importar .json, exportar mês em .csv.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../utils/formato.dart';
import '../widgets/comuns.dart';
import 'app_state.dart';
import 'integridade.dart';

class Backup {
  Backup._();

  /// Pergunta se o utilizador quer guardar o ficheiro ou partilhar (WhatsApp/Drive).
  static Future<void> entregarFicheiro(
    BuildContext context,
    String nome,
    Uint8List bytes,
    String mime,
  ) async {
    final destino = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(PhosphorIconsRegular.downloadSimple),
              title: const Text('Guardar no telemóvel'),
              subtitle: const Text('Escolhe a pasta (ex.: Downloads)'),
              onTap: () => Navigator.pop(c, 'guardar'),
            ),
            ListTile(
              leading: const Icon(PhosphorIconsRegular.shareNetwork),
              title: const Text('Partilhar'),
              subtitle: const Text('WhatsApp, Google Drive, e-mail…'),
              onTap: () => Navigator.pop(c, 'partilhar'),
            ),
          ],
        ),
      ),
    );
    if (destino == null || !context.mounted) return;
    if (destino == 'guardar') {
      final uri = await FilePicker.saveFile(fileName: nome, bytes: bytes, mimeType: mime);
      if (context.mounted && uri != null) snack(context, 'Ficheiro guardado: $nome');
    } else {
      final dir = await getTemporaryDirectory();
      final f = File(p.join(dir.path, nome));
      await f.writeAsBytes(bytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(f.path, mimeType: mime)],
          subject: nome,
        ),
      );
    }
  }

  static Future<void> exportarJson(BuildContext context, AppState s) async {
    final dados = await s.repo.exportarTudo();
    final json = const JsonEncoder.withIndent(' ').convert({
      'app': 'saldo_mais',
      'versao': 1,
      'exportado_em': DateTime.now().toIso8601String(),
      'tabelas': dados,
    });
    final nome = 'saldo_mais_backup_${chaveData(DateTime.now())}.json';
    if (!context.mounted) return;
    await entregarFicheiro(
      context,
      nome,
      Uint8List.fromList(utf8.encode(json)),
      'application/json',
    );
    await s.gravarConfig({'ultimo_backup': DateTime.now().toIso8601String()});
  }

  static Future<void> importarJson(BuildContext context, AppState s) async {
    final ficheiros = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (ficheiros.isEmpty || !context.mounted) return;
    Map<String, dynamic> dados;
    try {
      final texto = utf8.decode(await ficheiros.first.readAsBytes());
      final raiz = jsonDecode(texto) as Map<String, dynamic>;
      if (raiz['app'] != 'saldo_mais') throw const FormatException('Não é um backup do Saldo+');
      dados = raiz['tabelas'] as Map<String, dynamic>;
    } catch (e) {
      if (context.mounted) snack(context, 'Ficheiro inválido: não é um backup do Saldo+.');
      return;
    }
    if (!context.mounted) return;
    final ok = await confirmar(
      context,
      titulo: 'Importar backup?',
      texto: 'Isto SUBSTITUI todos os dados atuais pelos do ficheiro.',
      sim: 'Substituir',
      perigo: true,
    );
    if (!ok) return;
    // Rede de segurança: guarda o estado atual antes de o substituir.
    await CopiasLocais.guardar(s.repo, forcar: true);
    await s.repo.importarTudo(dados);
    await s.carregar();
    if (context.mounted) snack(context, 'Backup importado com sucesso.');
  }

  /// Histórico do mês atual em CSV (separador ";" para abrir bem no Excel em português).
  static Future<void> exportarCsvMes(BuildContext context, AppState s) async {
    String campo(String v) => '"${v.replaceAll('"', '""')}"';
    final linhas = <String>['Data;Hora;Tipo;Categoria;Descrição;Motivo;Valor (MT)'];
    final itens = <(DateTime, String)>[];
    for (final g in s.gastosMes) {
      itens.add((
        g.dataHora,
        [
          dataNumerica(g.dataHora),
          hora(g.dataHora),
          'Gasto',
          campo(s.catPorId[g.categoriaId]?.nome ?? ''),
          campo(g.descricao),
          g.motivo ?? '',
          '-${g.valor}',
        ].join(';'),
      ));
    }
    for (final e in s.entradasMes) {
      itens.add((
        e.data,
        [
          dataNumerica(e.data),
          hora(e.data),
          'Entrada',
          '',
          campo(e.descricao),
          '',
          '${e.valor}',
        ].join(';'),
      ));
    }
    itens.sort((a, b) => a.$1.compareTo(b.$1));
    linhas.addAll(itens.map((i) => i.$2));
    final bytes = Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(linhas.join('\r\n'))]);
    final nome = 'saldo_mais_${s.mes.ano}_${s.mes.mes.toString().padLeft(2, '0')}.csv';
    await entregarFicheiro(context, nome, bytes, 'text/csv');
  }
}
