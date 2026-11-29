// Ecrã "Início", fiel ao modelo roxo: saudação em duas linhas, cartão lilás
// com o saldo disponível, próximos pagamentos (o prioritário em roxo),
// registo rápido e transações recentes.
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../services/calculo.dart';
import '../theme/app_theme.dart';
import '../theme/phosphor.dart';
import '../utils/formato.dart';
import '../utils/icones.dart';
import '../widgets/acoes_rapidas.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';
import '../widgets/registo.dart';
import 'botoes_screen.dart';
import 'conquistas_screen.dart';
import 'entradas_screen.dart';
import 'fechar_mes_screen.dart';
import 'gasto_form_screen.dart';
import 'historico_screen.dart';
import 'internet_screen.dart';
import 'pagamentos_screen.dart';

class InicioScreen extends StatelessWidget {
  /// Muda de separador (0 Início, 1 Carteira, 2 Relatórios, 3 Perfil).
  final ValueChanged<int> irPara;
  const InicioScreen({super.key, required this.irPara});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    var i = 0;
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: Cores.roxo,
        onRefresh: s.carregar,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(kGutter, 14, kGutter, 130),
          children: [
            Surgir(indice: i++, child: const _Cabecalho()),
            const SizedBox(height: 22),
            Surgir(indice: i++, child: const _CartaoSaldo()),
            ..._avisos(context, s).map((w) => Surgir(indice: i++, child: w)),
            Surgir(
              indice: i++,
              child: SecaoTitulo(
                'Próximos pagamentos',
                acao: 'Ver todos',
                onAcao: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PagamentosScreen()),
                ),
              ),
            ),
            Surgir(indice: i++, child: const _ProximosPagamentos()),
            Surgir(
              indice: i++,
              child: SecaoTitulo(
                'Registo rápido',
                acao: 'Editar',
                onAcao: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BotoesScreen()),
                ),
              ),
            ),
            Surgir(indice: i++, child: const _RegistoRapido()),
            const SizedBox(height: 6),
            Surgir(indice: i++, child: const _ResumoHoje()),
            Surgir(
              indice: i++,
              child: SecaoTitulo(
                'Transações recentes',
                acao: 'Ver todas',
                onAcao: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HistoricoScreen()),
                ),
              ),
            ),
            Surgir(indice: i++, child: const _Transacoes()),
          ],
        ),
      ),
    );
  }

  List<Widget> _avisos(BuildContext context, AppState s) {
    final out = <Widget>[];
    void aviso(IconData i, String t, String botao, VoidCallback onTap, {bool lilas = false}) {
      out.add(
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Cartao(
            gradiente: lilas && !eEscuro(context) ? Cores.gradienteLilas : null,
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
            onTap: onTap,
            child: Row(
              children: [
                CirculoIcone(i, tamanho: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(t, style: const TextStyle(fontWeight: FontWeight.w500, height: 1.3)),
                ),
                TextButton(onPressed: onTap, child: Text(botao)),
              ],
            ),
          ),
        ),
      );
    }

    if (s.periodoTerminou) {
      aviso(
        PhosphorIconsRegular.money,
        'Hoje é dia de salário. Fecha o mês e separa a tua reserva.',
        'Começar',
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const FecharMesScreen(depoisSalario: true)),
        ),
        lilas: true,
      );
    }
    if (!s.hojeConfirmado && s.agora.hour >= 17) {
      aviso(
        PhosphorIconsRegular.checkCircle,
        'Confirmaste os gastos de hoje?',
        'Confirmar',
        () => abrirConfirmarDia(context),
        lilas: true,
      );
    }
    if (s.limiteNetMes > 0 && s.netMesValor > s.limiteNetMes) {
      aviso(
        PhosphorIconsRegular.wifiSlash,
        'Passaste o limite de internet do mês (${mt(s.netMesValor)} de ${mt(s.limiteNetMes)}).',
        'Ver',
        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InternetScreen())),
      );
    }
    return out;
  }
}

