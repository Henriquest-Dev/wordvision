// Fluxo de registo rápido (1 toque) partilhado pelo ecrã Hoje, pelo botão "+"
// e pelos botões do widget do ecrã inicial.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../screens/pausa_screen.dart';
import '../services/app_state.dart';
import '../utils/formato.dart';
import 'animacoes.dart';
import 'comuns.dart';

/// Regista o gasto de um botão rápido.
/// - Internet: pede o motivo; se o limite diário já foi atingido abre o Modo Pausa.
/// - Restantes: regista logo, vibra e mostra "DESFAZER" durante 5 segundos.
/// Devolve verdadeiro se o gasto ficou registado.
Future<bool> registarRapido(BuildContext context, BotaoRapido b, {int? valor}) async {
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
      return false;
    }
    final motivo = await pedirMotivoInternet(context);
    if (motivo == null || !context.mounted) return false;
    final id = await s.registarGasto(
      categoriaId: b.categoriaId,
      valor: v,
      descricao: b.rotulo,
      origem: 'rapido',
      motivo: motivo,
    );
    if (context.mounted) {
      _confirmar(context, '${b.emoji} ${b.rotulo.split(' ').first} ${mt(v, forcar: true)}', id);
    }
    return true;
  }

  final id = await s.registarGasto(
    categoriaId: b.categoriaId,
    valor: v,
    descricao: b.rotulo,
    origem: 'rapido',
  );
  if (context.mounted) {
    _confirmar(
      context,
      '${b.emoji} ${b.rotulo.split(RegExp(r' \d')).first} ${mt(v, forcar: true)}',
      id,
    );
  }
  return true;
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
  if (await registarRapido(context, b, valor: v) && context.mounted) {
    mostrarFlutuante(context, '−${mt(v, forcar: true)}');
  }
}

/// Mostra as conquistas desbloqueadas (se houver).
Future<void> celebrarConquistas(BuildContext context) async {
  final s = context.read<AppState>();
  for (final c in s.consumirConquistas()) {
    if (!context.mounted) return;
    lancarConfetes(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.2, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.elasticOut,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: const Text('🏆', style: TextStyle(fontSize: 64)),
        ),
        title: Text('Conquista: ${c.nome}', textAlign: TextAlign.center),
        content: Text(c.descricao, textAlign: TextAlign.center),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Boa!'))],
      ),
    );
  }
}
