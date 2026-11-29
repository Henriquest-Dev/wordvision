// "Os teus dados": estado da base de dados, verificação/reparação,
// contagem por tabela e cópias automáticas guardadas no telemóvel.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../theme/phosphor.dart';

import 'package:provider/provider.dart';

import '../services/app_state.dart';
import '../services/integridade.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../widgets/animacoes.dart';
import '../widgets/comuns.dart';

/// Nomes legíveis das tabelas.
const _nomesTabelas = {
  'config': 'Definições',
  'mes': 'Meses',
  'entrada': 'Entradas',
  'categoria': 'Categorias',
  'gasto': 'Gastos',
  'botao_rapido': 'Botões rápidos',
  'meta': 'Metas',
  'movimento_meta': 'Movimentos de metas',
  'movimento_reserva': 'Movimentos da reserva',
  'despesa_fixa': 'Despesas fixas',
  'fixa_mes': 'Fixas por mês',
  'dia_marcado': 'Dias marcados',
  'pausa_internet': 'Modo Pausa',
  'pontuacao_dia': 'Pontuações',
  'conquista': 'Conquistas',
  'separacao_salario': '"Separar para mim"',
};

class DadosScreen extends StatefulWidget {
  const DadosScreen({super.key});

  @override
  State<DadosScreen> createState() => _DadosScreenState();
}

class _DadosScreenState extends State<DadosScreen> {
  RelatorioIntegridade? relatorio;
  List<File> copias = [];
  bool aVerificar = false;

  @override
  void initState() {
    super.initState();
    _verificar();
  }

  Future<void> _verificar() async {
    setState(() => aVerificar = true);
    final s = context.read<AppState>();
    final r = await verificarEReparar(s.repo.db);
    final c = await CopiasLocais.listar();
    if (!r.tudoOk) await s.carregar();
    if (!mounted) return;
    setState(() {
      relatorio = r;
      copias = c;
      aVerificar = false;
    });
  }

  Future<void> _copiaAgora() async {
    final s = context.read<AppState>();
    await CopiasLocais.guardar(s.repo, forcar: true);
    final c = await CopiasLocais.listar();
    if (!mounted) return;
    setState(() => copias = c);
    snack(context, 'Cópia guardada no telemóvel');
  }

  Future<void> _restaurar(File f) async {
    final s = context.read<AppState>();
    final ok = await confirmar(
      context,
      titulo: 'Restaurar esta cópia?',
      texto:
          'Os dados atuais serão substituídos pelos de ${_dataCopia(f)}. '
          'Antes disso guardamos uma cópia do estado atual.',
      sim: 'Restaurar',
      perigo: true,
    );
    if (!ok) return;
    await CopiasLocais.guardar(s.repo, forcar: true);
    await s.repo.importarTudo(await CopiasLocais.ler(f));
    await s.carregar();
    await _verificar();
    if (mounted) snack(context, 'Cópia restaurada.');
  }

  String _dataCopia(File f) {
    final n = p.basenameWithoutExtension(f.path).replaceFirst('saldo_auto_', '');
    final d = DateTime.tryParse(n);
    return d == null ? n : dataNumerica(d);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final r = relatorio;
    final total = r?.contagens.values.fold(0, (a, b) => a + b) ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Os teus dados')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
        children: [
          Surgir(
            child: Cartao(
              gradiente: LinearGradient(
                colors: r == null || r.tudoOk
                    ? const [Color(0xFFFFF6F1), Color(0xFFDCD1FF)]
                    : const [Color(0xFFFFF6E5), Color(0xFFFFE2A8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              child: Row(
                children: [
                  Pulsar(
                    ativo: aVerificar,
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: Icon(
                        aVerificar
                            ? PhosphorIconsRegular.magnifyingGlass
                            : (r?.tudoOk ?? true)
                            ? PhosphorIconsFill.shieldCheck
                            : PhosphorIconsFill.wrench,
                        color: Cores.tinta,
                        size: 30,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          aVerificar
                              ? 'A verificar…'
                              : r!.tudoOk
                              ? 'Tudo protegido'
                              : '${r.reparacoes} problema(s) reparado(s)',
                          style: const TextStyle(
                            color: Cores.tinta,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$total registos · guardados só neste telemóvel',
                          style: const TextStyle(color: Cores.muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Surgir(
            indice: 1,
            child: Cartao(
              cor: Cores.lilas,
              child: const Text(
                'Os teus dados nunca saem do telemóvel. Cada gravação é feita numa transação '
                'segura, as tabelas são verificadas sempre que abres o app e é guardada uma cópia '
                'automática por dia (as últimas 7).',
                style: TextStyle(color: Cores.roxoProfundo, height: 1.4),
              ),
            ),
          ),
          SecaoTitulo('Verificações', acao: 'Verificar', onAcao: aVerificar ? null : _verificar),
          Cartao(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: r == null
                ? const Padding(padding: EdgeInsets.all(20), child: Esqueleto(linhas: 5))
                : Column(
                    children: [
                      for (var i = 0; i < r.verificacoes.length; i++)
                        Surgir(
                          indice: i,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  r.verificacoes[i].ok
                                      ? PhosphorIconsFill.checkCircle
                                      : PhosphorIconsFill.wrench,
                                  color: r.verificacoes[i].ok ? Cores.verde : Cores.amarelo,
                                  size: 22,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        r.verificacoes[i].nome,
                                        style: const TextStyle(fontWeight: FontWeight.w700),
                                      ),
                                      if (r.verificacoes[i].detalhe.isNotEmpty)
                                        Text(
                                          r.verificacoes[i].detalhe,
                                          style: TextStyle(
                                            color: cs.onSurfaceVariant,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
          const SecaoTitulo('Tabelas'),
          Cartao(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: r == null
                ? const Padding(padding: EdgeInsets.all(20), child: Esqueleto(linhas: 6))
                : Column(
                    children: [
                      for (final e in r.contagens.entries)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            children: [
                              Expanded(child: Text(_nomesTabelas[e.key] ?? e.key)),
                              NumeroAnimado(
                                e.value,
                                formato: milhares,
                                estilo: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          SecaoTitulo('Cópias automáticas', acao: 'Copiar agora', onAcao: _copiaAgora),
          Cartao(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: copias.isEmpty
                ? const EstadoVazio(
                    PhosphorIconsRegular.folderOpen,
                    'Ainda não há cópias. A primeira é feita hoje.',
                  )
                : Column(
                    children: [
                      for (final f in copias)
                        ListTile(
                          leading: const CirculoIcone(PhosphorIconsRegular.folderOpen, tamanho: 40),
                          title: Text('Cópia de ${_dataCopia(f)}'),
                          subtitle: Text('${(f.lengthSync() / 1024).toStringAsFixed(0)} KB'),
                          trailing: TextButton(
                            onPressed: () => _restaurar(f),
                            child: const Text('Restaurar'),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
