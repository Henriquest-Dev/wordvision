// Testes da carteira: ajuste manual do saldo, pagamentos previstos com
// prioridade, emergências e "desfazer" de qualquer ação.
import 'package:flutter_test/flutter_test.dart';
import 'package:saldo_mais/database/db.dart';
import 'package:saldo_mais/database/repo.dart';
import 'package:saldo_mais/models/models.dart';
import 'package:saldo_mais/services/app_state.dart';
import 'package:saldo_mais/services/integridade.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late AppState s;

  setUp(() async {
    final db = await abrirBaseDados(fabrica: databaseFactoryFfi, caminho: inMemoryDatabasePath);
    s = AppState(Repo(db), relogio: () => DateTime(2026, 11, 29, 10));
    await s.carregar();
  });

  test('ajustar saldo: "tenho agora 5.000" e desfazer', () async {
    expect(s.saldoAtual, 0);
    await s.ajustarSaldo(5000, nota: 'Venda de um website');
    expect(s.saldoAtual, 5000);
    expect(s.livre, 5000);
    final id = s.ultimaAcao!;
    await s.ajustarSaldo(4200);
    expect(s.saldoAtual, 4200);
    // Desfazer o primeiro ajuste remove só esse.
    await s.desfazer(id);
    expect(s.saldoAtual, -800);
    final acoes = await s.repo.acoes();
    expect(acoes.where((a) => a.desfeita).length, 1);
  });

  test('pagamentos previstos: prioridade, pagar e desfazer', () async {
    await s.ajustarSaldo(5000);
    await s.adicionarPagamento(
      nome: 'Propina',
      valor: 1500,
      prioritario: true,
      data: DateTime(2026, 12, 5),
    );
    await s.adicionarPagamento(nome: 'Sapatilhas', valor: 800, prioritario: false);
    expect(s.pagamentosPendentes.first.nome, 'Propina');
    expect(s.pagamentosPrioritarios, 1500);
    // Os pagamentos previstos não mexem no dinheiro que tens, só no livre.
    expect(s.saldoAtual, 5000);
    expect(s.livre, 2700);

    await s.alternarFixa(s.pagamentosPendentes.first);
    expect(s.saldoAtual, 3500);
    expect(s.livre, 2700);
    final pago = s.ultimaAcao!;

    await s.desfazer(pago);
    expect(s.saldoAtual, 5000);
    expect(s.pagamentosPendentes.length, 2);
  });

  test('emergência: sai da reserva primeiro, depois do saldo; desfazer repõe tudo', () async {
    await s.ajustarSaldo(5000);
    await s.depositarReserva(600, 'Depósito');
    expect(s.saldoReserva, 600);
    expect(s.saldoAtual, 4400);

    await s.declararEmergencia(tipo: 'saude', descricao: 'Farmácia', valor: 1000);
    expect(s.saldoReserva, 0);
    expect(s.saldoAtual, 4000); // 600 da reserva + 400 do saldo
    expect(s.emergenciasMes.single.daReserva, 600);

    await s.desfazer(s.ultimaAcao!);
    expect(s.saldoReserva, 600);
    expect(s.saldoAtual, 4400);
    expect(s.emergenciasMes, isEmpty);
  });

  test('desfazer salário, gasto, meta e compra de meta', () async {
    await s.receberSalario(5000);
    final salario = s.ultimaAcao!;
    expect(s.saldoAtual, 5000);
    expect(s.fixasMes, isNotEmpty);

    await s.registarGasto(categoriaId: s.catTransporte!.id!, valor: 60);
    final gasto = s.ultimaAcao!;
    await s.guardarMeta(Meta(nome: 'Roupa', valorAlvo: 500));
    await s.depositarMeta(s.metas.first, 500);
    await s.comprarMeta(s.metas.first, s.categorias.first.id!);
    expect(s.metas.first.concluida, isTrue);

    await s.desfazer(s.ultimaAcao!); // desfaz a compra
    expect(s.metas.first.concluida, isFalse);
    expect(s.metas.first.valorAtual, 500);

    await s.desfazer(gasto);
    await s.desfazer(salario);
    expect(s.totalEntradas, 0);
    expect(s.fixasMes, isEmpty);
    expect(await s.repo.desfazerAcao(salario), isFalse); // não desfaz duas vezes
    expect((await verificarEReparar(s.repo.db)).tudoOk, isTrue);
  });

  test('confirmar o dia conta como registo na pontuação', () async {
    await s.confirmarDia();
    expect(s.hojeConfirmado, isTrue);
    expect(s.semana.firstWhere((p) => p.data == s.hoje).registo, 2);
  });
}
