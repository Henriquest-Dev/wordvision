// Separador "Perfil": dados do utilizador e acesso a tudo o resto, em listas.
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/phosphor.dart';
import '../utils/formato.dart';
import '../widgets/acoes_rapidas.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';
import 'acoes_screen.dart';
import 'botoes_screen.dart';
import 'conquistas_screen.dart';
import 'dados_screen.dart';
import 'definicoes_screen.dart';
import 'entradas_screen.dart';
import 'fechar_mes_screen.dart';
import 'historico_screen.dart';
import 'internet_screen.dart';
import 'metas_screen.dart';
import 'pagamentos_screen.dart';
import 'questionario_screen.dart';
import 'reserva_screen.dart';

class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    void ir(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    var i = 0;

    Widget grupo(String titulo, List<(IconData, String, String, VoidCallback)> itens) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SecaoTitulo(titulo),
        for (final x in itens) OpcaoFolha(icon: x.$1, titulo: x.$2, subtitulo: x.$3, onTap: x.$4),
      ],
    );

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(kGutter, 14, kGutter, 130),
        children: [
          Surgir(
            indice: i++,
            child: Text('Perfil', style: t.headlineMedium),
          ),
          const SizedBox(height: 18),
          Surgir(
            indice: i++,
            child: Cartao(
              gradiente: eEscuro(context) ? null : Cores.gradienteSaldo,
              raio: 26,
              padding: const EdgeInsets.all(18),
              onTap: () => ir(const DefinicoesScreen()),
              child: Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: Cores.roxo, shape: BoxShape.circle),
                    child: Text(
                      s.nome.isNotEmpty ? s.nome.characters.first.toUpperCase() : 'S',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.nome, style: t.titleLarge),
                        const SizedBox(height: 2),
                        Text(
                          'Salário ${mt(s.config.salario)} · dia ${s.config.diaSalario}',
                          style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  CirculoIcone(PhosphorIconsRegular.gearSix, tamanho: 42),
                ],
              ),
            ),
          ),
          Surgir(
            indice: i++,
            child: grupo('Dinheiro', [
              (
                PhosphorIconsRegular.flag,
                'Metas',
                'Quanto guardar e quando',
                () => ir(const MetasScreen()),
              ),
              (
                PhosphorIconsRegular.piggyBank,
                'Reserva de emergência',
                'Saldo, emergências e movimentos',
                () => ir(const ReservaScreen()),
              ),
              (
                PhosphorIconsRegular.calendarCheck,
                'Pagamentos',
                'Prioritários e os que podem esperar',
                () => ir(const PagamentosScreen()),
              ),
              (
                PhosphorIconsRegular.arrowDownLeft,
                'Entradas do mês',
                'Salário, extras e ajustes',
                () => ir(const EntradasMesScreen()),
              ),
              (
                PhosphorIconsRegular.clockCounterClockwise,
                'Histórico',
                'Todos os gastos e entradas, com filtros',
                () => ir(const HistoricoScreen()),
              ),
            ]),
          ),
          Surgir(
            indice: i++,
            child: grupo('Controlo', [
              (
                PhosphorIconsRegular.wifiHigh,
                'Internet',
                'Pacotes, limites e Modo Pausa',
                () => ir(const InternetScreen()),
              ),
              (
                PhosphorIconsRegular.handTap,
                'Botões rápidos',
                'Gastos frequentes com 1 toque',
                () => ir(const BotoesScreen()),
              ),
              (
                PhosphorIconsRegular.trophy,
                'Pontuação e conquistas',
                'Como correu a tua semana',
                () => ir(const ConquistasScreen()),
              ),
              (
                PhosphorIconsRegular.checkCircle,
                'Confirmar o dia',
                s.hojeConfirmado ? 'Hoje já está confirmado' : 'Revê os gastos de hoje',
                () => abrirConfirmarDia(context),
              ),
            ]),
          ),
          Surgir(
            indice: i++,
            child: grupo('Segurança e dados', [
              (
                PhosphorIconsRegular.arrowCounterClockwise,
                'Últimas ações',
                'Desfaz qualquer coisa que registaste',
                () => ir(const AcoesScreen()),
              ),
              (
                PhosphorIconsRegular.shieldCheck,
                'Os teus dados',
                'Verificação, cópias e backup (só no telemóvel)',
                () => ir(const DadosScreen()),
              ),
              (
                PhosphorIconsRegular.gearSix,
                'Definições',
                'Lembretes, limites, PIN e aparência',
                () => ir(const DefinicoesScreen()),
              ),
            ]),
          ),
          Surgir(
            indice: i++,
            child: grupo('Mês', [
              (
                PhosphorIconsRegular.listChecks,
                'Refazer o questionário',
                'Atualiza os teus gastos e o teu plano',
                () => ir(
                  QuestionarioScreen(doPerfil: true, aoTerminar: () => Navigator.pop(context)),
                ),
              ),
              (
                PhosphorIconsRegular.calendarCheck,
                'Fechar mês',
                'Mês desde ${dataCurta(s.mes.inicio)}',
                () => ir(const FecharMesScreen()),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}
