import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../store.dart';
import '../utils.dart';
import '../widgets/common.dart';

/// Papan angka PIN 4 digit.
class PinPad extends StatelessWidget {
  final int length;
  final String value;
  final ValueChanged<String> onChanged;
  final bool error;
  const PinPad({super.key, required this.value, required this.onChanged, this.length = 4, this.error = false});

  void _press(String d) {
    if (value.length >= length) return;
    HapticFeedback.selectionClick();
    onChanged(value + d);
  }

  void _back() {
    if (value.isEmpty) return;
    onChanged(value.substring(0, value.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    Widget btn(String label, {VoidCallback? onTap, Widget? child}) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: AspectRatio(
            aspectRatio: 1.5,
            child: Material(
              color: Colors.white.withValues(alpha: child == null && label.isEmpty ? 0.0 : 0.12),
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: onTap,
                child: Center(
                  child: child ??
                      Text(label,
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget row(List<String> ds) => Row(children: [for (final d in ds) btn(d, onTap: () => _press(d))]);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(length, (i) {
            final filled = i < value.length;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.symmetric(horizontal: 9),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: error ? const Color(0xFFFFB4B4) : (filled ? AppColors.gold : Colors.transparent),
                border: Border.all(color: error ? const Color(0xFFFFB4B4) : Colors.white, width: 2),
              ),
            );
          }),
        ),
        const SizedBox(height: 28),
        row(['1', '2', '3']),
        row(['4', '5', '6']),
        row(['7', '8', '9']),
        Row(children: [
          btn(''),
          btn('0', onTap: () => _press('0')),
          btn('', onTap: _back, child: const Icon(Icons.backspace_outlined, color: Colors.white)),
        ]),
      ],
    );
  }
}

class _PinScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget pad;
  final Widget? footer;
  final bool showBack;
  const _PinScaffold({required this.title, required this.subtitle, required this.pad, this.footer, this.showBack = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: [
                if (showBack)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ),
                const Spacer(),
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle),
                  child: const Icon(Icons.lock_rounded, color: AppColors.gold, size: 36),
                ),
                const SizedBox(height: 18),
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(subtitle, textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
                const SizedBox(height: 30),
                pad,
                const Spacer(),
                if (footer != null) footer!,
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;
  const LockScreen({super.key, required this.onUnlocked});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _pin = '';
  bool _error = false;
  int _tries = 0;

  void _onChanged(String v) {
    setState(() {
      _pin = v;
      _error = false;
    });
    if (v.length == 4) {
      final store = context.read<AppStore>();
      if (store.checkPin(v)) {
        widget.onUnlocked();
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          _tries++;
          _error = true;
          _pin = '';
        });
      }
    }
  }

  Future<void> _forgot() async {
    final ok = await confirm(
      context,
      'Lupa PIN?',
      'Demi keamanan, PIN tidak bisa dilihat. Satu-satunya cara adalah MENGHAPUS SEMUA DATA lalu memulai dari awal '
          '(kamu bisa memulihkan dari file backup jika punya). Lanjutkan?',
      yes: 'Hapus semua data',
    );
    if (!ok || !mounted) return;
    context.read<AppStore>().resetAll();
  }

  @override
  Widget build(BuildContext context) {
    final name = context.read<AppStore>().settings.userName;
    return _PinScaffold(
      title: name.isEmpty ? 'Masukkan PIN' : 'Hai, $name',
      subtitle: _error ? 'PIN salah ($_tries kali). Coba lagi.' : 'Masukkan PIN untuk membuka CuanKu',
      pad: PinPad(value: _pin, onChanged: _onChanged, error: _error),
      footer: TextButton(
        onPressed: _forgot,
        child: const Text('Lupa PIN?', style: TextStyle(color: Colors.white)),
      ),
    );
  }
}

/// Layar membuat PIN baru (masukkan 2x). Mengembalikan PIN via Navigator.pop.
class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key});

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  String _first = '';
  String _pin = '';
  bool _confirming = false;
  bool _error = false;

  void _onChanged(String v) {
    setState(() {
      _pin = v;
      _error = false;
    });
    if (v.length < 4) return;
    if (!_confirming) {
      setState(() {
        _first = v;
        _pin = '';
        _confirming = true;
      });
    } else if (v == _first) {
      Navigator.pop(context, v);
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _pin = '';
        _first = '';
        _confirming = false;
        _error = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _PinScaffold(
      showBack: true,
      title: _confirming ? 'Ulangi PIN' : 'Buat PIN baru',
      subtitle: _error
          ? 'PIN tidak sama. Ulangi dari awal.'
          : (_confirming ? 'Masukkan PIN yang sama sekali lagi' : 'Buat PIN 4 angka yang mudah kamu ingat'),
      pad: PinPad(value: _pin, onChanged: _onChanged, error: _error),
    );
  }
}
