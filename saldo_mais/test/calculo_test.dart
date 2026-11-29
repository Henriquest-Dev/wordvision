// Testes das regras de cálculo e do fluxo principal (salário, gastos, fecho do mês).
import 'package:flutter_test/flutter_test.dart';
import 'package:saldo_mais/database/db.dart';
import 'package:saldo_mais/database/repo.dart';
import 'package:saldo_mais/models/models.dart';
import 'package:saldo_mais/services/app_state.dart';
import 'package:saldo_mais/services/calculo.dart';
import 'package:saldo_mais/utils/formato.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('formato', () {
    test('mt formata com ponto nos milhares', () {
      expect(mt(1250, forcar: true), '1.250 MT');
      expect(mt(35000, forcar: true), '35.000 MT');
      expect(mt(25, forcar: true), '25 MT');
      expect(mt(-1500, forcar: true), '-1.500 MT');
      expect(lerValor('1.250'), 1250);
    });
  });

  group('datas do mês financeiro', () {
    test('salário no dia 30, hoje 29/11', () {
      final ini = ultimoSalario(DateTime(2026, 11, 29), 30);
      expect(ini, DateTime(2026, 10, 30));
      expect(proximoSalario(ini, 30), DateTime(2026, 11, 30));
    });
    test('dia 30 em fevereiro ajusta para o último dia', () {
      expect(proximoSalario(DateTime(2027, 1, 30), 30), DateTime(2027, 2, 28));
      expect(proximoSalario(DateTime(2027, 2, 28), 30), DateTime(2027, 3, 30));
    });
  });

  group('podes gastar hoje', () {
    test('fórmula do enunciado', () {
      // Segunda-feira 2/11/2026; salário a 30/11 → 28 dias restantes (incl. hoje).
      final e = EntradaCalculo(
        livre: 3500,
        gastosHoje: 0,
        hoje: DateTime(2026, 11, 2),
        proximoSalario: DateTime(2026, 11, 30),
        diasAulas: {1, 2, 3, 4, 5},
        transporteDia: 60,
        comidaDia: 45,
      );
      expect(e.diasRestantes, 28);
      // Dias de aulas de 3/11 a 29/11: 19 → 19 × 105 = 1995.
      expect(e.diasAulasFuturos, 19);
      expect(e.previstosFuturos, 1995);
      expect(e.previstoHoje, 105);
      // (3500 − 1995 − 105) / 28 + 105 = 50 + 105 = 155
      final r = calcularDia(e);
      expect(r.limite, 155);
      expect(r.restante, 155);
    });

    test('gastos de hoje consomem o limite sem o alterar', () {
      final e = EntradaCalculo(
        livre: 3500 - 60,
        gastosHoje: 60,
        hoje: DateTime(2026, 11, 2),
        proximoSalario: DateTime(2026, 11, 30),
        diasAulas: {1, 2, 3, 4, 5},
        transporteDia: 60,
        comidaDia: 45,
      );
      final r = calcularDia(e);
      expect(r.limite, 155);
      expect(r.restante, 95);
    });

    test('não comi fora e sem aulas reduzem os previstos', () {
      final e = EntradaCalculo(
        livre: 3500,
        gastosHoje: 0,
        hoje: DateTime(2026, 11, 2),
        proximoSalario: DateTime(2026, 11, 30),
        diasAulas: {1, 2, 3, 4, 5},
        transporteDia: 60,
        comidaDia: 45,
        semComida: {'2026-11-02'},
        semAulas: {'2026-11-03'},
      );
      expect(e.previstoHoje, 60);
      expect(e.previstosFuturos, 18 * 105);
    });

    test('resultado negativo mostra 0 e aviso', () {
      final r = calcularDia(
        EntradaCalculo(
          livre: -3000,
          gastosHoje: 0,
          hoje: DateTime(2026, 11, 2),
          proximoSalario: DateTime(2026, 11, 30),
          diasAulas: {1, 2, 3, 4, 5},
          transporteDia: 60,
          comidaDia: 45,
        ),
      );
      expect(r.limite, 0);
      expect(r.acimaDoOrcamento, true);
    });
  });

  group('pontuação', () {
    test('dia perfeito vale 10', () {
      final p = pontosDoDia(
        pacotesInternet: 1,
        valorInternet: 25,
        limitePacotes: 1,
        limiteValorInternet: 25,
        gastoDia: 100,
        limiteDia: 155,
        registou: true,
        desistiuPausa: true,
      );
      expect(p.internet + p.orcamento + p.registo + p.pausa, 10);
    });
    test('níveis', () {
      expect(nivelSemana(20).nome, 'A recomeçar');
      expect(nivelSemana(40).nome, 'No caminho');
      expect(nivelSemana(55).nome, 'Controlado');
      expect(nivelSemana(66).nome, 'Mestre do Saldo+');
    });
  });

  group('fluxo completo com base de dados', () {
    late AppState s;
    var agora = DateTime(2026, 11, 30, 9);

    setUp(() async {
      agora = DateTime(2026, 11, 30, 9);
      final db = await abrirBaseDados(fabrica: databaseFactoryFfi, caminho: inMemoryDatabasePath);
      s = AppState(Repo(db), relogio: () => agora);
      await s.carregar();
    });

    test('salário, fixas, separar, gastos e fechar mês', () async {
      expect(s.mes.inicio, DateTime(2026, 11, 30));
      expect(s.proxSalario, DateTime(2026, 12, 30));

      final fixas = await s.receberSalario(5000);
      expect(fixas, 1000);
      expect(s.livre, 4000);

      await s.separarParaMim(reserva: 500, metasValores: {}, naoConsegui: false);
      expect(s.livre, 3500);
      expect(s.saldoReserva, 500);

      final net = s.catInternet!;
      await s.registarGasto(categoriaId: net.id!, valor: 25, motivo: 'trabalho', origem: 'rapido');
      expect(s.livre, 3475);
      expect(s.netHojePacotes, 1);
      expect(s.pausaAplica(), true); // o próximo seria o 2.º pacote do dia
      expect(s.dia.gastoHoje, 25);

      // Pagar a fixa não altera o livre (já estava descontada).
      await s.alternarFixa(s.fixasMes.first);
      expect(s.livre, 3475);

      // Extra dividido: 50% reserva.
      await s.receberExtra(descricao: 'Website', valor: 2000, paraReserva: 1000);
      expect(s.livre, 4475);
      expect(s.saldoReserva, 1500);

      // Retirar da reserva volta ao mês.
      await s.retirarReserva(200, 'Emergência');
      expect(s.livre, 4675);
      expect(s.saldoReserva, 1300);

      // Desfazer um gasto.
      final id = await s.registarGasto(categoriaId: net.id!, valor: 25, motivo: 'lazer');
      await s.apagarGasto(id);
      expect(s.livre, 4675);

      // Fechar o mês e transitar a sobra.
      agora = DateTime(2026, 12, 30, 8);
      await s.carregar();
      expect(s.periodoTerminou, true);
      await s.fecharMes('transitar');
      expect(s.mes.saldoInicial, 4675);
      expect(s.livre, 4675);
      expect(s.mes.inicio, DateTime(2026, 12, 30));
    });

    test('metas e compra', () async {
      await s.receberSalario(5000);
      await s.guardarMeta(Meta(nome: 'Roupa', valorAlvo: 1000));
      final m = s.metas.first;
      final atingida = await s.depositarMeta(m, 1000);
      expect(atingida, isNotNull);
      expect(s.livre, 3000);
      await s.comprarMeta(s.metas.first, s.categorias.first.id!);
      expect(s.livre, 3000); // sai da meta, não do saldo livre
      expect(s.metas.first.concluida, true);
    });

    test('backup exporta e importa', () async {
      await s.receberSalario(5000);
      final dados = await s.repo.exportarTudo();
      await s.repo.apagarTudo();
      await s.carregar();
      expect(s.totalEntradas, 0);
      await s.repo.importarTudo(dados);
      await s.carregar();
      expect(s.totalEntradas, 5000);
    });
  });
}
