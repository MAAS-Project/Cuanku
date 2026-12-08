import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../store.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'budget_screen.dart';
import 'categories_screen.dart';
import 'debts_screen.dart';
import 'goals_screen.dart';
import 'recurring_screen.dart';
import 'settings_screen.dart';
import 'split_screen.dart';
import 'wallets_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final name = store.settings.userName;
    void open(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

    Widget item(String icon, int color, String title, String sub, Widget page) => ListTile(
          leading: CatAvatar(icon: icon, color: color, size: 42),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(sub, style: const TextStyle(fontSize: 12)),
          trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
          onTap: () => open(page),
        );

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar('Lainnya'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
        children: [
          SoftCard(
            gradient: AppColors.headerGradient,
            onTap: () => open(const SettingsScreen()),
            child: Row(children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.gold,
                child: Text(name.isEmpty ? '🙂' : name[0].toUpperCase(),
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.primaryDark)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name.isEmpty ? 'Pengguna CuanKu' : name,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                  Text('${store.txns.length} transaksi • ${store.activeWallets.length} dompet',
                      style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
              const Icon(Icons.settings, color: Colors.white),
            ]),
          ),
          const SectionTitle('Kelola keuangan'),
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              item('quote', 0xFF0E8F6E, 'Anggaran', '${store.budgets.length} anggaran aktif', const BudgetScreen()),
              item('savings', 0xFFF2B33D, 'Target Tabungan', '${store.goals.length} target', const GoalsScreen()),
              item('receipt', 0xFF6366F1, 'Transaksi Rutin & Tagihan', '${store.recurrings.length} jadwal',
                  const RecurringScreen()),
              item('people', 0xFFE5484D, 'Utang & Piutang',
                  'Utang ${rp(store.totalHutang)} • Piutang ${rp(store.totalPiutang)}', const DebtsScreen()),
              item('restaurant', 0xFFEA580C, 'Patungan', 'Bagi tagihan bareng teman', const SplitScreen()),
            ]),
          ),
          const SectionTitle('Data master'),
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              item('wallet', 0xFF0284C7, 'Dompet', '${store.activeWallets.length} dompet aktif', const WalletsScreen()),
              item('more', 0xFF9333EA, 'Kategori', '${store.categories.length} kategori', const CategoriesScreen()),
            ]),
          ),
          const SectionTitle('Aplikasi'),
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              item('security', 0xFF475569, 'Pengaturan', 'PIN, backup, ekspor, periode', const SettingsScreen()),
            ]),
          ),
          SoftCard(
            color: AppColors.goldSoft,
            child: const Row(children: [
              Icon(Icons.tips_and_updates_outlined, color: Color(0xFFB45309)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tips: buat transaksi rutin "Uang saku" mode Otomatis setiap hari, lalu atur batas jajan harian di Beranda.',
                  style: TextStyle(color: Color(0xFF7C4A03), height: 1.4),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}
