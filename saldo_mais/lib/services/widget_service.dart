// Widget no ecrã inicial do Android (4.13).
// - Pequeno: "Podes gastar hoje" + saldo do mês.
// - Médio: o anterior + 4 botões rápidos que registam sem abrir o app.
//   Botões de internet abrem sempre o app (o motivo é obrigatório e o
//   Modo Pausa pode aplicar-se).
import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';

import '../database/db.dart';
import '../database/repo.dart';
import '../utils/formato.dart';
import 'app_state.dart';

class WidgetService {
  WidgetService._();

  static const _pequeno = 'mz.saldomais.saldo_mais.SaldoWidgetPequeno';
  static const _medio = 'mz.saldomais.saldo_mais.SaldoWidgetMedio';

  static Future<void> iniciar() async {
    try {
      await HomeWidget.registerInteractivityCallback(widgetCallback);
    } catch (e) {
      debugPrint('Widget indisponível: $e');
    }
  }

  /// Atualiza os dados mostrados nos widgets.
  static Future<void> atualizar(AppState s) async {
    try {
      await HomeWidget.saveWidgetData<String>('podes_gastar', mt(s.dia.restante, forcar: true));
      await HomeWidget.saveWidgetData<String>(
        'podes_sub',
        'de ${mt(s.dia.limite, forcar: true)} · gasto ${mt(s.dia.gastoHoje, forcar: true)}',
      );
      await HomeWidget.saveWidgetData<String>(
        'saldo_mes',
        'Saldo do mês: ${mt(s.livre, forcar: true)}',
      );
      await HomeWidget.saveWidgetData<int>(
        'estado',
        s.dia.fracao > 1 ? 2 : (s.dia.fracao > 0.8 ? 1 : 0),
      );
      for (var i = 0; i < 4; i++) {
        final b = i < s.botoes.length ? s.botoes[i] : null;
        final net = b != null && (s.catPorId[b.categoriaId]?.isInternet ?? false);
        await HomeWidget.saveWidgetData<String>('btn${i}_rotulo', b?.rotulo ?? '');
        await HomeWidget.saveWidgetData<int>('btn${i}_id', b?.id ?? 0);
        await HomeWidget.saveWidgetData<bool>('btn${i}_net', net);
      }
      await HomeWidget.updateWidget(qualifiedAndroidName: _pequeno);
      await HomeWidget.updateWidget(qualifiedAndroidName: _medio);
    } catch (e) {
      debugPrint('Falha a atualizar widget: $e');
    }
  }
}

/// Executado em segundo plano quando se toca num botão do widget
/// (URI: saldomais://registar?botao=ID).
@pragma('vm:entry-point')
Future<void> widgetCallback(Uri? uri) async {
  if (uri == null || uri.host != 'registar') return;
  final id = int.tryParse(uri.queryParameters['botao'] ?? '');
  if (id == null) return;
  WidgetsFlutterBinding.ensureInitialized();
  final db = await abrirBaseDados();
  final s = AppState(Repo(db));
  await s.carregar();
  final b = await s.repo.botaoPorId(id);
  if (b == null) return;
  await s.registarGasto(
    categoriaId: b.categoriaId,
    valor: b.valor,
    descricao: b.rotulo,
    origem: 'rapido',
  );
  await WidgetService.atualizar(s);
}
