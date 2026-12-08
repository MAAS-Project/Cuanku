import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../defaults.dart';
import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'settings_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  final _name = TextEditingController();
  late final List<bool> _selected;
  late final List<TextEditingController> _balances;

  @override
  void initState() {
    super.initState();
    _selected = walletPresets.map((p) => p.selected).toList();
    _balances = walletPresets.map((_) => TextEditingController()).toList();
  }

  @override
  void dispose() {
    _name.dispose();
    for (final c in _balances) {
      c.dispose();
    }
    super.dispose();
  }

  void _finish() {
    final ws = <Wallet>[];
    for (int i = 0; i < walletPresets.length; i++) {
      if (!_selected[i]) continue;
      final p = walletPresets[i];
      ws.add(Wallet(
        id: newId(),
        name: p.name,
        icon: p.icon,
        color: p.color,
        initialBalance: parseAmount(_balances[i].text),
      ));
    }
    if (ws.isEmpty) {
      toast(context, 'Pilih minimal satu dompet');
      return;
    }
    context.read<AppStore>().finishOnboarding(_name.text.trim(), ws);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: _step == 0 ? _welcome() : _wallets(),
      ),
    );
  }

  Widget _welcome() {
    return Container(
      key: const ValueKey(0),
      decoration: const BoxDecoration(gradient: AppColors.headerGradient),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (ctx, cons) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: cons.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: const Icon(Icons.account_balance_wallet_rounded, color: AppColors.primaryDark, size: 46),
              ),
              const SizedBox(height: 24),
              const Text('CuanKu',
                  style: TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: -1)),
              const SizedBox(height: 8),
              Text(
                'Catat pengeluaran & pemasukan, atur anggaran harian, kejar target tabungan, dan kelola utang dalam satu aplikasi.',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 15, height: 1.45),
              ),
              const SizedBox(height: 28),
              for (final f in const [
                ['Dompet digital & tunai', Icons.account_balance_wallet_outlined],
                ['Anggaran & peringatan boros', Icons.notifications_active_outlined],
                ['Grafik & laporan lengkap', Icons.pie_chart_outline],
                ['Data aman di HP + PIN', Icons.lock_outline],
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    Icon(f[1] as IconData, color: AppColors.gold, size: 20),
                    const SizedBox(width: 10),
                    Text(f[0] as String, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                  ]),
                ),
              const Spacer(),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: inputDeco('Nama panggilanmu', icon: Icons.person_outline),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.primaryDark,
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => setState(() => _step = 1),
                  child: const Text('Lanjut', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                ),
              ),
              Center(
                child: TextButton.icon(
                  onPressed: () => restoreBackupFlow(context),
                  icon: const Icon(Icons.restore, color: Colors.white),
                  label: const Text('Pulihkan dari file backup', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _wallets() {
    return SafeArea(
      key: const ValueKey(1),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
            child: Row(children: [
              IconButton(onPressed: () => setState(() => _step = 0), icon: const Icon(Icons.arrow_back)),
              const Expanded(
                child: Text('Dompet kamu', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              ),
            ]),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 4, 24, 8),
            child: Text(
              'Pilih tempat kamu menyimpan uang dan isi saldo sekarang. Bisa diubah atau ditambah kapan saja.',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              itemCount: walletPresets.length,
              itemBuilder: (c, i) {
                final p = walletPresets[i];
                return SoftCard(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  margin: const EdgeInsets.only(bottom: 10),
                  onTap: () => setState(() => _selected[i] = !_selected[i]),
                  child: Column(
                    children: [
                      Row(children: [
                        CatAvatar(icon: p.icon, color: p.color, size: 40),
                        const SizedBox(width: 12),
                        Expanded(child: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700))),
                        Checkbox(
                          value: _selected[i],
                          activeColor: AppColors.primary,
                          onChanged: (v) => setState(() => _selected[i] = v ?? false),
                        ),
                      ]),
                      if (_selected[i])
                        Padding(
                          padding: const EdgeInsets.only(top: 6, bottom: 4),
                          child: TextField(
                            controller: _balances[i],
                            keyboardType: TextInputType.number,
                            inputFormatters: [ThousandsFormatter()],
                            decoration: inputDeco('Saldo saat ini', prefixText: 'Rp ', hint: '0'),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: _finish,
              child: const Text('Mulai Pakai CuanKu', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }
}
