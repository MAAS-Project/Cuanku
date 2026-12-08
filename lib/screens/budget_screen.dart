import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets/common.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final list = [...store.budgets]..sort((a, b) => a.period.index.compareTo(b.period.index));
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar('Anggaran'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => showBudgetEditor(context),
        icon: const Icon(Icons.add),
        label: const Text('Anggaran'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          SoftCard(
            gradient: AppColors.headerGradient,
            child: const Row(children: [
              Icon(Icons.lightbulb_outline, color: AppColors.gold),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tetapkan batas belanja per kategori (harian, mingguan, atau bulanan). CuanKu akan memberi peringatan saat 80% terpakai.',
                  style: TextStyle(color: Colors.white, height: 1.4),
                ),
              ),
            ]),
          ),
          if (list.isEmpty)
            EmptyState(
              icon: Icons.donut_large,
              title: 'Belum ada anggaran',
              subtitle: 'Contoh: Makan Rp 30.000/hari atau Hiburan Rp 200.000/bulan.',
              actionLabel: 'Buat anggaran',
              onAction: () => showBudgetEditor(context),
            ),
          for (final b in list) _BudgetCard(budget: b),
        ],
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  final Budget budget;
  const _BudgetCard({required this.budget});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final b = budget;
    final cat = store.category(b.categoryId);
    final spent = store.budgetSpent(b);
    final ratio = b.amount == 0 ? 0.0 : spent / b.amount;
    final left = b.amount - spent;
    final color = budgetColor(ratio);
    final r = store.rangeFor(b.period, DateTime.now());
    final daysLeft = r.end.difference(dateOnly(DateTime.now())).inDays;
    final perDay = daysLeft > 0 && left > 0 ? left ~/ daysLeft : 0;

    return SoftCard(
      onTap: () => showBudgetEditor(context, existing: b),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            CatAvatar(icon: cat?.icon ?? 'wallet', color: cat?.color ?? AppColors.primary.toARGB32()),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(cat?.name ?? 'Semua pengeluaran', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                Text('${periodLabel(b.period)} • ${rp(b.amount)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
              child: Text('${(ratio * 100).round()}%', style: TextStyle(color: color, fontWeight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 12),
          ProgressLine(value: ratio, color: color, height: 10),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: Text('Terpakai ${rp(spent)}', style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
            ),
            Text(left >= 0 ? 'Sisa ${rp(left)}' : 'Lewat ${rp(-left)}',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: left >= 0 ? AppColors.text : AppColors.expense)),
          ]),
          if (b.period != Period.daily && perDay > 0) ...[
            const SizedBox(height: 6),
            Text('Aman dipakai ± ${rp(perDay)}/hari selama $daysLeft hari lagi',
                style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600)),
          ],
        ],
      ),
    );
  }
}

Future<void> showBudgetEditor(BuildContext context, {Budget? existing}) async {
  final store = context.read<AppStore>();
  final amount = TextEditingController(text: existing == null ? '' : groupNumber(existing.amount));
  String? catId = existing?.categoryId;
  Period period = existing?.period ?? Period.monthly;
  final formKey = GlobalKey<FormState>();

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.bg,
    builder: (c) => StatefulBuilder(builder: (c, setS) {
      final cat = store.category(catId);
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(c).viewInsets.bottom + 16),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(existing == null ? 'Anggaran baru' : 'Ubah anggaran',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              SoftCard(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                onTap: () async {
                  final id = await pickCategory(c, TxType.expense, allowAll: true);
                  if (id != null) setS(() => catId = id == '__all__' ? null : id);
                },
                child: Row(children: [
                  CatAvatar(icon: cat?.icon ?? 'wallet', color: cat?.color ?? AppColors.primary.toARGB32()),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(cat?.name ?? 'Semua pengeluaran', style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  const Icon(Icons.chevron_right),
                ]),
              ),
              SegmentedButton<Period>(
                segments: const [
                  ButtonSegment(value: Period.daily, label: Text('Harian')),
                  ButtonSegment(value: Period.weekly, label: Text('Mingguan')),
                  ButtonSegment(value: Period.monthly, label: Text('Bulanan')),
                ],
                selected: {period},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setS(() => period = s.first),
              ),
              const SizedBox(height: 12),
              AmountField(controller: amount, label: 'Batas anggaran'),
              const SizedBox(height: 16),
              Row(children: [
                if (existing != null)
                  IconButton(
                    onPressed: () async {
                      final ok = await confirm(c, 'Hapus anggaran?', 'Anggaran ini akan dihapus.');
                      if (ok) {
                        store.deleteBudget(existing!.id);
                        if (c.mounted) Navigator.pop(c);
                      }
                    },
                    icon: const Icon(Icons.delete_outline, color: AppColors.expense),
                  ),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    onPressed: () {
                      if (!formKey.currentState!.validate()) return;
                      final dup = store.budgets.any((b) =>
                          b.id != existing?.id && b.categoryId == catId && b.period == period);
                      if (dup) {
                        toast(c, 'Anggaran untuk kategori & periode ini sudah ada');
                        return;
                      }
                      store.upsertBudget(Budget(
                        id: existing?.id ?? newId(),
                        categoryId: catId,
                        amount: parseAmount(amount.text),
                        period: period,
                      ));
                      Navigator.pop(c);
                    },
                    child: const Text('Simpan'),
                  ),
                ),
              ]),
            ],
          ),
        ),
      );
    }),
  );
}