// ───────────────────────── Cabeçalho ─────────────────────────

class _Cabecalho extends StatelessWidget {
  const _Cabecalho();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context).textTheme;
    final alerta = !s.hojeConfirmado && s.agora.hour >= 17;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${saudacao(s.agora)},',
                style: t.headlineMedium!.copyWith(fontWeight: FontWeight.w400),
              ),
              Text(
                '${s.nome}!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.headlineMedium!.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        BotaoCirculo(
          icon: s.esconder ? PhosphorIconsRegular.eyeSlash : PhosphorIconsRegular.eye,
          onTap: s.alternarEsconder,
          dica: s.esconder ? 'Mostrar valores' : 'Esconder valores',
        ),
        const SizedBox(width: 10),
        BotaoCirculo(
          icon: PhosphorIconsRegular.bell,
          ponto: alerta,
          onTap: () => abrirConfirmarDia(context),
          dica: 'Confirmar o dia',
        ),
      ],
    );
  }
}

// ───────────────────────── Cartão de saldo ─────────────────────────

class _CartaoSaldo extends StatelessWidget {
  const _CartaoSaldo();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final escuro = eEscuro(context);
    final d = s.dia;
    final dias = s.diasAteSalario;
    final muted = escuro ? cs.onSurfaceVariant : const Color(0xFF6E6A85);
    return Cartao(
      gradiente: escuro ? null : Cores.gradienteSaldo,
      cor: escuro ? Cores.cartaoEscuro : null,
      raio: 26,
      padding: const EdgeInsets.fromLTRB(22, 22, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Saldo disponível', style: TextStyle(color: muted, fontSize: 14)),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: NumeroAnimado(
                        s.saldoAtual,
                        estilo: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Tooltip(
                message: 'Atualizar saldo',
                child: Pressionavel(
                  onTap: () => abrirAjustarSaldo(context),
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(color: cs.surface, shape: BoxShape.circle),
                    child: Icon(PhosphorIconsRegular.plus, color: cs.onSurface, size: 24),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: _mini(context, 'Livre após pagamentos', s.livre, muted)),
              Expanded(child: _mini(context, 'Podes gastar hoje', d.restante, muted)),
            ],
          ),
          const SizedBox(height: 14),
          BarraProgresso(
            d.fracao,
            d.fracao > 1 ? Cores.vermelho : Cores.roxo,
            altura: 6,
            fundo: Colors.white.withValues(alpha: escuro ? 0.1 : 0.7),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'Hoje: ${mt(d.gastoHoje)} de ${mt(d.limite)}',
                style: TextStyle(color: muted, fontSize: 12.5),
              ),
              const Spacer(),
              Icon(PhosphorIconsRegular.calendarBlank, size: 15, color: muted),
              const SizedBox(width: 4),
              Text(
                dias <= 0 ? 'Salário hoje' : 'Salário ${dias == 1 ? 'amanhã' : 'em $dias dias'}',
                style: TextStyle(color: muted, fontSize: 12.5),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mini(BuildContext c, String r, int v, Color muted) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(r, style: TextStyle(color: muted, fontSize: 12.5)),
      const SizedBox(height: 3),
      NumeroAnimado(v, estilo: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
    ],
  );
}

// ───────────────────────── Próximos pagamentos ─────────────────────────

class _ProximosPagamentos extends StatelessWidget {
  const _ProximosPagamentos();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final lista = s.pagamentosPendentes.take(6).toList();
    return SizedBox(
      height: 176,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: lista.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          if (i == lista.length) {
            return _CartaoAdicionar(
              rotulo: lista.isEmpty ? 'Adicionar pagamento previsto' : 'Adicionar',
              onTap: () => abrirPagamento(context),
            );
          }
          return CartaoPagamento(f: lista[i], destaque: lista[i].prioritario && i == 0);
        },
      ),
    );
  }
}

