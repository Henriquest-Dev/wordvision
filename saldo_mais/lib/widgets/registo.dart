// Fluxo de registo rápido (1 toque) partilhado pelo ecrã Hoje, pelo botão "+"
// e pelos botões do widget do ecrã inicial.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../screens/pausa_screen.dart';
import '../services/app_state.dart';
import '../utils/formato.dart';
import 'comuns.dart';

/// Regista o gasto de um botão rápido.
/// - Internet: pede o motivo; se o limite diário já foi atingido abre o Modo Pausa.
/// - Restantes: regista logo, vibra e mostra "DESFAZER" durante 5 segundos.
Future<void> registarRapido(BuildContext context, BotaoRapido b, {int? valor}) async {
  final s = context.read<AppState>();
  final cat = s.catPorId[b.categoriaId];
  final v = valor ?? b.valor;

  if (cat?.isInternet ?? false) {
    if (s.pausaAplica()) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => PausaScreen(botao: b, valor: v),
        ),
      );
      return;
    }
    final motivo = await pedirMotivoInternet(context);
    if (motivo == null || !context.mounted) return;
    final id = await s.registarGasto(
      categoriaId: b.categoriaId,
      valor: v,
      descricao: b.rotulo,
      origem: 'rapido',
      motivo: motivo,
    );
    if (context.mounted) {
      _confirmar(context, '${b.rotulo.split(' ').first} ${mt(v, forcar: true)}', id);
    }
    return;
  }

  final id = await s.registarGasto(
    categoriaId: b.categoriaId,
    valor: v,
    descricao: b.rotulo,
    origem: 'rapido',
  );
  if (context.mounted) {
    _confirmar(context, '${b.rotulo.split(RegExp(r' \d')).first} ${mt(v, forcar: true)}', id);
  }
}

void _confirmar(BuildContext context, String texto, int id) {
  HapticFeedback.mediumImpact();
  final s = context.read<AppState>();
  snack(
    context,
    'Registado: $texto',
    segundos: 5,
    acao: SnackBarAction(label: 'DESFAZER', onPressed: () => s.apagarGasto(id)),
  );
}

/// Pressão longa: editar o valor só desta vez antes de registar.
Future<void> registarRapidoComValor(BuildContext context, BotaoRapido b) async {
  final v = await pedirValor(
    context,
    titulo: b.rotulo,
    inicial: b.valor,
    ajuda: 'Valor só para este registo:',
  );
  if (v == null || !context.mounted) return;
  await registarRapido(context, b, valor: v);
}

/// Mostra as conquistas desbloqueadas (se houver).
Future<void> celebrarConquistas(BuildContext context) async {
  final s = context.read<AppState>();
  for (final c in s.consumirConquistas()) {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.emoji_events_rounded, size: 56, color: Color(0xFFC9A227)),
        title: Text('Conquista: ${c.nome}', textAlign: TextAlign.center),
        content: Text(c.descricao, textAlign: TextAlign.center),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Boa!'))],
      ),
    );
  }
}
