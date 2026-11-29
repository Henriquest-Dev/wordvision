// Ecrã "Hoje" (4.1): o ecrã principal do app.
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../services/calculo.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../utils/icones.dart';
import '../widgets/comuns.dart';
import '../widgets/registo.dart';
import 'botoes_screen.dart';
import 'conquistas_screen.dart';
import 'entradas_screen.dart';
import 'fechar_mes_screen.dart';
import 'fixas_screen.dart';
import 'gasto_form_screen.dart';
import 'historico_screen.dart';
import 'internet_screen.dart';

class HojeScreen extends StatelessWidget {
  const HojeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: s.carregar,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 120),
          children: [
            const _Cabecalho(),
            const SizedBox(height: 14),
            const _CartaoHoje(),
            ..._avisos(context, s),
            SecaoTitulo(
              'Registo rápido',
              acao: 'Editar',
              onAcao: () =>
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const BotoesScreen())),
            ),
            const _GrelhaRapida(),
            const SizedBox(height: 18),
            _Acoes(s: s),
            const SizedBox(height: 14),
            const _MarcasDoDia(),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Expanded(child: _CartaoInternet()),
                SizedBox(width: 12),
                Expanded(child: _CartaoPontuacao()),
              ],
            ),
            SecaoTitulo(
              'Gastos de hoje',
              acao: 'Ver tudo',
              onAcao: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HistoricoScreen()),
              ),
            ),
            const _ListaHoje(),
          ],
        ),
      ),
    );
  }

  List<Widget> _avisos(BuildContext context, AppState s) {
    final out = <Widget>[];
    void aviso(IconData i, Color c, String t, String? botao, VoidCallback? onTap) {
      out.add(
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Cartao(
            cor: c.withValues(alpha: eEscuro(context) ? 0.22 : 0.1),
            padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
            onTap: onTap,
            child: Row(
              children: [
                Icon(i, color: c),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(t, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.3)),
                ),
                if (botao != null) TextButton(onPressed: onTap, child: Text(botao)),
              ],
            ),
          ),
        ),
      );
    }

    if (s.periodoTerminou) {
      aviso(
        Icons.payments_rounded,
        Cores.verde,
        'Hoje é dia de salário! Fecha o mês e separa já a tua reserva.',
        'Começar',
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const FecharMesScreen(depoisSalario: true)),
        ),
      );
    } else if (!s.salarioRegistado && s.mes.saldoInicial == 0 && s.totalEntradas == 0) {
      aviso(
        Icons.info_rounded,
        Cores.roxo,
        'Ainda não registaste o salário deste mês.',
        'Registar',
        () => abrirSalario(context),
      );
    }
    if (s.limiteNetMes > 0 && s.netMesValor > s.limiteNetMes) {
      aviso(
        Icons.wifi_off_rounded,
        Cores.vermelho,
        'Passaste o limite de internet do mês: ${mt(s.netMesValor)} de ${mt(s.limiteNetMes)}.',
        null,
        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InternetScreen())),
      );
    }
    final porPagar = s.fixasMes.where((f) => !f.paga).toList();
    if (porPagar.isNotEmpty && s.salarioRegistado) {
      aviso(
        Icons.receipt_long_rounded,
        Cores.amarelo,
        '${plural(porPagar.length, 'despesa fixa', 'despesas fixas')} por pagar (${mt(porPagar.fold(0, (a, f) => a + f.valor))}).',
        'Ver',
        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FixasScreen())),
      );
    }
    return out;
  }
}

class _Cabecalho extends StatelessWidget {
  const _Cabecalho();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final dias = s.diasAteSalario;
    return Row(
      children: [
        Container(
          width: 50,
          height: 50,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [Cores.roxo, Cores.lilasForte]),
          ),
          child: Text(
            s.nome.isNotEmpty ? s.nome.characters.first.toUpperCase() : 'S',
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${saudacao(s.agora)}, ${s.nome}!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                '${diasSemanaCurtos[s.agora.weekday - 1]}, ${dataCurta(s.agora)} · ${dias <= 0
                    ? 'salário hoje'
                    : dias == 1
                    ? 'salário amanhã'
                    : 'salário em $dias dias'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5),
              ),
            ],
          ),
        ),
        _BotaoCirculo(
          icon: s.esconder ? Icons.visibility_off_rounded : Icons.visibility_rounded,
          onTap: s.alternarEsconder,
          dica: s.esconder ? 'Mostrar valores' : 'Esconder valores',
        ),
        const SizedBox(width: 8),
        _BotaoCirculo(
          icon: Icons.emoji_events_rounded,
          onTap: () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ConquistasScreen())),
          dica: 'Conquistas',
        ),
      ],
    );
  }
}

