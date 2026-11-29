// Separador "Mais": atalhos para todos os ecrãs secundários.
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import 'package:provider/provider.dart';

import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';
import 'botoes_screen.dart';
import 'conquistas_screen.dart';
import 'dados_screen.dart';
import 'definicoes_screen.dart';
import 'entradas_screen.dart';
import 'fechar_mes_screen.dart';
import 'fixas_screen.dart';
import 'historico_screen.dart';
import 'internet_screen.dart';

class MaisScreen extends StatelessWidget {
  /// Abre o separador Orçamento numa vista (1 = metas, 2 = reserva).
  final ValueChanged<int> abrirOrcamento;
  const MaisScreen({super.key, required this.abrirOrcamento});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    void ir(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

    final atalhos = [
      ('🕘', 'Histórico', () => ir(const HistoricoScreen())),
      ('📶', 'Internet', () => ir(const InternetScreen())),
      ('🏆', 'Conquistas', () => ir(const ConquistasScreen())),
      ('🎯', 'Metas', () => abrirOrcamento(1)),
      ('🐷', 'Reserva', () => abrirOrcamento(2)),
      ('🧾', 'Fixas', () => ir(const FixasScreen())),
      ('💵', 'Entradas', () => ir(const EntradasMesScreen())),
      ('👆', 'Botões', () => ir(const BotoesScreen())),
      ('🛡️', 'Dados', () => ir(const DadosScreen())),
      ('⚙️', 'Definições', () => ir(const DefinicoesScreen())),
    ];

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 120),
        children: [
          Cartao(
            gradiente: const LinearGradient(
              colors: [Cores.lilas, Cores.lilasMedio],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [Cores.roxo, Cores.roxoEscuro]),
                  ),
                  child: Text(
                    s.nome.isNotEmpty ? s.nome.characters.first.toUpperCase() : 'S',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.nome,
                        style: const TextStyle(
                          color: Cores.roxoProfundo,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Salário ${mt(s.config.salario)} · dia ${s.config.diaSalario}',
                        style: const TextStyle(color: Cores.roxoEscuro),
                      ),
                    ],
                  ),
                ),
                IconButton.filled(
                  onPressed: () => ir(const DefinicoesScreen()),
                  icon: const Icon(PhosphorIconsBold.gearSix),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          GridView.count(
            padding: EdgeInsets.zero,
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 14,
            childAspectRatio: 0.8,
            children: [
              for (var i = 0; i < atalhos.length; i++)
                Surgir(
                  indice: i,
                  child: Column(
                    children: [
                      Pressionavel(
                        onTap: atalhos[i].$3,
                        child: Container(
                          width: 64,
                          height: 64,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: cs.surface,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: eEscuro(context)
                                ? null
                                : [
                                    BoxShadow(
                                      color: Cores.roxo.withValues(alpha: 0.08),
                                      blurRadius: 12,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                          ),
                          child: Text(atalhos[i].$1, style: const TextStyle(fontSize: 28)),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        atalhos[i].$2,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Cartao(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(PhosphorIconsBold.gearSix, color: cs.primary),
                  title: const Text('Definições'),
                  subtitle: const Text('Perfil, limites, notificações, PIN, backup'),
                  trailing: const Icon(PhosphorIconsBold.caretRight),
                  onTap: () => ir(const DefinicoesScreen()),
                ),
                ListTile(
                  leading: Icon(PhosphorIconsBold.calendarCheck, color: cs.primary),
                  title: const Text('Fechar mês'),
                  subtitle: Text('Mês desde ${dataCurta(s.mes.inicio)}'),
                  trailing: const Icon(PhosphorIconsBold.caretRight),
                  onTap: () => ir(const FecharMesScreen()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
