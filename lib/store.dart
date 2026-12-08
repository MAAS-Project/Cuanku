import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier, debugPrint;
import 'package:path_provider/path_provider.dart';

import 'defaults.dart';
import 'models.dart';
import 'utils.dart';

class DateRange {
  final DateTime start; // inklusif
  final DateTime end; // eksklusif
  const DateRange(this.start, this.end);
  bool contains(DateTime d) => !d.isBefore(start) && d.isBefore(end);
  int get days {
    final d = (end.difference(start).inHours / 24).round();
    return d < 1 ? 1 : d;
  }
}

/// Pusat data & logika aplikasi. Semua data disimpan lokal di HP (file JSON).
class AppStore extends ChangeNotifier {
  bool loaded = false;
  Settings settings = Settings();
  List<Wallet> wallets = [];
  List<Category> categories = [];
  List<Txn> txns = [];
  List<Budget> budgets = [];
  List<Goal> goals = [];
  List<Recurring> recurrings = [];
  List<Debt> debts = [];
  List<SplitBill> splits = [];

  File? _file;
  Future<void> _writeChain = Future.value();

  // ---------------- Simpan & muat ----------------

  Future<void> load() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      _file = File('${dir.path}/cuanku_data.json');
      if (await _file!.exists()) {
        final raw = await _file!.readAsString();
        _fromMap(jsonDecode(raw) as Map<String, dynamic>);
      } else {
        categories = defaultCategories();
      }
    } catch (e) {
      debugPrint('Gagal memuat data: $e');
      if (categories.isEmpty) categories = defaultCategories();
    }
    processRecurring(save: false);
    loaded = true;
    notifyListeners();
    _save();
  }

  Map<String, dynamic> _toMap() => {
        'app': 'cuanku',
        'version': 1,
        'exportedAt': DateTime.now().toIso8601String(),
        'settings': settings.toJson(),
        'wallets': wallets.map((e) => e.toJson()).toList(),
        'categories': categories.map((e) => e.toJson()).toList(),
        'txns': txns.map((e) => e.toJson()).toList(),
        'budgets': budgets.map((e) => e.toJson()).toList(),
        'goals': goals.map((e) => e.toJson()).toList(),
        'recurrings': recurrings.map((e) => e.toJson()).toList(),
        'debts': debts.map((e) => e.toJson()).toList(),
        'splits': splits.map((e) => e.toJson()).toList(),
      };

  List<T> _list<T>(dynamic v, T Function(Map<String, dynamic>) f) =>
      ((v as List?) ?? []).map((e) => f(Map<String, dynamic>.from(e as Map))).toList();

  void _fromMap(Map<String, dynamic> m) {
    settings = Settings.fromJson(Map<String, dynamic>.from((m['settings'] as Map?) ?? {}));
    wallets = _list(m['wallets'], Wallet.fromJson);
    categories = _list(m['categories'], Category.fromJson);
    if (categories.isEmpty) categories = defaultCategories();
    txns = _list(m['txns'], Txn.fromJson);
    budgets = _list(m['budgets'], Budget.fromJson);
    goals = _list(m['goals'], Goal.fromJson);
    recurrings = _list(m['recurrings'], Recurring.fromJson);
    debts = _list(m['debts'], Debt.fromJson);
    splits = _list(m['splits'], SplitBill.fromJson);
    _sortTxns();
  }

  void _save() {
    final f = _file;
    if (f == null) return;
    final data = jsonEncode(_toMap());
    _writeChain = _writeChain.then((_) async {
      try {
        final tmp = File('${f.path}.tmp');
        await tmp.writeAsString(data, flush: true);
        await tmp.rename(f.path);
      } catch (e) {
        debugPrint('Gagal menyimpan: $e');
      }
    });
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  // ---------------- Backup, restore, ekspor ----------------

  String exportJson() => const JsonEncoder.withIndent('  ').convert(_toMap());

  /// Mengembalikan null jika berhasil, atau pesan galat.
  String? importJson(String raw) {
    try {
      final m = jsonDecode(raw);
      if (m is! Map || m['app'] != 'cuanku') {
        return 'File ini bukan backup CuanKu.';
      }
      _fromMap(Map<String, dynamic>.from(m));
      settings.onboarded = true;
      processRecurring(save: false);
      _changed();
      return null;
    } catch (e) {
      return 'File backup rusak atau tidak bisa dibaca.';
    }
  }

  String exportCsv({DateRange? range}) {
    final b = StringBuffer();
    b.writeln('Tanggal,Jam,Jenis,Kategori,Dompet,Ke Dompet,Jumlah,Catatan');
    final list = txns.reversed.where((t) => range == null || range.contains(t.date));
    for (final t in list) {
      final jenis = t.type == TxType.expense
          ? 'Pengeluaran'
          : t.type == TxType.income
              ? 'Pemasukan'
              : 'Transfer';
      b.writeln([
        '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}-${t.date.day.toString().padLeft(2, '0')}',
        fmtTime(t.date),
        jenis,
        csvCell(category(t.categoryId)?.name ?? (t.type == TxType.transfer ? 'Transfer' : '-')),
        csvCell(wallet(t.walletId)?.name ?? '-'),
        csvCell(t.toWalletId == null ? '' : (wallet(t.toWalletId)?.name ?? '-')),
        (t.type == TxType.expense ? -t.amount : t.amount).toString(),
        csvCell(t.note),
      ].join(','));
    }
    return b.toString();
  }

  void resetAll() {
    settings = Settings();
    wallets = [];
    categories = defaultCategories();
    txns = [];
    budgets = [];
    goals = [];
    recurrings = [];
    debts = [];
    splits = [];
    _changed();
  }

  // ---------------- Pengaturan & PIN ----------------

  String _hash(String pin) => sha256.convert(utf8.encode('cuanku::$pin')).toString();
  bool get hasPin => settings.pinHash != null && settings.pinHash!.isNotEmpty;
  bool checkPin(String pin) => settings.pinHash == _hash(pin);
  void setPin(String? pin) {
    settings.pinHash = pin == null ? null : _hash(pin);
    _changed();
  }

  void updateSettings(void Function(Settings s) f) {
    f(settings);
    _changed();
  }

  void finishOnboarding(String name, List<Wallet> ws) {
    settings.userName = name;
    settings.onboarded = true;
    wallets = ws;
    _changed();
  }

  // ---------------- Dompet ----------------

  List<Wallet> get activeWallets => wallets.where((w) => !w.archived).toList();

  Wallet? wallet(String? id) {
    if (id == null) return null;
    for (final w in wallets) {
      if (w.id == id) return w;
    }
    return null;
  }

  int balanceOf(String walletId) {
    final w = wallet(walletId);
    int b = w?.initialBalance ?? 0;
    for (final t in txns) {
      if (t.type == TxType.income && t.walletId == walletId) b += t.amount;
      if (t.type == TxType.expense && t.walletId == walletId) b -= t.amount;
      if (t.type == TxType.transfer) {
        if (t.walletId == walletId) b -= t.amount;
        if (t.toWalletId == walletId) b += t.amount;
      }
    }
    return b;
  }

  int get totalBalance => activeWallets.fold(0, (s, w) => s + balanceOf(w.id));

  void upsertWallet(Wallet w) {
    final i = wallets.indexWhere((x) => x.id == w.id);
    if (i >= 0) {
      wallets[i] = w;
    } else {
      wallets.add(w);
    }
    _changed();
  }

  bool walletUsed(String id) =>
      txns.any((t) => t.walletId == id || t.toWalletId == id) ||
      recurrings.any((r) => r.walletId == id);

  /// Hapus dompet. Jika sudah dipakai transaksi, dompet diarsipkan saja.
  bool deleteWallet(String id) {
    if (walletUsed(id)) {
      wallet(id)?.archived = true;
      _changed();
      return false;
    }
    wallets.removeWhere((w) => w.id == id);
    _changed();
    return true;
  }

  // ---------------- Kategori ----------------

  Category? category(String? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<Category> categoriesOf(TxType type) =>
      categories.where((c) => c.type == type).toList();

  void upsertCategory(Category c) {
    final i = categories.indexWhere((x) => x.id == c.id);
    if (i >= 0) {
      categories[i] = c;
    } else {
      categories.add(c);
    }
    _changed();
  }

  /// Hapus kategori; transaksinya dipindah ke "Lain-lain".
  void deleteCategory(String id) {
    final c = category(id);
    if (c == null) return;
    final fallbackId = c.type == TxType.income ? 'c_lainnya_in' : 'c_lainnya_out';
    if (id == fallbackId) return;
    if (category(fallbackId) == null) {
      categories.add(Category(
          id: fallbackId,
          name: 'Lain-lain',
          type: c.type,
          icon: 'more',
          color: 0xFF78716C));
    }
    for (final t in txns) {
      if (t.categoryId == id) t.categoryId = fallbackId;
    }
    for (final r in recurrings) {
      if (r.categoryId == id) r.categoryId = fallbackId;
    }
    budgets.removeWhere((b) => b.categoryId == id);
    categories.removeWhere((x) => x.id == id);
    _changed();
  }

  // ---------------- Transaksi ----------------

  void _sortTxns() => txns.sort((a, b) => b.date.compareTo(a.date));

  void upsertTxn(Txn t) {
    final i = txns.indexWhere((x) => x.id == t.id);
    if (i >= 0) {
      txns[i] = t;
    } else {
      txns.add(t);
    }
    _sortTxns();
    _changed();
  }

  void deleteTxn(String id) {
    txns.removeWhere((t) => t.id == id);
    _changed();
  }

  List<Txn> txnsIn(DateRange r) => txns.where((t) => r.contains(t.date)).toList();

  int sumOf(TxType type, DateRange r, {String? categoryId, String? walletId}) {
    int s = 0;
    for (final t in txns) {
      if (t.type != type || !r.contains(t.date)) continue;
      if (categoryId != null && t.categoryId != categoryId) continue;
      if (walletId != null && t.walletId != walletId) continue;
      s += t.amount;
    }
    return s;
  }

  /// Total per kategori dalam rentang (urut terbesar).
  List<MapEntry<String, int>> byCategory(TxType type, DateRange r) {
    final m = <String, int>{};
    for (final t in txns) {
      if (t.type != type || !r.contains(t.date)) continue;
      final k = t.categoryId ?? '-';
      m[k] = (m[k] ?? 0) + t.amount;
    }
    final list = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return list;
  }

  // ---------------- Rentang waktu ----------------

  DateRange dayRange(DateTime ref) {
    final s = dateOnly(ref);
    return DateRange(s, DateTime(s.year, s.month, s.day + 1));
  }

  DateRange weekRange(DateTime ref) {
    final d = dateOnly(ref);
    final s = DateTime(d.year, d.month, d.day - (d.weekday - 1));
    return DateRange(s, DateTime(s.year, s.month, s.day + 7));
  }

  DateRange monthRange(DateTime ref) {
    final sd = settings.monthStartDay;
    var s = DateTime(ref.year, ref.month, sd);
    if (dateOnly(ref).isBefore(s)) s = addMonths(s, -1);
    return DateRange(s, addMonths(s, 1));
  }

  DateRange yearRange(DateTime ref) =>
      DateRange(DateTime(ref.year, 1, 1), DateTime(ref.year + 1, 1, 1));

  DateRange rangeFor(Period p, DateTime ref) {
    switch (p) {
      case Period.daily:
        return dayRange(ref);
      case Period.weekly:
        return weekRange(ref);
      case Period.monthly:
        return monthRange(ref);
    }
  }

  // ---------------- Anggaran ----------------

  void upsertBudget(Budget b) {
    final i = budgets.indexWhere((x) => x.id == b.id);
    if (i >= 0) {
      budgets[i] = b;
    } else {
      budgets.add(b);
    }
    _changed();
  }

  void deleteBudget(String id) {
    budgets.removeWhere((b) => b.id == id);
    _changed();
  }

  int budgetSpent(Budget b, [DateTime? ref]) {
    final r = rangeFor(b.period, ref ?? DateTime.now());
    return sumOf(TxType.expense, r, categoryId: b.categoryId);
  }

  /// Anggaran yang sudah >= 80% terpakai.
  List<Budget> get budgetWarnings =>
      budgets.where((b) => b.amount > 0 && budgetSpent(b) >= b.amount * 0.8).toList();

  // ---------------- Target tabungan ----------------

  void upsertGoal(Goal g) {
    final i = goals.indexWhere((x) => x.id == g.id);
    if (i >= 0) {
      goals[i] = g;
    } else {
      goals.add(g);
    }
    _changed();
  }

  void addGoalEntry(Goal g, int amount, String note) {
    g.entries.add(Entry(date: DateTime.now(), amount: amount, note: note));
    _changed();
  }

  void deleteGoal(String id) {
    goals.removeWhere((g) => g.id == id);
    _changed();
  }

  // ---------------- Transaksi rutin ----------------

  DateTime _advance(DateTime d, Freq f) {
    switch (f) {
      case Freq.daily:
        return DateTime(d.year, d.month, d.day + 1, d.hour, d.minute);
      case Freq.weekly:
        return DateTime(d.year, d.month, d.day + 7, d.hour, d.minute);
      case Freq.monthly:
        return addMonths(d, 1);
      case Freq.yearly:
        return addMonths(d, 12);
    }
  }

  /// Mencatat otomatis transaksi rutin yang sudah jatuh tempo.
  int processRecurring({bool save = true}) {
    final today = dateOnly(DateTime.now());
    int added = 0;
    for (final r in recurrings) {
      if (!r.active || !r.auto) continue;
      int guard = 0;
      while (!dateOnly(r.nextDate).isAfter(today) && guard < 400) {
        txns.add(Txn(
          id: newId(),
          type: r.type,
          amount: r.amount,
          categoryId: r.categoryId,
          walletId: r.walletId,
          date: r.nextDate,
          note: r.name,
          tag: 'rec:${r.id}',
        ));
        r.nextDate = _advance(r.nextDate, r.freq);
        added++;
        guard++;
      }
    }
    if (added > 0) {
      _sortTxns();
      if (save) _changed();
    }
    return added;
  }

  void upsertRecurring(Recurring r) {
    final i = recurrings.indexWhere((x) => x.id == r.id);
    if (i >= 0) {
      recurrings[i] = r;
    } else {
      recurrings.add(r);
    }
    processRecurring(save: false);
    _changed();
  }

  void deleteRecurring(String id) {
    recurrings.removeWhere((r) => r.id == id);
    _changed();
  }

  /// Tandai tagihan pengingat sudah dibayar: catat transaksi & majukan jadwal.
  void payRecurring(Recurring r, {int? amount}) {
    txns.add(Txn(
      id: newId(),
      type: r.type,
      amount: amount ?? r.amount,
      categoryId: r.categoryId,
      walletId: r.walletId,
      date: DateTime.now(),
      note: r.name,
      tag: 'rec:${r.id}',
    ));
    r.nextDate = _advance(r.nextDate, r.freq);
    _sortTxns();
    _changed();
  }

  void skipRecurring(Recurring r) {
    r.nextDate = _advance(r.nextDate, r.freq);
    _changed();
  }

  /// Pengingat (non-otomatis) yang jatuh tempo dalam 3 hari ke depan.
  List<Recurring> get dueReminders {
    final limit = dateOnly(DateTime.now()).add(const Duration(days: 3));
    final list = recurrings
        .where((r) => r.active && !r.auto && !dateOnly(r.nextDate).isAfter(limit))
        .toList()
      ..sort((a, b) => a.nextDate.compareTo(b.nextDate));
    return list;
  }

  // ---------------- Utang & piutang ----------------

  void addDebt(Debt d) {
    debts.add(d);
    if (d.walletId != null) {
      final isHutang = d.kind == DebtKind.hutang;
      txns.add(Txn(
        id: newId(),
        type: isHutang ? TxType.income : TxType.expense,
        amount: d.amount,
        categoryId: isHutang ? kDebtCatHutangIn : kDebtCatPiutangOut,
        walletId: d.walletId!,
        date: d.date,
        note: isHutang ? 'Pinjam dari ${d.person}' : 'Dipinjamkan ke ${d.person}',
        tag: 'debt:${d.id}',
      ));
      _sortTxns();
    }
    _changed();
  }

  void updateDebtInfo(Debt d) {
    final i = debts.indexWhere((x) => x.id == d.id);
    if (i >= 0) debts[i] = d;
    _changed();
  }

  void addDebtPayment(Debt d, int amount, {String? walletId, String note = ''}) {
    d.payments.add(Entry(date: DateTime.now(), amount: amount, note: note));
    final wid = walletId ?? d.walletId;
    if (wid != null) {
      final isHutang = d.kind == DebtKind.hutang;
      txns.add(Txn(
        id: newId(),
        type: isHutang ? TxType.expense : TxType.income,
        amount: amount,
        categoryId: isHutang ? kDebtCatHutangPay : kDebtCatPiutangBack,
        walletId: wid,
        date: DateTime.now(),
        note: isHutang ? 'Bayar utang ke ${d.person}' : 'Pelunasan dari ${d.person}',
        tag: 'debt:${d.id}',
      ));
      _sortTxns();
    }
    _changed();
  }

  void deleteDebt(String id, {bool removeTxns = true}) {
    debts.removeWhere((d) => d.id == id);
    if (removeTxns) txns.removeWhere((t) => t.tag == 'debt:$id');
    _changed();
  }

  int get totalHutang => debts
      .where((d) => d.kind == DebtKind.hutang)
      .fold(0, (s, d) => s + d.remaining);
  int get totalPiutang => debts
      .where((d) => d.kind == DebtKind.piutang)
      .fold(0, (s, d) => s + d.remaining);

  List<Debt> get debtsDueSoon {
    final limit = dateOnly(DateTime.now()).add(const Duration(days: 3));
    return debts
        .where((d) => !d.settled && d.dueDate != null && !dateOnly(d.dueDate!).isAfter(limit))
        .toList();
  }

  // ---------------- Patungan ----------------

  void upsertSplit(SplitBill s) {
    final i = splits.indexWhere((x) => x.id == s.id);
    if (i >= 0) {
      splits[i] = s;
    } else {
      splits.add(s);
    }
    splits.sort((a, b) => b.date.compareTo(a.date));
    _changed();
  }

  void toggleSplitPaid(SplitBill s, int index) {
    s.people[index].paid = !s.people[index].paid;
    _changed();
  }

  void deleteSplit(String id) {
    splits.removeWhere((s) => s.id == id);
    _changed();
  }

  // ---------------- Ringkasan harian (uang saku harian) ----------------

  int get todayExpense => sumOf(TxType.expense, dayRange(DateTime.now()));
  int get todayIncome => sumOf(TxType.income, dayRange(DateTime.now()));

  /// Rata-rata pengeluaran harian dalam 30 hari terakhir.
  int get avgDailyExpense30 {
    final now = DateTime.now();
    final r = DateRange(dateOnly(now).subtract(const Duration(days: 29)),
        DateTime(now.year, now.month, now.day + 1));
    return (sumOf(TxType.expense, r) / 30).round();
  }

  /// Saldo cukup untuk berapa hari lagi dengan pola pengeluaran saat ini.
  int? get daysOfRunway {
    final avg = avgDailyExpense30;
    if (avg <= 0) return null;
    final bal = totalBalance;
    if (bal <= 0) return 0;
    return bal ~/ avg;
  }

  void refresh() => notifyListeners();
}
