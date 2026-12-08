import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'add_transaction_screen.dart';
import 'budget_screen.dart';
import 'debts_screen.dart';
import 'goals_screen.dart';
import 'recurring_screen.dart';
import 'split_screen.dart';
import 'wallets_screen.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback onSeeAll;
  final VoidCallback onOpenStats;
  const HomeScreen({super.key, required this.onSeeAll, required this.onOpenStats});

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.settings;
    final hide = s.hideBalance;
    final month = store.monthRange(DateTime.now());
    final inc = store.sumOf(TxType.income, month);
    final exp = store.sumOf(TxType.expense, month);
    final recent = store.txns.take(6).toList();

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          store.processRecurring();
        },
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _header(context, store, inc, exp, hide),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _todayCard(context, store),
                  _reminders(context, store),
                  SectionTitle('Dompet', action: 'Kelola', onAction: () => _open(context, const WalletsScreen())),
                  _walletStrip(context, store, hide),
                  const SizedBox(height: 8),
                  const SectionTitle('Fitur'),
                  _features(context),
                  const SizedBox(height: 4),
                  SectionTitle('7 hari terakhir', action: 'Statistik', onAction: onOpenStats),
                  _weekChart(store),
                  SectionTitle('Transaksi terbaru', action: 'Lihat semua', onAction: onSeeAll),
                  SoftCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: recent.isEmpty
                        ? EmptyState(
                            icon: Icons.receipt_long,
                            title: 'Belum ada transaksi',
                            subtitle: 'Tekan tombol + di bawah untuk mencatat pengeluaran pertamamu.',
                            actionLabel: 'Catat sekarang',
                            onAction: () => _open(context, const AddTransactionScreen()),
                          )
                        : Column(children: [for (final t in recent) TxnTile(txn: t, showDate: true)]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context, AppStore store, int inc, int exp, bool hide) {
    final name = store.settings.userName;
    String money(int v) => hide ? 'Rp •••••••' : rp(v);
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(greeting(), style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
                        Text(name.isEmpty ? 'Selamat datang 👋' : '$name 👋',
                            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => store.updateSettings((s) => s.hideBalance = !s.hideBalance),
                    icon: Icon(hide ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Total saldo', style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(money(store.totalBalance),
                    style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
              ),
              const SizedBox(height: 4),
              Text('Periode ${fmtDateShort(store.monthRange(DateTime.now()).start)} – sekarang',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _miniStat('Pemasukan', money(inc), Icons.south_west_rounded, const Color(0xFFB8F5D0))),
                  const SizedBox(width: 10),
                  Expanded(child: _miniStat('Pengeluaran', money(exp), Icons.north_east_rounded, const Color(0xFFFFC9C9))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniStat(String label, String value, IconData icon, Color iconColor) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _todayCard(BuildContext context, AppStore store) {
    final limit = store.settings.dailyLimit;
    final spent = store.todayExpense;
    final income = store.todayIncome;
    final runway = store.daysOfRunway;
    final ratio = limit > 0 ? spent / limit : 0.0;
    final left = limit - spent;
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CatAvatar(icon: 'wallet', color: 0xFFF2B33D, size: 40),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('Hari ini', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
              TextButton(
                onPressed: () => _setDailyLimit(context, store),
                child: Text(limit > 0 ? 'Ubah batas' : 'Atur batas'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _kv('Keluar', rp(spent), AppColors.expense)),
              Expanded(child: _kv('Masuk', rp(income), AppColors.income)),
              Expanded(
                child: _kv(limit > 0 ? (left >= 0 ? 'Sisa jatah' : 'Lewat batas') : 'Batas harian',
                    limit > 0 ? rp(left.abs()) : '-', limit > 0 && left < 0 ? AppColors.expense : AppColors.primary),
              ),
            ],
          ),
          if (limit > 0) ...[
            const SizedBox(height: 10),
            ProgressLine(value: ratio, color: budgetColor(ratio)),
            const SizedBox(height: 6),
            Text(
              ratio >= 1
                  ? 'Jatah hari ini sudah habis. Rem dulu ya! 🛑'
                  : ratio >= 0.8
                      ? 'Hampir habis, hati-hati jajan. ⚠️'
                      : 'Aman, kamu masih hemat hari ini. 👍',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
          if (runway != null) ...[
            const Divider(height: 22, color: AppColors.line),
            Row(children: [
              const Icon(Icons.timelapse_rounded, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Rata-rata keluar ${rp(store.avgDailyExpense30)}/hari. Saldo cukup ± $runway hari lagi.',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.text),
                ),
              ),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _kv(String k, String v, Color c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(k, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(v, style: TextStyle(fontWeight: FontWeight.w800, color: c)),
        ),
      ],
    );
  }

  Future<void> _setDailyLimit(BuildContext context, AppStore store) async {
    final c = TextEditingController(
        text: store.settings.dailyLimit > 0 ? groupNumber(store.settings.dailyLimit) : '');
    final r = await showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Batas jajan harian'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Cocok untuk uang saku harian. Isi 0 untuk mematikan.',
                style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 12),
            AmountField(controller: c, label: 'Batas per hari', autofocus: true),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, parseAmount(c.text)), child: const Text('Simpan')),
        ],
      ),
    );
    if (r != null) store.updateSettings((s) => s.dailyLimit = r);
  }

  Widget _reminders(BuildContext context, AppStore store) {
    final items = <Widget>[];
    for (final r in store.dueReminders) {
      final isLate = dateOnly(r.nextDate).isBefore(dateOnly(DateTime.now()));
      items.add(_alertTile(
        icon: Icons.notifications_active_rounded,
        color: isLate ? AppColors.expense : const Color(0xFFF59E0B),
        title: '${r.name} • ${rp(r.amount)}',
        subtitle: '${isLate ? 'Terlambat' : 'Jatuh tempo'}: ${relativeDay(r.nextDate)}',
        actions: [
          TextButton(onPressed: () => store.skipRecurring(r), child: const Text('Lewati')),
          FilledButton(
            onPressed: () {
              store.payRecurring(r);
              toast(context, '${r.name} dicatat');
            },
            child: Text(r.type == TxType.income ? 'Terima' : 'Bayar'),
          ),
        ],
      ));
    }
    for (final d in store.debtsDueSoon) {
      final hut = d.kind == DebtKind.hutang;
      items.add(_alertTile(
        icon: Icons.people_outline,
        color: hut ? AppColors.expense : AppColors.transfer,
        title: hut ? 'Utang ke ${d.person}' : 'Tagih ${d.person}',
        subtitle: 'Sisa ${rp(d.remaining)} • tempo ${relativeDay(d.dueDate!)}',
        actions: [
          TextButton(onPressed: () => _open(context, const DebtsScreen()), child: const Text('Buka')),
        ],
      ));
    }
    for (final b in store.budgetWarnings) {
      final spent = store.budgetSpent(b);
      final over = spent >= b.amount;
      final name = b.categoryId == null ? 'Semua pengeluaran' : (store.category(b.categoryId)?.name ?? '-');
      items.add(_alertTile(
        icon: Icons.warning_amber_rounded,
        color: over ? AppColors.expense : const Color(0xFFF59E0B),
        title: '$name ${over ? 'melebihi' : 'hampir habis'}',
        subtitle: 'Anggaran ${periodLabel(b.period).toLowerCase()}: ${rp(spent)} / ${rp(b.amount)}',
        actions: [
          TextButton(onPressed: () => _open(context, const BudgetScreen()), child: const Text('Lihat')),
        ],
      ));
    }
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [const SectionTitle('Perlu perhatian'), ...items],
    );
  }

  Widget _alertTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required List<Widget> actions,
  }) {
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 6),
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          Row(children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.14), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ],
              ),
            ),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: actions),
        ],
      ),
    );
  }

  Widget _walletStrip(BuildContext context, AppStore store, bool hide) {
    final ws = store.activeWallets;
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: ws.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (c, i) {
          if (i == ws.length) {
            return GestureDetector(
              onTap: () => _open(context, const WalletsScreen()),
              child: Container(
                width: 92,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.4), width: 1.5),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_circle_outline, color: AppColors.primary),
                    SizedBox(height: 6),
                    Text('Tambah', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            );
          }
          final w = ws[i];
          final col = Color(w.color);
          return GestureDetector(
            onTap: () => _open(context, WalletDetailScreen(walletId: w.id)),
            child: Container(
              width: 156,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: [col, Color.lerp(col, Colors.black, 0.25)!],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(iconOf(w.icon), color: Colors.white, size: 20),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(w.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                  const Spacer(),
                  Text('Saldo', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(hide ? 'Rp •••••' : rp(store.balanceOf(w.id)),
                        style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _features(BuildContext context) {
    final items = <List<dynamic>>[
      ['Anggaran', 'quote', 0xFF0E8F6E, const BudgetScreen()],
      ['Tabungan', 'savings', 0xFFF2B33D, const GoalsScreen()],
      ['Rutin', 'receipt', 0xFF6366F1, const RecurringScreen()],
      ['Utang', 'people', 0xFFE5484D, const DebtsScreen()],
      ['Patungan', 'restaurant', 0xFFEA580C, const SplitScreen()],
      ['Dompet', 'wallet', 0xFF0284C7, const WalletsScreen()],
    ];
    return SoftCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 6,
        childAspectRatio: 1.25,
        children: [
          for (final it in items)
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _open(context, it[3] as Widget),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CatAvatar(icon: it[1] as String, color: it[2] as int, size: 46),
                  const SizedBox(height: 6),
                  Text(it[0] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _weekChart(AppStore store) {
    final today = dateOnly(DateTime.now());
    final labels = <String>[];
    final exp = <double>[];
    final inc = <double>[];
    for (int i = 6; i >= 0; i--) {
      final d = DateTime(today.year, today.month, today.day - i);
      final r = store.dayRange(d);
      labels.add(i == 0 ? 'Ini' : kDaysShort[d.weekday - 1]);
      exp.add(store.sumOf(TxType.expense, r).toDouble());
      inc.add(store.sumOf(TxType.income, r).toDouble());
    }
    return SoftCard(
      child: Column(
        children: [
          BarChart(labels: labels, a: exp, b: inc, height: 130),
          const SizedBox(height: 8),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Legend(color: AppColors.income, label: 'Pemasukan'),
              SizedBox(width: 16),
              _Legend(color: AppColors.expense, label: 'Pengeluaran'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
    ]);
  }
}
