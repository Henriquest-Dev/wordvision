// Segurança (4.14): bloqueio com PIN de 4 dígitos e/ou impressão digital.
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

import '../theme/app_theme.dart';

/// O PIN nunca é guardado em texto: guarda-se apenas o hash.
String hashPin(String pin) => sha256.convert(utf8.encode('saldo+$pin')).toString();

Future<bool> autenticarBiometria() async {
  try {
    final auth = LocalAuthentication();
    if (!await auth.isDeviceSupported()) return false;
    return await auth.authenticate(localizedReason: 'Desbloqueia o Saldo+', biometricOnly: true);
  } catch (_) {
    return false;
  }
}

class BloqueioScreen extends StatefulWidget {
  final String pinHash;
  final bool biometria;
  final VoidCallback aoDesbloquear;
  const BloqueioScreen({
    super.key,
    required this.pinHash,
    required this.biometria,
    required this.aoDesbloquear,
  });

  @override
  State<BloqueioScreen> createState() => _BloqueioScreenState();
}

class _BloqueioScreenState extends State<BloqueioScreen> {
  String pin = '';
  bool erro = false;

  @override
  void initState() {
    super.initState();
    if (widget.biometria) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _bio());
    }
  }

  Future<void> _bio() async {
    if (await autenticarBiometria()) widget.aoDesbloquear();
  }

  void _tecla(String d) {
    if (pin.length >= 4) return;
    setState(() {
      erro = false;
      pin += d;
    });
    if (pin.length == 4) {
      if (widget.pinHash.isEmpty || hashPin(pin) == widget.pinHash) {
        widget.aoDesbloquear();
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          erro = true;
          pin = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Cores.roxoProfundo,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            const _Logo(),
            const SizedBox(height: 16),
            Text(
              erro ? 'PIN errado, tenta outra vez' : 'Introduz o teu PIN',
              style: TextStyle(
                color: erro ? const Color(0xFFFF8A80) : Colors.white70,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 4; i++)
                  Container(
                    width: 16,
                    height: 16,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < pin.length ? Colors.white : Colors.white24,
                    ),
                  ),
              ],
            ),
            const Spacer(),
            for (final linha in const [
              ['1', '2', '3'],
              ['4', '5', '6'],
              ['7', '8', '9'],
              ['bio', '0', '<'],
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [for (final t in linha) _botao(t)],
                ),
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _botao(String t) {
    Widget? filho;
    VoidCallback? acao;
    if (t == 'bio') {
      if (widget.biometria) {
        filho = const Icon(PhosphorIconsBold.fingerprint, color: Colors.white, size: 30);
        acao = _bio;
      }
    } else if (t == '<') {
      filho = const Icon(PhosphorIconsBold.backspace, color: Colors.white);
      acao = () => setState(() => pin = pin.isEmpty ? '' : pin.substring(0, pin.length - 1));
    } else {
      filho = Text(
        t,
        style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w600),
      );
      acao = () => _tecla(t);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Material(
        color: filho == null ? Colors.transparent : Colors.white10,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: acao,
          child: SizedBox(width: 76, height: 76, child: Center(child: filho)),
        ),
      ),
    );
  }
}

/// Logótipo do Saldo+ com o "+" em destaque.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => const LogoSaldo(tamanho: 72);
}

class LogoSaldo extends StatelessWidget {
  final double tamanho;
  const LogoSaldo({super.key, this.tamanho = 72});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: tamanho,
          height: tamanho,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(tamanho * 0.3),
            gradient: const LinearGradient(
              colors: [Cores.roxo, Color(0xFF9B7BFF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          alignment: Alignment.center,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'S',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: tamanho * 0.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                TextSpan(
                  text: '+',
                  style: TextStyle(
                    color: const Color(0xFFFFD54F),
                    fontSize: tamanho * 0.42,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Saldo',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: tamanho * 0.36,
                  fontWeight: FontWeight.w900,
                ),
              ),
              TextSpan(
                text: '+',
                style: TextStyle(
                  color: const Color(0xFFFFD54F),
                  fontSize: tamanho * 0.36,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Diálogo para definir um novo PIN (pede duas vezes).
Future<String?> definirPin(BuildContext context) async {
  String? primeiro;
  String? resultado;
  await Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => _DefinirPin(
          titulo: primeiro == null ? 'Escolhe um PIN de 4 dígitos' : 'Repete o PIN',
          aoCompletar: (p) {
            if (primeiro == null) {
              set(() => primeiro = p);
            } else if (p == primeiro) {
              resultado = hashPin(p);
              Navigator.pop(c);
            } else {
              set(() => primeiro = null);
              ScaffoldMessenger.of(c).showSnackBar(
                const SnackBar(content: Text('Os PINs não coincidem. Tenta de novo.')),
              );
            }
          },
        ),
      ),
    ),
  );
  return resultado;
}

class _DefinirPin extends StatefulWidget {
  final String titulo;
  final ValueChanged<String> aoCompletar;
  const _DefinirPin({required this.titulo, required this.aoCompletar});

  @override
  State<_DefinirPin> createState() => _DefinirPinState();
}

class _DefinirPinState extends State<_DefinirPin> {
  final ctl = TextEditingController();

  @override
  void didUpdateWidget(covariant _DefinirPin old) {
    super.didUpdateWidget(old);
    if (old.titulo != widget.titulo) ctl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PIN')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(widget.titulo, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 20),
            TextField(
              controller: ctl,
              autofocus: true,
              obscureText: true,
              maxLength: 4,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(fontSize: 32, letterSpacing: 24),
              onChanged: (v) {
                if (v.length == 4) widget.aoCompletar(v);
              },
            ),
          ],
        ),
      ),
    );
  }
}
