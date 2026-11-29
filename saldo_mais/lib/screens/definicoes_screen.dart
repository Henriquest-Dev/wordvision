// Definições (4.16).
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../services/backup.dart';
import '../services/dados_teste.dart';
import '../utils/formato.dart';
import '../widgets/comuns.dart';
import '../services/integridade.dart';
import 'bloqueio_screen.dart';
import 'dados_screen.dart';
import 'botoes_screen.dart';
import 'fixas_screen.dart';
import 'internet_screen.dart';

class DefinicoesScreen extends StatelessWidget {
  const DefinicoesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final c = s.config;
    final cs = Theme.of(context).colorScheme;

    Future<void> texto(String chave, String titulo) async {
      final v = await pedirTexto(context, titulo: titulo, rotulo: titulo, inicial: c.texto(chave));
      if (v != null) await s.gravarConfig({chave: v});
    }

    Future<void> valor(String chave, String titulo) async {
      final v = await pedirValor(context, titulo: titulo, inicial: c.inteiro(chave));
      if (v != null) await s.gravarConfig({chave: '$v'});
    }

    Future<void> limiteDiario(Categoria? cat, String chave, String titulo) async {
      final v = await pedirValor(
        context,
        titulo: titulo,
        inicial: cat?.limiteDiario ?? c.inteiro(chave),
      );
      if (v == null) return;
      if (cat != null) {
        await s.guardarCategoria(cat.copyWith(limiteDiario: v));
      } else {
        await s.gravarConfig({chave: '$v'});
      }
    }

