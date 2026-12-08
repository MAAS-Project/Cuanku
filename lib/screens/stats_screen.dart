import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets/common.dart';

enum _SP { day, week, month, year }

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  _SP _p = _SP.month;
  DateTime _ref = DateTime.now();
  TxType _donutType = TxType.expense;

  DateRange _range(AppStore s, DateTime ref) {
    switch (_p) {
      case _SP.day:
        return s.dayRange(ref);
      case _SP.week:
        return s.weekRange(ref);
      case _SP.month:
        return s.monthRange(ref);
      case _SP.year:
        return s.yearRange(ref);
    }
  }

  DateTime _shift(DateRange r, int dir) {
    switch (_p) {
      case _SP.day:
        return DateTime(r.start.year, r.start.month, r.start.day + dir);
      case _SP.week:
        return DateTime(r.start.year, r.start.month, r.start.day + 7 * dir);
      case _SP.month:
        return addMonths(r.start, dir);
      case _SP.year:
        return DateTime(r.start.year + dir, 1, 1);
    }
  }

  String _title(DateRange r) {
    final last = r.end.subtract(const Duration(days: 1));
    switch (_p) {
      case _SP.day:
        return relativeDay(r.start);
      case _SP.week:
        return '${r.start.day} ${kMonthsShort[r.start.month - 1]} – ${last.day} ${kMonthsShort[last.month - 1]} ${last.year}';
      case _SP.month:
        return r.start.day == 1 ? fmtMonthYear(r.start) : '${fmtDateShort(r.start)} – ${fmtDateShort(last)}';
      case _SP.year:
        return 'Tahun ${r.start.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final r = _range(store, _ref);
    final prev = _range(store, _shift(r, -1));
    final inc = store.sumOf(TxType.income, r);
    final exp = store.sumOf(TxType.expense, r);
    final prevExp = store.sumOf(TxType.expense, prev);
    final now = DateTime.now();
    final elapsedDays = r.contains(now) ? dateOnly(now).difference(r.start).inDays + 1 : r.days;
    final avg = elapsedDays > 0 ? (exp / elapsedDays).round() : 0;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar('Statistik'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
        children: [
          SegmentedButton<_SP>(
            segments: const [
              ButtonSegment(value: _SP.day, label: Text('Hari')),
              ButtonSegment(value: _SP.week, label: Text('Minggu')),
              ButtonSegment(value: _SP.month, label: Text('Bulan')),
              ButtonSegment(value: _SP.year, label: Text('Tahun')),
            ],
            selected: {_p},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() {
              _p = s.first;
              _ref = DateTime.now();
            }),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(onPressed: () => setState(() => _ref = _shift(r, -1)), icon: const Icon(Icons.chevron_left)),
              Expanded(
                child: Text(_title(r),
                    textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ),
              IconButton(onPressed: () => setState(() => _ref = _shift(r, 1)), icon: const Icon(Icons.chevron_right)),
            ],
          ),
          // Ringkasan
          Row(children: [
            Expanded(child: _statCard('Pemasukan', rp(inc), AppColors.income, Icons.south_west_rounded)),
            const SizedBox(width: 10),
            Expanded(child: _statCard('Pengeluaran', rp(exp), AppColors.expense, Icons.north_east_rounded)),
          ]),
          Row(children: [
            Expanded(
                child: _statCard('Selisih', rp(inc - exp, sign: true), inc - exp >= 0 ? AppColors.primary : AppColors.expense,
                    Icons.compare_arrows_rounded)),
            const SizedBox(width: 10),
            Expanded(child: _statCard('Rata-rata/hari', rp(avg), const Color(0xFFF59E0B), Icons.calendar_today_rounded)),
          ]),
          _compareCard(exp, prevExp),
          if (_p != _SP.day) _barSection(store, r),
          _donutSection(context, store, r),
          _walletSection(store, r),
          _insights(store, r),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, Color c, IconData icon) {
    return SoftCard(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: c.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: Icon(icon, color: c, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value, style: TextStyle(fontWeight: FontWeight.w800, color: c, fontSize: 15)),
              ),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _compareCard(int exp, int prevExp) {
    String text;
    Color c;
    IconData icon;
    if (prevExp == 0 && exp == 0) {
      text = 'Belum ada pengeluaran di periode ini maupun sebelumnya.';
      c = AppColors.muted;
      icon = Icons.info_outline;
    } else if (prevExp == 0) {
      text = 'Periode sebelumnya tidak ada pengeluaran.';
      c = AppColors.muted;
      icon = Icons.info_outline;
    } else {
      final diff = exp - prevExp;
      final pct = (diff.abs() / prevExp * 100).round();
      if (diff > 0) {
        text = 'Pengeluaran naik $pct% (${rp(diff)}) dibanding periode sebelumnya.';
        c = AppColors.expense;
        icon = Icons.trending_up_rounded;
      } else if (diff < 0) {
        text = 'Mantap! Pengeluaran turun $pct% (${rp(-diff)}) dibanding periode sebelumnya.';
        c = AppColors.income;
        icon = Icons.trending_down_rounded;
      } else {
        text = 'Pengeluaran sama dengan periode sebelumnya.';
        c = AppColors.muted;
        icon = Icons.trending_flat_rounded;
      }
    }
    return SoftCard(
      color: c.withValues(alpha: 0.08),
      child: Row(children: [
        Icon(icon, color: c),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(color: c == AppColors.muted ? AppColors.text : c, fontWeight: FontWeight.w600))),
      ]),
    );
  }

  Widget _barSection(AppStore store, DateRange r) {
    final labels = <String>[];
    final a = <double>[];
    final b = <double>[];
    if (_p == _SP.year) {
      for (int m = 1; m <= 12; m++) {
        final mr = DateRange(DateTime(r.start.year, m, 1), DateTime(r.start.year, m + 1, 1));
        labels.add(kMonthsShort[m - 1]);
        a.add(store.sumOf(TxType.expense, mr).toDouble());
        b.add(store.sumOf(TxType.income, mr).toDouble());
      }
    } else {
      var d = r.start;
      while (d.isBefore(r.end)) {
        final dr = store.dayRange(d);
        labels.add(_p == _SP.week ? kDaysShort[d.weekday - 1] : '${d.day}');
        a.add(store.sumOf(TxType.expense, dr).toDouble());
        b.add(store.sumOf(TxType.income, dr).toDouble());
        d = DateTime(d.year, d.month, d.day + 1);
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Arus kas'),
        SoftCard(child: BarChart(labels: labels, a: a, b: b, height: 160)),
      ],
    );
  }

  Widget _donutSection(BuildContext context, AppStore store, DateRange r) {
    final data = store.byCategory(_donutType, r);
    final total = data.fold<int>(0, (s, e) => s + e.value);
    final slices = <DonutSlice>[];
    for (final e in data) {
      final c = store.category(e.key);
      slices.add(DonutSlice(e.value.toDouble(), Color(c?.color ?? 0xFF78716C)));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          const Expanded(child: SectionTitle('Per kategori')),
          SegmentedButton<TxType>(
            segments: const [
              ButtonSegment(value: TxType.expense, label: Text('Keluar')),
              ButtonSegment(value: TxType.income, label: Text('Masuk')),
            ],
            selected: {_donutType},
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            onSelectionChanged: (s) => setState(() => _donutType = s.first),
          ),
        ]),
        SoftCard(
          child: data.isEmpty
              ? const EmptyState(icon: Icons.pie_chart_outline, title: 'Belum ada data', subtitle: 'Tidak ada transaksi di periode ini.')
              : Column(
                  children: [
                    DonutChart(
                      slices: slices,
                      size: 190,
                      center: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_donutType == TxType.expense ? 'Total keluar' : 'Total masuk',
                              style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                          Text(rpShort(total), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    for (final e in data)
                      _catRow(context, store, e.key, e.value, total, r),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _catRow(BuildContext context, AppStore store, String catId, int value, int total, DateRange r) {
    final c = store.category(catId);
    final pct = total == 0 ? 0.0 : value / total;
    final color = Color(c?.color ?? 0xFF78716C);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _showCategoryTxns(context, store, catId, r),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          CatAvatar(icon: c?.icon ?? 'more', color: c?.color ?? 0xFF78716C, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(c?.name ?? 'Tanpa kategori',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  Text(rp(value), style: const TextStyle(fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 5),
                Row(children: [
                  Expanded(child: ProgressLine(value: pct, color: color, height: 6)),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 40,
                    child: Text('${(pct * 100).toStringAsFixed(pct < 0.1 ? 1 : 0)}%',
                        textAlign: TextAlign.right, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                  ),
                ]),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  void _showCategoryTxns(BuildContext context, AppStore store, String catId, DateRange r) {
    final list = store.txnsIn(r).where((t) => t.categoryId == catId && t.type == _donutType).toList();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.92,
        builder: (c2, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Text(store.category(catId)?.name ?? '-', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Text('${list.length} transaksi', style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 8),
            for (final t in list) TxnTile(txn: t, showDate: true),
          ],
        ),
      ),
    );
  }

  Widget _walletSection(AppStore store, DateRange r) {
    final ws = store.wallets;
    final rows = <Widget>[];
    final totals = <String, int>{};
    for (final w in ws) {
      final v = store.sumOf(TxType.expense, r, walletId: w.id);
      if (v > 0) totals[w.id] = v;
    }
    if (totals.isEmpty) return const SizedBox.shrink();
    final total = totals.values.fold<int>(0, (s, v) => s + v);
    final sorted = totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    for (final e in sorted) {
      final w = store.wallet(e.key)!;
      rows.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          CatAvatar(icon: w.icon, color: w.color, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(w.name, style: const TextStyle(fontWeight: FontWeight.w700))),
                Text(rp(e.value), style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 5),
              ProgressLine(value: e.value / total, color: Color(w.color), height: 6),
            ]),
          ),
        ]),
      ));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Pengeluaran per dompet'),
        SoftCard(child: Column(children: rows)),
      ],
    );
  }

  Widget _insights(AppStore store, DateRange r) {
    final list = store.txnsIn(r).where((t) => t.type == TxType.expense).toList();
    if (list.isEmpty) return const SizedBox.shrink();
    final biggest = list.reduce((a, b) => a.amount >= b.amount ? a : b);
    final perDay = <DateTime, int>{};
    final perWeekday = List<int>.filled(7, 0);
    for (final t in list) {
      final d = dateOnly(t.date);
      perDay[d] = (perDay[d] ?? 0) + t.amount;
      perWeekday[t.date.weekday - 1] += t.amount;
    }
    final topDay = perDay.entries.reduce((a, b) => a.value >= b.value ? a : b);
    int wd = 0;
    for (int i = 1; i < 7; i++) {
      if (perWeekday[i] > perWeekday[wd]) wd = i;
    }
    final topCat = store.byCategory(TxType.expense, r).first;
    final topCatName = store.category(topCat.key)?.name ?? '-';

    Widget row(IconData icon, String title, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(children: [
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(title, style: const TextStyle(color: AppColors.muted))),
            Flexible(
              child: Text(value,
                  textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ]),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Insight'),
        SoftCard(
          child: Column(children: [
            row(Icons.local_fire_department_outlined, 'Paling boros di', '$topCatName (${rpShort(topCat.value)})'),
            row(Icons.receipt_outlined, 'Transaksi terbesar',
                '${biggest.note.isNotEmpty ? biggest.note : (store.category(biggest.categoryId)?.name ?? '-')} (${rpShort(biggest.amount)})'),
            row(Icons.event_outlined, 'Hari paling boros', '${fmtDateShort(topDay.key)} (${rpShort(topDay.value)})'),
            if (_p != _SP.day) row(Icons.date_range_outlined, 'Hari favorit belanja', kDays[wd]),
            row(Icons.format_list_numbered, 'Jumlah transaksi keluar', '${list.length}x'),
          ]),
        ),
      ],
    );
  }
}
