// Gestão dos botões de registo rápido (4.2): criar, editar, apagar, reordenar.
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../utils/formato.dart';
import '../widgets/comuns.dart';

const maxBotoes = 12;

class BotoesScreen extends StatelessWidget {
  const BotoesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Botões rápidos')),
      floatingActionButton: s.botoes.length < maxBotoes
          ? FloatingActionButton.extended(
              onPressed: () => editarBotao(context, s, null),
              icon: const Icon(PhosphorIconsBold.plus),
              label: const Text('Novo botão'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              'Toca para editar, arrasta para reordenar. Máximo $maxBotoes botões (${s.botoes.length}/$maxBotoes).',
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
              itemCount: s.botoes.length,
              onReorderItem: (a, b) {
                final ids = s.botoes.map((e) => e.id!).toList();
                final x = ids.removeAt(a);
                ids.insert(b, x);
                s.reordenarBotoes(ids);
              },
              itemBuilder: (context, i) {
                final b = s.botoes[i];
                final c = s.catPorId[b.categoriaId];
                return Padding(
                  key: ValueKey(b.id),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Cartao(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    onTap: () => editarBotao(context, s, b),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: EmojiAvatar(b.emoji, Color(b.cor), tamanho: 44),
                      title: Text(b.rotulo, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${mt(b.valor, forcar: true)} · ${c?.nome ?? ''}'),
                      trailing: ReorderableDragStartListener(
                        index: i,
                        child: const Icon(PhosphorIconsBold.dotsSixVertical),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> editarBotao(BuildContext context, AppState s, BotaoRapido? b) async {
  final rotuloCtl = TextEditingController(text: b?.rotulo ?? '');
  final valorCtl = TextEditingController(text: b == null ? '' : '${b.valor}');
  var cat = b?.categoriaId ?? s.categorias.firstWhere((c) => c.ativa).id!;
  var cor = b?.cor ?? 0xFF6C3DF4;
  var emoji = b?.emoji ?? '📌';
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(c).viewInsets.bottom + 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                b == null ? 'Novo botão' : 'Editar botão',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: rotuloCtl,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Rótulo (ex.: Pão 26)'),
              ),
              const SizedBox(height: 10),
              CampoValor(controller: valorCtl),
              const SizedBox(height: 14),
              const Text('Categoria', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SeletorCategoria(
                categorias: s.categorias.where((c) => c.ativa).toList(),
                selecionada: cat,
                onChanged: (v) => set(() => cat = v),
              ),
              const SizedBox(height: 14),
              const Text('Emoji', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SeletorEmoji(emoji: emoji, cor: cor, onChanged: (v) => set(() => emoji = v)),
              const SizedBox(height: 14),
              const Text('Cor', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SeletorCor(cor: cor, onChanged: (v) => set(() => cor = v)),
              const SizedBox(height: 20),
              Row(
                children: [
                  if (b != null)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          await s.apagarBotao(b.id!);
                          if (c.mounted) Navigator.pop(c);
                        },
                        child: const Text('Apagar'),
                      ),
                    ),
                  if (b != null) const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        final v = lerValor(valorCtl.text);
                        if (rotuloCtl.text.trim().isEmpty || v == null || v <= 0) return;
                        await s.guardarBotao(
                          BotaoRapido(
                            id: b?.id,
                            rotulo: rotuloCtl.text.trim(),
                            valor: v,
                            categoriaId: cat,
                            ordem: b?.ordem ?? s.botoes.length,
                            cor: cor,
                            emoji: emoji,
                          ),
                        );
                        if (c.mounted) Navigator.pop(c);
                      },
                      child: const Text('Guardar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
