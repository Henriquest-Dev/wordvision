// Registo rápido (1 toque) partilhado pelo Início, pelo menu "+" e pelo widget.
// Quem chama mostra o aviso com "Desfazer" (avisoComDesfazer).
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../screens/pausa_screen.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/phosphor.dart';
import '../utils/formato.dart';
import 'comuns.dart';

/// Regista o gasto de um botão rápido.
/// - Internet: pede o motivo; se o limite diário já foi atingido abre o Modo Pausa.
/// - Restantes: regista logo.
/// Devolve verdadeiro se o gasto ficou registado.
Future<bool> registarRapido(BuildContext context, BotaoRapido b, {int? valor}) async {
  final s = context.read<AppState>();
  final cat = s.catPorId[b.categoriaId];
  final v = valor ?? b.valor;
  String? motivo;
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
    motivo = await pedirMotivoInternet(context);
    if (motivo == null || !context.mounted) return false;
  }
  await s.registarGasto(
    categoriaId: b.categoriaId,
    valor: v,
    descricao: b.rotulo,
    origem: 'rapido',
    motivo: motivo,
  );
  return true;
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
  final s = context.read<AppState>();
  if (await registarRapido(context, b, valor: v) && context.mounted) {
    avisoComDesfazer(
      context,
      s,
      '${b.rotulo.replaceAll(RegExp(r'\s*\d+$'), '')} · ${mt(v, forcar: true)}',
    );
  }
}

/// Mostra as conquistas desbloqueadas (se houver).
Future<void> celebrarConquistas(BuildContext context) async {
  final s = context.read<AppState>();
  for (final c in s.consumirConquistas()) {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.6, end: 1),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutBack,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: const CirculoIcone(
            PhosphorIconsRegular.trophy,
            tamanho: 72,
            fundo: Cores.lilas,
            cor: Cores.roxo,
          ),
        ),
        title: Text('Conquista: ${c.nome}', textAlign: TextAlign.center),
        content: Text(c.descricao, textAlign: TextAlign.center),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 46)),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
  }
}
