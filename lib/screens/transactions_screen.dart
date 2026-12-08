import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets/common.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  DateTime _ref = DateTime.now();
  bool _allTime = false;
  String _q = '';
  TxType? _type;
  String? _walletId;
  String? _catId;
  bool _searching = false;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Txn> _filtered(AppStore store) {
    final range = store.monthRange(_ref);
    final q = _q.trim().toLowerCase();
    return store.txns.where((t) {
      if (!_allTime && !range.contains(t.date)) return false;
      if (_type != null && t.type != _type) return false;
      if (_walletId != null && t.walletId != _walletId && t.toWalletId != _walletId) return false;
      if (_catId != null && t.categoryId != _catId) return false;
      if (q.isNotEmpty) {
        final hay = [
          t.note,
          store.category(t.categoryId)?.name ?? '',
          store.wallet(t.walletId)?.name ?? '',
          t.amount.toString(),
        ].join(' ').toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final list = _filtered(store);
    final range = store.monthRange(_ref);

    int inc = 0, exp = 0;
    for (final t in list) {
      if (t.type == TxType.income) inc += t.amount;
      if (t.type == TxType.expense) exp += t.amount;
    }

    // Kelompokkan per hari
    final groups = <DateTime, List<Txn>>{};
    for (final t in list) {
      groups.putIfAbsent(dateOnly(t.date), () => []).add(t);
    }
    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    final filterCount = (_walletId != null ? 1 : 0) + (_catId != null ? 1 : 0);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        title: _searching
            ? TextField(
                controller: _search,
                autofocus: true,
                decoration: const InputDecoration(hintText: 'Cari catatan, kategori, nominal…', border: InputBorder.none),
                onChanged: (v) => setState(() => _q = v),
              )
            : const Text('Transaksi', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            icon: Icon(_searching ? Icons.close : Icons.search),
            onPressed: () => setState(() {
              _searching = !_searching;
              if (!_searching) {
                _q = '';
                _search.clear();
              }
            }),
          ),
          IconButton(
            icon: Badge(
              isLabelVisible: filterCount > 0,
              label: Text('$filterCount'),
              child: const Icon(Icons.tune),
            ),
            onPressed: () => _openFilter(store),
          ),
        ],
      ),
      body: Column(
        children: [
          // Navigasi periode
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  onPressed: _allTime ? null : () => setState(() => _ref = addMonths(range.start, -1)),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _allTime = !_allTime),
                    child: Column(
                      children: [
                        Text(_allTime ? 'Semua waktu' : fmtMonthYear(range.start.day == 1 ? range.start : range.end.subtract(const Duration(days: 1))),
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        Text(
                          _allTime
                              ? 'Ketuk untuk per bulan'
                              : '${fmtDateShort(range.start)} – ${fmtDateShort(range.end.subtract(const Duration(days: 1)))}',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _allTime ? null : () => setState(() => _ref = range.end),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
          // Filter jenis
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _chip('Semua', _type == null, () => setState(() => _type = null)),
                _chip('Pengeluaran', _type == TxType.expense, () => setState(() => _type = TxType.expense)),
                _chip('Pemasukan', _type == TxType.income, () => setState(() => _type = TxType.income)),
                _chip('Transfer', _type == TxType.transfer, () => setState(() => _type = TxType.transfer)),
              ],
            ),
          ),
          // Ringkasan
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: SoftCard(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              child: Row(
                children: [
                  _sum('Masuk', inc, AppColors.income),
                  _sum('Keluar', exp, AppColors.expense),
                  _sum('Selisih', inc - exp, inc - exp >= 0 ? AppColors.primary : AppColors.expense),
                ],
              ),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? ListView(children: const [
                    EmptyState(
                      icon: Icons.search_off,
                      title: 'Tidak ada transaksi',
                      subtitle: 'Coba ganti periode atau filter.',
                    ),
                  ])
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 110),
                    itemCount: days.length,
                    itemBuilder: (c, i) {
                      final d = days[i];
                      final items = groups[d]!;
                      int dayNet = 0;
                      for (final t in items) {
                        if (t.type == TxType.income) dayNet += t.amount;
                        if (t.type == TxType.expense) dayNet -= t.amount;
                      }
                      return SoftCard(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(relativeDay(d),
                                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
                                ),
                                Text(rp(dayNet, sign: true),
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                        color: dayNet >= 0 ? AppColors.income : AppColors.expense)),
                              ],
                            ),
                            const Divider(color: AppColors.line, height: 14),
                            for (final t in items)
                              Dismissible(
                                key: ValueKey(t.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 16),
                                  decoration: BoxDecoration(
                                    color: AppColors.expense.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.delete_outline, color: AppColors.expense),
                                ),
                                confirmDismiss: (_) =>
                                    confirm(context, 'Hapus transaksi?', 'Transaksi ini akan dihapus.'),
                                onDismissed: (_) {
                                  store.deleteTxn(t.id);
                                  toast(context, 'Transaksi dihapus');
                                },
                                child: TxnTile(txn: t),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: AppColors.primary,
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.line),
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppColors.text,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _sum(String label, int v, Color c) {
    return Expanded(
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(rp(v), style: TextStyle(fontWeight: FontWeight.w800, color: c)),
          ),
        ],
      ),
    );
  }

  Future<void> _openFilter(AppStore store) async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (c) => StatefulBuilder(builder: (c, setSheet) {
        final w = store.wallet(_walletId);
        final cat = store.category(_catId);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Filter', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: const Text('Dompet'),
                  subtitle: Text(w?.name ?? 'Semua dompet'),
                  trailing: _walletId == null
                      ? const Icon(Icons.chevron_right)
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            setState(() => _walletId = null);
                            setSheet(() {});
                          },
                        ),
                  onTap: () async {
                    final id = await pickWallet(c);
                    if (id != null) {
                      setState(() => _walletId = id);
                      setSheet(() {});
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.category_outlined),
                  title: const Text('Kategori'),
                  subtitle: Text(cat?.name ?? 'Semua kategori'),
                  trailing: _catId == null
                      ? const Icon(Icons.chevron_right)
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            setState(() => _catId = null);
                            setSheet(() {});
                          },
                        ),
                  onTap: () async {
                    final id = await pickCategory(c, _type == TxType.income ? TxType.income : TxType.expense);
                    if (id != null) {
                      setState(() => _catId = id);
                      setSheet(() {});
                    }
                  },
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _walletId = null;
                          _catId = null;
                          _type = null;
                        });
                        Navigator.pop(c);
                      },
                      child: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Terapkan')),
                  ),
                ]),
              ],
            ),
          ),
        );
      }),
    );
  }
}