class _BotaoCirculo extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String dica;
  const _BotaoCirculo({required this.icon, required this.onTap, required this.dica});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: dica,
      child: Material(
        color: cs.surface,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 48, height: 48, child: Icon(icon, size: 22)),
        ),
      ),
    );
  }
}

/// Cartão grande "Podes gastar hoje" (inspirado no cartão escuro do modelo 1).
class _CartaoHoje extends StatelessWidget {
  const _CartaoHoje();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final d = s.dia;
    final cor = corEstado(d.fracao);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Cores.roxoProfundo, Cores.roxoEscuro, Cores.roxo],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0, 0.55, 1],
        ),
        boxShadow: [
          BoxShadow(
            color: Cores.roxo.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 8, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Podes gastar hoje',
                        style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: cor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          d.fracao > 1
                              ? 'Passaste'
                              : d.fracao > 0.8
                              ? 'Atenção'
                              : 'Dentro',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      mt(d.restante),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Já gastaste hoje: ${mt(d.gastoHoje)} de ${mt(d.limite)}',
                    style: const TextStyle(color: Colors.white, fontSize: 13.5),
                  ),
                  const SizedBox(height: 12),
                  BarraProgresso(d.fracao, cor, altura: 8, fundo: Colors.white24),
                  if (d.acimaDoOrcamento) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'Estás acima do orçamento. Tenta não gastar hoje.',
                      style: TextStyle(
                        color: Color(0xFFFFCDD2),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: _mini('Saldo do mês', mt(s.livre))),
                      Expanded(child: _mini('Reserva', mt(s.saldoReserva))),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Aba lateral colorida (como a aba verde do cartão do modelo 1).
          Container(
            width: 54,
            margin: const EdgeInsets.fromLTRB(0, 12, 12, 12),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(22)),
            child: Column(
              children: [
                Icon(
                  d.fracao > 1
                      ? Icons.warning_rounded
                      : d.fracao > 0.8
                      ? Icons.error_outline_rounded
                      : Icons.check_circle_rounded,
                  color: Colors.white,
                ),
                const SizedBox(height: 10),
                RotatedBox(
                  quarterTurns: 3,
                  child: Text(
                    '${(d.fracao * 100).clamp(0, 999).round()}%',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mini(String r, String v) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(r, style: const TextStyle(color: Colors.white60, fontSize: 12)),
      const SizedBox(height: 2),
      Text(
        v,
        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
      ),
    ],
  );
}

/// Grelha de botões de registo rápido (1 toque).
class _GrelhaRapida extends StatelessWidget {
  const _GrelhaRapida();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (s.botoes.isEmpty) {
      return const EstadoVazio(
        Icons.touch_app_rounded,
        'Ainda não tens botões rápidos. Toca em "Editar" para criar.',
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: s.botoes.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.74,
      ),
      itemBuilder: (context, i) {
        final b = s.botoes[i];
        final c = s.catPorId[b.categoriaId];
        final cs = Theme.of(context).colorScheme;
        final nome = b.rotulo.replaceAll(RegExp(r'\s*\d+$'), '');
        return Material(
          color: cs.surface,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => registarRapido(context, b),
            onLongPress: () => registarRapidoComValor(context, b),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconeCirculo(icone(c?.icone), Color(b.cor), solido: true, tamanho: 40),
                  const SizedBox(height: 6),
                  Text(
                    nome.isEmpty ? b.rotulo : nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    mt(b.valor, forcar: true),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: cs.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Linha de ações redondas (estilo "send · bill · mobile · more").
class _Acoes extends StatelessWidget {
  final AppState s;
  const _Acoes({required this.s});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        BotaoRedondo(
          icon: Icons.payments_rounded,
          rotulo: 'Salário',
          onTap: () => abrirSalario(context),
        ),
        BotaoRedondo(
          icon: Icons.add_card_rounded,
          rotulo: 'Extra',
          onTap: () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ExtraScreen())),
        ),
        BotaoRedondo(
          icon: Icons.receipt_long_rounded,
          rotulo: 'Fixas',
          onTap: () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => const FixasScreen())),
        ),
        BotaoRedondo(
          icon: Icons.wifi_rounded,
          rotulo: 'Internet',
          destaque: true,
          onTap: () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => const InternetScreen())),
        ),
      ],
    );
  }
}