/// Cartão de pagamento (estilo "Upcoming payment"): roxo se for o prioritário principal.
class CartaoPagamento extends StatelessWidget {
  final FixaMes f;
  final bool destaque;
  final double largura;
  const CartaoPagamento({super.key, required this.f, this.destaque = false, this.largura = 164});

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final cs = Theme.of(context).colorScheme;
    final dias = s.dataPagamento(f).difference(s.hoje).inDays;
    final semData = !f.recorrente && f.dataPrevista == null;
    final quando = semData
        ? 'Sem data'
        : dias < 0
        ? 'Atrasado ${plural(-dias, 'dia', 'dias')}'
        : dias == 0
        ? 'Hoje'
        : dias == 1
        ? 'Amanhã'
        : 'Em $dias dias';
    final txt = destaque ? Colors.white : cs.onSurface;
    final sub = destaque ? Colors.white.withValues(alpha: 0.8) : cs.onSurfaceVariant;
    return SizedBox(
      width: largura,
      child: Cartao(
        cor: destaque ? Cores.roxo : null,
        raio: 24,
        padding: const EdgeInsets.fromLTRB(16, 16, 10, 16),
        onTap: () => _opcoes(context, f),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CirculoIcone(
                  icone(s.catPorId[f.categoriaId]?.icone),
                  tamanho: 44,
                  fundo: destaque ? Colors.white : null,
                  cor: destaque ? Cores.roxo : null,
                ),
                const Spacer(),
                Icon(PhosphorIconsRegular.dotsThreeVertical, color: txt, size: 22),
              ],
            ),
            const Spacer(),
            Text(
              f.nome,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: txt, fontWeight: FontWeight.w600, fontSize: 15.5),
            ),
            const SizedBox(height: 4),
            Text(
              mt(f.valor),
              style: TextStyle(color: txt, fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Flexible(
                  child: Text(
                    quando,
                    maxLines: 1,
                    style: TextStyle(
                      color: dias < 0 && !destaque ? Cores.vermelho : sub,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                if (!f.prioritario) ...[
                  Text(' · ', style: TextStyle(color: sub, fontSize: 12.5)),
                  Flexible(
                    child: Text(
                      'pode esperar',
                      maxLines: 1,
                      style: TextStyle(color: sub, fontSize: 12.5),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _opcoes(BuildContext context, FixaMes f) async {
    final r = await showModalBottomSheet<int>(
      context: context,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(f.nome, style: Theme.of(c).textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                '${mt(f.valor, forcar: true)} · ${f.prioritario ? 'Prioritário' : 'Pode esperar'}',
                style: TextStyle(color: Theme.of(c).colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              OpcaoFolha(
                icon: PhosphorIconsRegular.check,
                titulo: 'Marcar como pago',
                subtitulo: 'Sai do teu saldo agora',
                onTap: () => Navigator.pop(c, 0),
              ),
              OpcaoFolha(
                icon: PhosphorIconsRegular.pencilSimple,
                titulo: 'Editar',
                subtitulo: 'Valor, data e prioridade',
                onTap: () => Navigator.pop(c, 1),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted) return;
    if (r == 0) {
      await pagar(context, f);
    } else if (r == 1) {
      await abrirPagamento(context, f);
    }
  }
}

class _CartaoAdicionar extends StatelessWidget {
  final String rotulo;
  final VoidCallback onTap;
  const _CartaoAdicionar({required this.rotulo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: 140,
      child: Cartao(
        raio: 24,
        contorno: true,
        cor: cs.surface,
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CirculoIcone(PhosphorIconsRegular.plus, tamanho: 44, fundo: corCinza(context)),
            const Spacer(),
            Text(
              rotulo,
              style: TextStyle(
                color: cs.onSurfaceVariant,
                fontWeight: FontWeight.w500,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── Registo rápido ─────────────────────────

class _RegistoRapido extends StatelessWidget {
  const _RegistoRapido();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    if (s.botoes.isEmpty) {
      return const EstadoVazio(
        PhosphorIconsRegular.handTap,
        'Ainda não tens botões rápidos. Toca em "Editar" para criar.',
      );
    }
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: s.botoes.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, i) {
          final b = s.botoes[i];
          final nome = b.rotulo.replaceAll(RegExp(r'\s*\d+$'), '');
          return Pressionavel(
            escala: 0.92,
            onTap: () async {
              final ok = await registarRapido(context, b);
              if (ok && context.mounted) {
                avisoComDesfazer(
                  context,
                  s,
                  '${nome.isEmpty ? b.rotulo : nome} · ${mt(b.valor, forcar: true)}',
                );
              }
            },
            onLongPress: () => registarRapidoComValor(context, b),
            child: SizedBox(
              width: 70,
              child: Column(
                children: [
                  CirculoIcone(
                    icone(s.catPorId[b.categoriaId]?.icone),
                    tamanho: 58,
                    fundo: corCinza(context),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    nome.isEmpty ? b.rotulo : nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
                  ),
                  Text(
                    mt(b.valor, forcar: true),
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ───────────────────────── Hoje: internet e pontos ─────────────────────────

class _ResumoHoje extends StatelessWidget {
  const _ResumoHoje();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final limPac = s.config.internetDiaPacotes;
    final nivel = nivelSemana(s.pontosSemana);
    Widget bloco(
      IconData i,
      String titulo,
      String valor,
      String sub,
      VoidCallback onTap, {
      Color? corSub,
    }) => Expanded(
      child: Cartao(
        padding: const EdgeInsets.all(16),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CirculoIcone(i, tamanho: 38),
                const Spacer(),
                Icon(PhosphorIconsRegular.arrowUpRight, size: 18, color: cs.onSurfaceVariant),
              ],
            ),
            const SizedBox(height: 14),
            Text(titulo, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5)),
            const SizedBox(height: 2),
            Text(valor, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
            const SizedBox(height: 2),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: corSub ?? cs.onSurfaceVariant, fontSize: 12),
            ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        bloco(
          PhosphorIconsRegular.wifiHigh,
          'Internet hoje',
          '${s.netHojePacotes}/$limPac ${limPac == 1 ? 'pacote' : 'pacotes'}',
          s.netHojePacotes > limPac ? 'Acima do limite' : 'Mês: ${mt(s.netMesValor)}',
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InternetScreen())),
          corSub: s.netHojePacotes > limPac ? Cores.vermelho : null,
        ),
        const SizedBox(width: 12),
        bloco(
          PhosphorIconsRegular.trophy,
          'Pontos da semana',
          '${s.pontosSemana}/70',
          nivel.nome,
          () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ConquistasScreen())),
        ),
      ],
    );
  }
}

// ───────────────────────── Transações recentes ─────────────────────────

class _Transacoes extends StatelessWidget {
  const _Transacoes();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final itens = <(DateTime, Widget)>[
      for (final g in s.gastosMes.take(8))
        (
          g.dataHora,
          LinhaMovimento.gasto(
            g,
            s.catPorId[g.categoriaId],
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => GastoFormScreen(gasto: g)),
            ),
          ),
        ),
      for (final e in s.entradasMes.where((e) => e.tipo != TipoEntrada.reservaRetirada).take(8))
        (
          e.data,
          LinhaMovimento(
            icon: e.tipo == TipoEntrada.ajuste
                ? PhosphorIconsRegular.wallet
                : PhosphorIconsRegular.arrowDownLeft,
            titulo: e.descricao.isEmpty ? 'Entrada' : e.descricao,
            subtitulo: '${dataCurta(e.data)}, ${hora(e.data)}',
            valor: e.valor.abs(),
            entrada: e.valor >= 0,
            onTap: () => editarEntrada(context, s, e),
          ),
        ),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    if (itens.isEmpty) {
      return const Cartao(
        child: EstadoVazio(
          PhosphorIconsRegular.receipt,
          'Ainda não há transações este mês. Toca no + para registar.',
        ),
      );
    }
    return Column(children: [for (final i in itens.take(6)) i.$2]);
  }
}
