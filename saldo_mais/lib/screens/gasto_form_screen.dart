// Gasto manual (4.3): criar ou editar um gasto.
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../services/notificacoes.dart';
import '../utils/formato.dart';
import '../widgets/comuns.dart';
import 'pausa_screen.dart';

class GastoFormScreen extends StatefulWidget {
  final Gasto? gasto;
  final int? categoriaInicial;
  const GastoFormScreen({super.key, this.gasto, this.categoriaInicial});

  @override
  State<GastoFormScreen> createState() => _GastoFormScreenState();
}

class _GastoFormScreenState extends State<GastoFormScreen> {
  final valorCtl = TextEditingController();
  final descCtl = TextEditingController();
  final mbCtl = TextEditingController();
  int? categoriaId;
  late DateTime dataHora;
  String? motivo;
  bool repetirAmanha = false;

  bool get editar => widget.gasto != null;

  @override
  void initState() {
    super.initState();
    final g = widget.gasto;
    final s = context.read<AppState>();
    dataHora = g?.dataHora ?? s.agora;
    if (g != null) {
      valorCtl.text = '${g.valor}';
      descCtl.text = g.descricao;
      categoriaId = g.categoriaId;
      motivo = g.motivo;
      if (g.mb != null) mbCtl.text = '${g.mb}';
    } else {
      categoriaId = widget.categoriaInicial;
    }
  }

  @override
  void dispose() {
    valorCtl.dispose();
    descCtl.dispose();
    mbCtl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final s = context.read<AppState>();
    final valor = lerValor(valorCtl.text);
    if (valor == null || valor <= 0) {
      snack(context, 'Indica um valor maior que 0.');
      return;
    }
    if (categoriaId == null) {
      snack(context, 'Escolhe uma categoria.');
      return;
    }
    final cat = s.catPorId[categoriaId];
    final eNet = cat?.isInternet ?? false;

    // Internet nova com limite diário atingido → Modo Pausa.
    if (!editar && eNet && s.pausaAplica()) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(fullscreenDialog: true, builder: (_) => PausaScreen(valor: valor)),
      );
      return;
    }
    if (eNet && motivo == null) {
      snack(context, 'Escolhe o motivo: Trabalho ou Lazer.');
      return;
    }

    if (!editar) {
      final avisos = s.avisosAntes(categoriaId!, valor);
      if (avisos.isNotEmpty) {
        final ok = await confirmar(
          context,
          titulo: 'Atenção',
          texto: '${avisos.join('\n\n')}\n\nQueres registar mesmo assim?',
          sim: 'Registar',
        );
        if (!ok) return;
      }
    }

    final mb = eNet ? lerValor(mbCtl.text) : null;
    if (editar) {
      await s.atualizarGasto(
        widget.gasto!.copyWith(
          categoriaId: categoriaId,
          valor: valor,
          descricao: descCtl.text.trim(),
          dataHora: dataHora,
          motivo: eNet ? motivo : null,
          mb: mb,
        ),
      );
    } else {
      await s.registarGasto(
        categoriaId: categoriaId!,
        valor: valor,
        descricao: descCtl.text.trim(),
        dataHora: dataHora,
        motivo: eNet ? motivo : null,
        mb: mb,
      );
      if (repetirAmanha) {
        await Notificacoes.lembrarAmanha(
          descCtl.text.trim().isEmpty ? (cat?.nome ?? 'Gasto') : descCtl.text.trim(),
          valor,
        );
      }
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _apagar() async {
    final s = context.read<AppState>();
    final ok = await confirmar(
      context,
      titulo: 'Apagar gasto?',
      texto: 'Esta ação não pode ser desfeita.',
      sim: 'Apagar',
      perigo: true,
    );
    if (!ok) return;
    await s.apagarGasto(widget.gasto!.id!);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _escolherData() async {
    final d = await showDatePicker(
      context: context,
      initialDate: dataHora,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (d == null || !mounted) return;
    final h = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(dataHora));
    setState(() {
      dataHora = DateTime(
        d.year,
        d.month,
        d.day,
        h?.hour ?? dataHora.hour,
        h?.minute ?? dataHora.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cats = s.categorias.where((c) => c.ativa || c.id == categoriaId).toList();
    final eNet = s.catPorId[categoriaId]?.isInternet ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(editar ? 'Editar gasto' : 'Novo gasto'),
        actions: [
          if (editar) IconButton(onPressed: _apagar, icon: const Icon(PhosphorIconsRegular.trash)),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            CampoValor(controller: valorCtl, autofocus: !editar, grande: true),
            const SizedBox(height: 22),
            const Text('Categoria', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 10),
            SeletorCategoria(
              categorias: cats,
              selecionada: categoriaId,
              onChanged: (id) => setState(() => categoriaId = id),
            ),
            if (eNet) ...[
              const SizedBox(height: 22),
              const Text(
                'Motivo (obrigatório)',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 10),
              PilulaSegmentos<String?>(
                opcoes: const [('trabalho', 'Trabalho'), ('lazer', 'Lazer')],
                selecionado: motivo,
                onChanged: (v) => setState(() => motivo = v),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: mbCtl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'MB do pacote (opcional)',
                  suffixText: 'MB',
                ),
              ),
            ],
            const SizedBox(height: 22),
            TextField(
              controller: descCtl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Descrição (opcional)'),
            ),
            const SizedBox(height: 14),
            Cartao(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              onTap: _escolherData,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(PhosphorIconsRegular.calendarBlank),
                title: const Text('Data e hora'),
                subtitle: Text('${dataNumerica(dataHora)} às ${hora(dataHora)}'),
                trailing: const Icon(PhosphorIconsRegular.pencilSimple, size: 20),
              ),
            ),
            if (!editar) ...[
              const SizedBox(height: 8),
              SwitchListTile(
                value: repetirAmanha,
                onChanged: (v) => setState(() => repetirAmanha = v),
                title: const Text('Repetir este gasto amanhã'),
                subtitle: const Text('Recebes um lembrete amanhã de manhã'),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              onPressed: _guardar,
              child: Text(editar ? 'Guardar alterações' : 'Registar gasto'),
            ),
          ],
        ),
      ),
    );
  }
}