/// Botões "Hoje não comi fora", "Hoje não tive aulas" e "Hoje não gastei".
class _MarcasDoDia extends StatelessWidget {
  const _MarcasDoDia();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (s.hojeEDiaDeAulas) ...[
          FilterChip(
            selected: s.hojeSemComida,
            avatar: Icon(
              Icons.no_meals_rounded,
              size: 18,
              color: s.hojeSemComida ? Theme.of(context).colorScheme.onPrimary : null,
            ),
            label: const Text('Hoje não comi fora'),
            onSelected: (v) => s.marcarHoje(TipoDia.semComidaFora, v),
          ),
          FilterChip(
            selected: s.hojeSemAulas,
            avatar: Icon(
              Icons.event_busy_rounded,
              size: 18,
              color: s.hojeSemAulas ? Theme.of(context).colorScheme.onPrimary : null,
            ),
            label: const Text('Hoje não tive aulas'),
            onSelected: (v) => s.marcarHoje(TipoDia.semAulas, v),
          ),
        ],
        if (s.gastosHoje.isEmpty)
          FilterChip(
            selected: s.hojeSemGastos,
            avatar: Icon(
              Icons.money_off_rounded,
              size: 18,
              color: s.hojeSemGastos ? Theme.of(context).colorScheme.onPrimary : null,
            ),
            label: const Text('Hoje não gastei'),
            onSelected: (v) => s.marcarHoje(TipoDia.semGastos, v),
          ),
      ],
    );
  }
}

/// Mini-cartão "Internet hoje" (cartão roxo cheio, como "Adobe Premium").
class _CartaoInternet extends StatelessWidget {
  const _CartaoInternet();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final limPac = s.config.internetDiaPacotes;
    final passou = s.netHojePacotes > limPac;
    return Cartao(
      cor: passou ? Cores.vermelho : Cores.roxo,
      padding: const EdgeInsets.all(16),
      onTap: () =>
          Navigator.push(context, MaterialPageRoute(builder: (_) => const InternetScreen())),
      child: SizedBox(
        height: 132,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Icon(Icons.wifi_rounded, color: passou ? Cores.vermelho : Cores.roxo),
                ),
                const Spacer(),
                const Icon(Icons.chevron_right_rounded, color: Colors.white),
              ],
            ),
            const Spacer(),
            const Text(
              'Internet hoje',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 2),
            Text(
              '${s.netHojePacotes}/$limPac ${limPac == 1 ? 'pacote' : 'pacotes'} · ${mt(s.netHojeValor)}',
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
            const SizedBox(height: 2),
            Text(
              passou ? 'Acima do limite!' : 'Mês: ${mt(s.netMesValor)}',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cartão "Pontuação da semana" com mini-barras diárias.
class _CartaoPontuacao extends StatelessWidget {
  const _CartaoPontuacao();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final nivel = nivelSemana(s.pontosSemana);
    final ini = inicioSemana(s.hoje);
    final porDia = {for (final p in s.semana) chaveData(p.data): p.total};
    return Cartao(
      padding: const EdgeInsets.all(16),
      onTap: () =>
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ConquistasScreen())),
      child: SizedBox(
        height: 132,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '${s.pontosSemana}',
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
                ),
                Text(
                  '/70',
                  style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            Text(
              nivel.nome,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Color(nivel.cor), fontWeight: FontWeight.w800, fontSize: 13),
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          height:
                              6 + 40 * ((porDia[chaveData(ini.add(Duration(days: i)))] ?? 0) / 10),
                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                          decoration: BoxDecoration(
                            color: chaveData(ini.add(Duration(days: i))) == chaveData(s.hoje)
                                ? cs.primary
                                : cs.primary.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          diasSemanaCurtos[i][0],
                          style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Últimos 5 gastos de hoje (deslizar para apagar, tocar para editar).
class _ListaHoje extends StatelessWidget {
  const _ListaHoje();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (s.gastosHoje.isEmpty) {
      return const Cartao(
        child: EstadoVazio(
          Icons.receipt_rounded,
          'Ainda não há gastos hoje. Toca num botão para registar.',
        ),
      );
    }
    final lista = s.gastosHoje.take(5).toList();
    return Cartao(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Column(
        children: [
          for (final g in lista)
            Dismissible(
              key: ValueKey('g${g.id}'),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                decoration: BoxDecoration(
                  color: Cores.vermelho,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.delete_rounded, color: Colors.white),
              ),
              onDismissed: (_) async {
                await s.apagarGasto(g.id!);
                if (context.mounted) {
                  snack(
                    context,
                    'Gasto apagado',
                    acao: SnackBarAction(
                      label: 'DESFAZER',
                      onPressed: () => s.registarGasto(
                        categoriaId: g.categoriaId,
                        valor: g.valor,
                        descricao: g.descricao,
                        dataHora: g.dataHora,
                        origem: g.origem,
                        motivo: g.motivo,
                        mb: g.mb,
                      ),
                    ),
                  );
                }
              },
              child: LinhaMovimento.gasto(
                g,
                s.catPorId[g.categoriaId],
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => GastoFormScreen(gasto: g)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