    Future<void> horaCfg(String chave) async {
      final (h, m) = c.horaDe(chave);
      final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: h, minute: m),
      );
      if (t != null) {
        await s.gravarConfig({
          chave: '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
        });
      }
    }

    Widget sw(String chave, String titulo, {String? sub}) => SwitchListTile(
      value: c.bool_(chave),
      onChanged: (v) => s.gravarConfig({chave: v ? '1' : '0'}),
      title: Text(titulo),
      subtitle: sub == null ? null : Text(sub),
    );

    Widget tile(IconData i, String t, String? sub, VoidCallback onTap) => ListTile(
      leading: Icon(i, color: cs.primary),
      title: Text(t),
      subtitle: sub == null ? null : Text(sub),
      trailing: const Icon(PhosphorIconsRegular.caretRight),
      onTap: onTap,
    );

    Widget grupo(String titulo, List<Widget> filhos) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SecaoTitulo(titulo),
        Cartao(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: filhos),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Definições')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 40),
        children: [
          grupo('Perfil e rendimento', [
            tile(
              PhosphorIconsFill.userCircle,
              'Nome',
              c.nome.isEmpty ? '—' : c.nome,
              () => texto('nome', 'Nome'),
            ),
            tile(
              PhosphorIconsRegular.money,
              'Salário',
              mt(c.salario, forcar: true),
              () => valor('salario', 'Salário'),
            ),
            tile(
              PhosphorIconsRegular.calendarBlank,
              'Dia do salário',
              'Dia ${c.diaSalario} de cada mês',
              () async {
                final v = await pedirValor(
                  context,
                  titulo: 'Dia do salário (1–31)',
                  inicial: c.diaSalario,
                );
                if (v != null) await s.gravarConfig({'dia_salario': '${v.clamp(1, 31)}'});
              },
            ),
            tile(
              PhosphorIconsRegular.receipt,
              'Despesas fixas',
              null,
              () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FixasScreen())),
            ),
          ]),
          grupo('Dias de aulas e limites diários', [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var d = 1; d <= 7; d++)
                    FilterChip(
                      selected: c.diasAulas.contains(d),
                      label: Text(diasSemanaCurtos[d - 1]),
                      onSelected: (v) {
                        final set = {...c.diasAulas};
                        v ? set.add(d) : set.remove(d);
                        s.gravarConfig({'dias_aulas': (set.toList()..sort()).join(',')});
                      },
                    ),
                ],
              ),
            ),
            tile(
              PhosphorIconsRegular.bus,
              'Transporte por dia de aulas',
              mt(s.catTransporte?.limiteDiario ?? c.transporteDia, forcar: true),
              () => limiteDiario(s.catTransporte, 'transporte_dia', 'Transporte por dia'),
            ),
            tile(
              PhosphorIconsRegular.forkKnife,
              'Comida fora por dia',
              mt(s.catComida?.limiteDiario ?? c.comidaDia, forcar: true),
              () => limiteDiario(s.catComida, 'comida_dia', 'Comida por dia'),
            ),
            tile(
              PhosphorIconsRegular.wifiHigh,
              'Limites de internet',
              '${plural(c.internetDiaPacotes, 'pacote', 'pacotes')}/dia · ${mt(s.limiteNetMes, forcar: true)}/mês',
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const InternetScreen()),
              ),
            ),
            tile(
              PhosphorIconsRegular.handTap,
              'Botões rápidos',
              '${s.botoes.length} de $maxBotoes',
              () =>
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const BotoesScreen())),
            ),
          ]),
          grupo('Paga-te primeiro', [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: PilulaSegmentos<String>(
                opcoes: const [('pct', 'Percentagem'), ('valor', 'Valor fixo')],
                selecionado: c.texto('reserva_modo'),
                onChanged: (v) => s.gravarConfig({'reserva_modo': v}),
              ),
            ),
            if (c.texto('reserva_modo') == 'pct')
              tile(
                PhosphorIconsRegular.percent,
                'Percentagem do salário',
                '${c.inteiro('reserva_pct')}%',
                () => valor('reserva_pct', 'Percentagem (%)'),
              )
            else
              tile(
                PhosphorIconsRegular.piggyBank,
                'Valor por salário',
                mt(c.inteiro('reserva_valor'), forcar: true),
                () => valor('reserva_valor', 'Valor para a reserva'),
              ),
            tile(
              PhosphorIconsRegular.flag,
              'Meta da reserva',
              mt(c.inteiro('reserva_meta'), forcar: true),
              () => valor('reserva_meta', 'Meta da reserva'),
            ),
          ]),
          grupo('Modo Pausa', [
            sw('pausa_ativa', 'Modo Pausa da internet', sub: 'Pausa antes de comprar mais pacotes'),
            ListTile(
              title: const Text('Ativa a partir do pacote n.º'),
              trailing: DropdownButton<int>(
                value: c.pausaAPartir.clamp(1, 5),
                underline: const SizedBox(),
                items: [
                  for (var i = 1; i <= 5; i++) DropdownMenuItem(value: i, child: Text('$i.º')),
                ],
                onChanged: (v) => s.gravarConfig({'pausa_a_partir': '$v'}),
              ),
            ),
            ListTile(
              title: Text('Contagem: ${c.pausaSegundos} segundos'),
              subtitle: Slider(
                value: c.pausaSegundos.toDouble(),
                min: 0,
                max: 30,
                divisions: 30,
                label: '${c.pausaSegundos}s',
                onChanged: (v) => s.gravarConfig({'pausa_segundos': '${v.round()}'}),
              ),
            ),
          ]),
          grupo('Aparência', [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: PilulaSegmentos<String>(
                opcoes: const [('auto', 'Automático'), ('claro', 'Claro'), ('escuro', 'Escuro')],
                selecionado: c.tema,
                onChanged: (v) => s.gravarConfig({'tema': v}),
              ),
            ),
            sw('decimais', 'Mostrar casas decimais', sub: 'Ex.: 1.250,00 MT em vez de 1.250 MT'),
          ]),
          grupo('Notificações', [
            sw('notif_noite', 'Lembrete à noite', sub: 'Registaste os gastos de hoje?'),
            tile(
              PhosphorIconsRegular.clock,
              'Hora do lembrete da noite',
              c.texto('hora_noite'),
              () => horaCfg('hora_noite'),
            ),
            sw('notif_manha', 'Aviso de manhã (dias de aulas)', sub: 'Hoje podes gastar X MT'),
            tile(
              PhosphorIconsRegular.sun,
              'Hora do aviso da manhã',
              c.texto('hora_manha'),
              () => horaCfg('hora_manha'),
            ),
            sw('notif_limites', 'Alertas de limite'),
            sw('notif_fixas', 'Despesas fixas por pagar'),
            tile(
              PhosphorIconsRegular.bellRinging,
              'Avisar quantos dias antes',
              plural(c.inteiro('fixas_dias_antes'), 'dia', 'dias'),
              () => valor('fixas_dias_antes', 'Dias antes do vencimento'),
            ),
            sw('notif_salario', 'Dia do salário e salário em atraso'),
            sw('notif_semana', 'Pontuação da semana (domingo)'),
            sw('notif_backup', 'Lembrete mensal de backup'),
          ]),
          grupo('Segurança e privacidade', [
            SwitchListTile(
              value: c.temPin,
              title: const Text('Bloquear com PIN'),
              subtitle: const Text('Pede o PIN ao abrir o app'),
              onChanged: (v) async {
                if (v) {
                  final h = await definirPin(context);
                  if (h != null) await s.gravarConfig({'pin': h});
                } else {
                  await s.gravarConfig({'pin': '', 'biometria': '0'});
                }
              },
            ),
            SwitchListTile(
              value: c.biometria,
              title: const Text('Impressão digital'),
              onChanged: !c.temPin
                  ? null
                  : (v) async {
                      if (v && !await autenticarBiometria()) {
                        if (context.mounted) snack(context, 'Impressão digital indisponível.');
                        return;
                      }
                      await s.gravarConfig({'biometria': v ? '1' : '0'});
                    },
            ),
            sw(
              'esconder_ao_abrir',
              'Esconder valores ao abrir',
              sub: 'Mostra •••• até tocares no olho',
            ),
          ]),
          grupo('Backup e dados', [
            tile(
              PhosphorIconsRegular.shieldCheck,
              'Os teus dados',
              'Verificar tabelas, reparar e cópias automáticas',
              () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DadosScreen())),
            ),
            tile(
              PhosphorIconsRegular.uploadSimple,
              'Exportar backup (.json)',
              c.texto('ultimo_backup').isEmpty
                  ? 'Nunca feito'
                  : 'Último: ${dataNumerica(DateTime.parse(c.texto('ultimo_backup')))}',
              () => Backup.exportarJson(context, s),
            ),
            tile(
              PhosphorIconsRegular.downloadSimple,
              'Importar backup',
              'Substitui os dados atuais',
              () => Backup.importarJson(context, s),
            ),
            tile(
              PhosphorIconsRegular.fileCsv,
              'Exportar mês (.csv)',
              'Abre no Excel',
              () => Backup.exportarCsvMes(context, s),
            ),
            ListTile(
              leading: const Icon(PhosphorIconsRegular.trash, color: Colors.red),
              title: const Text('Apagar todos os dados', style: TextStyle(color: Colors.red)),
              onTap: () async {
                final ok1 = await confirmar(
                  context,
                  titulo: 'Apagar tudo?',
                  texto: 'Todos os gastos, metas, reserva e definições serão apagados.',
                  sim: 'Continuar',
                  perigo: true,
                );
                if (!ok1 || !context.mounted) return;
                final ok2 = await confirmar(
                  context,
                  titulo: 'Tens mesmo a certeza?',
                  texto: 'Esta ação NÃO pode ser desfeita. Faz um backup antes.',
                  sim: 'Apagar tudo',
                  perigo: true,
                );
                if (!ok2) return;
                // Rede de segurança: guarda uma cópia antes de apagar.
                await CopiasLocais.guardar(s.repo, forcar: true);
                await s.repo.apagarTudo();
                await s.carregar();
                if (context.mounted) Navigator.popUntil(context, (r) => r.isFirst);
              },
            ),
            if (kDebugMode)
              tile(
                PhosphorIconsRegular.flask,
                'Carregar dados de teste',
                'Só em modo debug',
                () async {
                  await carregarDadosTeste(s);
                  if (context.mounted) snack(context, 'Dados de teste carregados.');
                },
              ),
          ]),
          const SizedBox(height: 20),
          Center(
            child: Text(
              'Saldo+ 1.0 · 100% offline · os dados ficam só neste telemóvel',
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
