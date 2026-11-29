// Dados de exemplo (botão "Carregar dados de teste" nas Definições, só em debug).
import 'dart:math';

import '../models/models.dart';
import 'app_state.dart';

Future<void> carregarDadosTeste(AppState s) async {
  final r = Random(7);
  final repo = s.repo;
  await repo.gravarConfig({'nome': 'Lord', 'onboarding_feito': '1'});
  await s.carregar();
  if (!s.salarioRegistado) {
    await s.receberSalario(s.config.salario);
    await s.separarParaMim(reserva: 500, metasValores: {}, naoConsegui: false);
  }
  await s.guardarMeta(
    Meta(
      nome: 'Roupa',
      valorAlvo: 5000,
      icone: 'roupa',
      dataAlvo: s.hoje.add(const Duration(days: 75)),
    ),
  );
  await s.guardarMeta(Meta(nome: 'Portátil novo', valorAlvo: 25000, icone: 'portatil'));
  final roupa = s.metas.firstWhere((m) => m.nome == 'Roupa');
  await repo.movimentarMeta(roupa.id!, 1200, 'Depósito', s.mes.id);

  final net = s.catInternet!.id!;
  final transp = s.catTransporte!.id!;
  final comida = s.catComida!.id!;
  // Gastos dos dias anteriores do mês.
  var d = s.mes.inicio;
  while (d.isBefore(s.hoje)) {
    if (s.config.diasAulas.contains(d.weekday)) {
      await repo.inserirGasto(
        Gasto(
          mesId: s.mes.id,
          categoriaId: transp,
          descricao: 'Chapa ida e volta',
          valor: 60,
          dataHora: DateTime(d.year, d.month, d.day, 7, 10),
          origem: 'rapido',
        ),
      );
      if (r.nextBool()) {
        await repo.inserirGasto(
          Gasto(
            mesId: s.mes.id,
            categoriaId: comida,
            descricao: 'Pão',
            valor: 26,
            dataHora: DateTime(d.year, d.month, d.day, 12, 30),
            origem: 'rapido',
          ),
        );
      }
    }
    final pacotes = r.nextInt(3);
    for (var i = 0; i < pacotes; i++) {
      await repo.inserirGasto(
        Gasto(
          mesId: s.mes.id,
          categoriaId: net,
          descricao: 'Internet 25',
          valor: 25,
          dataHora: DateTime(d.year, d.month, d.day, 9 + i * 5, 0),
          origem: 'rapido',
          motivo: r.nextBool() ? 'trabalho' : 'lazer',
          mb: 1280,
        ),
      );
    }
    d = DateTime(d.year, d.month, d.day + 1);
  }
  await repo.registarPausa(25, 'desistiu', 'lazer');
  await s.carregar();
  await s.adicionarPagamento(
    nome: 'Propina de dezembro',
    valor: 1500,
    prioritario: true,
    data: s.hoje.add(const Duration(days: 3)),
  );
  await s.adicionarPagamento(nome: 'Sapatilhas', valor: 800, prioritario: false);
  await s.adicionarPagamento(
    nome: 'Recarga Vodacom',
    valor: 200,
    prioritario: true,
    data: s.hoje.add(const Duration(days: 1)),
  );
  await s.receberExtra(descricao: 'Website para cliente', valor: 3000);
  await s.declararEmergencia(tipo: 'saude', descricao: 'Farmácia', valor: 350);
}
