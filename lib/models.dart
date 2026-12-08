// Model data CuanKu. Semua nominal disimpan dalam Rupiah (int).

enum TxType { expense, income, transfer }

TxType txTypeFrom(String s) =>
    TxType.values.firstWhere((e) => e.name == s, orElse: () => TxType.expense);

enum Period { daily, weekly, monthly }

Period periodFrom(String s) =>
    Period.values.firstWhere((e) => e.name == s, orElse: () => Period.monthly);

String periodLabel(Period p) {
  switch (p) {
    case Period.daily:
      return 'Harian';
    case Period.weekly:
      return 'Mingguan';
    case Period.monthly:
      return 'Bulanan';
  }
}

int _i(dynamic v) => v is int ? v : (v is num ? v.round() : int.tryParse('$v') ?? 0);
DateTime _d(dynamic v) => DateTime.tryParse('$v') ?? DateTime.now();
int _clampDay(int v) => v < 1 ? 1 : (v > 28 ? 28 : v);
DateTime? _dn(dynamic v) => v == null ? null : DateTime.tryParse('$v');

class Wallet {
  String id;
  String name;
  String icon;
  int color;
  int initialBalance;
  bool archived;

  Wallet({
    required this.id,
    required this.name,
    this.icon = 'wallet',
    this.color = 0xFF0E8F6E,
    this.initialBalance = 0,
    this.archived = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': icon,
        'color': color,
        'initialBalance': initialBalance,
        'archived': archived,
      };

  factory Wallet.fromJson(Map<String, dynamic> j) => Wallet(
        id: j['id'],
        name: j['name'] ?? '',
        icon: j['icon'] ?? 'wallet',
        color: _i(j['color']),
        initialBalance: _i(j['initialBalance']),
        archived: j['archived'] == true,
      );
}

class Category {
  String id;
  String name;
  TxType type; // expense / income
  String icon;
  int color;

  Category({
    required this.id,
    required this.name,
    required this.type,
    this.icon = 'more',
    this.color = 0xFF78716C,
  });

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'type': type.name, 'icon': icon, 'color': color};

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: j['id'],
        name: j['name'] ?? '',
        type: txTypeFrom(j['type'] ?? 'expense'),
        icon: j['icon'] ?? 'more',
        color: _i(j['color']),
      );
}

class Txn {
  String id;
  TxType type;
  int amount;
  String? categoryId;
  String walletId;
  String? toWalletId; // untuk transfer
  DateTime date;
  String note;
  String? tag; // asal transaksi: recurring / debt / dll.

  Txn({
    required this.id,
    required this.type,
    required this.amount,
    this.categoryId,
    required this.walletId,
    this.toWalletId,
    required this.date,
    this.note = '',
    this.tag,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'amount': amount,
        'categoryId': categoryId,
        'walletId': walletId,
        'toWalletId': toWalletId,
        'date': date.toIso8601String(),
        'note': note,
        'tag': tag,
      };

  factory Txn.fromJson(Map<String, dynamic> j) => Txn(
        id: j['id'],
        type: txTypeFrom(j['type'] ?? 'expense'),
        amount: _i(j['amount']),
        categoryId: j['categoryId'],
        walletId: j['walletId'] ?? '',
        toWalletId: j['toWalletId'],
        date: _d(j['date']),
        note: j['note'] ?? '',
        tag: j['tag'],
      );
}

class Budget {
  String id;
  String? categoryId; // null = semua pengeluaran
  int amount;
  Period period;

  Budget({required this.id, this.categoryId, required this.amount, this.period = Period.monthly});

  Map<String, dynamic> toJson() =>
      {'id': id, 'categoryId': categoryId, 'amount': amount, 'period': period.name};

  factory Budget.fromJson(Map<String, dynamic> j) => Budget(
        id: j['id'],
        categoryId: j['categoryId'],
        amount: _i(j['amount']),
        period: periodFrom(j['period'] ?? 'monthly'),
      );
}

class Entry {
  DateTime date;
  int amount; // positif = tambah, negatif = ambil
  String note;
  Entry({required this.date, required this.amount, this.note = ''});

  Map<String, dynamic> toJson() =>
      {'date': date.toIso8601String(), 'amount': amount, 'note': note};
  factory Entry.fromJson(Map<String, dynamic> j) =>
      Entry(date: _d(j['date']), amount: _i(j['amount']), note: j['note'] ?? '');
}

class Goal {
  String id;
  String name;
  int target;
  String icon;
  int color;
  DateTime? deadline;
  List<Entry> entries;
  DateTime createdAt;

  Goal({
    required this.id,
    required this.name,
    required this.target,
    this.icon = 'savings',
    this.color = 0xFFF2B33D,
    this.deadline,
    List<Entry>? entries,
    DateTime? createdAt,
  })  : entries = entries ?? [],
        createdAt = createdAt ?? DateTime.now();

  int get saved => entries.fold(0, (s, e) => s + e.amount);
  double get progress {
    if (target <= 0) return 0.0;
    final p = saved / target;
    return p < 0 ? 0.0 : (p > 1 ? 1.0 : p);
  }
  bool get done => saved >= target && target > 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'target': target,
        'icon': icon,
        'color': color,
        'deadline': deadline?.toIso8601String(),
        'entries': entries.map((e) => e.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory Goal.fromJson(Map<String, dynamic> j) => Goal(
        id: j['id'],
        name: j['name'] ?? '',
        target: _i(j['target']),
        icon: j['icon'] ?? 'savings',
        color: _i(j['color']),
        deadline: _dn(j['deadline']),
        entries: ((j['entries'] as List?) ?? [])
            .map((e) => Entry.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        createdAt: _d(j['createdAt']),
      );
}

enum Freq { daily, weekly, monthly, yearly }

Freq freqFrom(String s) =>
    Freq.values.firstWhere((e) => e.name == s, orElse: () => Freq.monthly);

String freqLabel(Freq f) {
  switch (f) {
    case Freq.daily:
      return 'Setiap hari';
    case Freq.weekly:
      return 'Setiap minggu';
    case Freq.monthly:
      return 'Setiap bulan';
    case Freq.yearly:
      return 'Setiap tahun';
  }
}

class Recurring {
  String id;
  String name;
  TxType type; // expense / income
  int amount;
  String categoryId;
  String walletId;
  Freq freq;
  DateTime nextDate;
  bool auto; // true: dicatat otomatis, false: hanya pengingat
  bool active;

  Recurring({
    required this.id,
    required this.name,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.walletId,
    this.freq = Freq.monthly,
    required this.nextDate,
    this.auto = false,
    this.active = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'amount': amount,
        'categoryId': categoryId,
        'walletId': walletId,
        'freq': freq.name,
        'nextDate': nextDate.toIso8601String(),
        'auto': auto,
        'active': active,
      };

  factory Recurring.fromJson(Map<String, dynamic> j) => Recurring(
        id: j['id'],
        name: j['name'] ?? '',
        type: txTypeFrom(j['type'] ?? 'expense'),
        amount: _i(j['amount']),
        categoryId: j['categoryId'] ?? '',
        walletId: j['walletId'] ?? '',
        freq: freqFrom(j['freq'] ?? 'monthly'),
        nextDate: _d(j['nextDate']),
        auto: j['auto'] == true,
        active: j['active'] != false,
      );
}

enum DebtKind { hutang, piutang } // hutang: saya berutang; piutang: orang berutang ke saya

class Debt {
  String id;
  DebtKind kind;
  String person;
  int amount;
  DateTime date;
  DateTime? dueDate;
  String note;
  String? walletId; // jika diisi, uang ikut tercatat di dompet
  List<Entry> payments;

  Debt({
    required this.id,
    required this.kind,
    required this.person,
    required this.amount,
    required this.date,
    this.dueDate,
    this.note = '',
    this.walletId,
    List<Entry>? payments,
  }) : payments = payments ?? [];

  int get paid => payments.fold(0, (s, e) => s + e.amount);
  int get remaining {
    final r = amount - paid;
    return r < 0 ? 0 : r;
  }
  bool get settled => paid >= amount;

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'person': person,
        'amount': amount,
        'date': date.toIso8601String(),
        'dueDate': dueDate?.toIso8601String(),
        'note': note,
        'walletId': walletId,
        'payments': payments.map((e) => e.toJson()).toList(),
      };

  factory Debt.fromJson(Map<String, dynamic> j) => Debt(
        id: j['id'],
        kind: j['kind'] == 'piutang' ? DebtKind.piutang : DebtKind.hutang,
        person: j['person'] ?? '',
        amount: _i(j['amount']),
        date: _d(j['date']),
        dueDate: _dn(j['dueDate']),
        note: j['note'] ?? '',
        walletId: j['walletId'],
        payments: ((j['payments'] as List?) ?? [])
            .map((e) => Entry.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

class Participant {
  String name;
  int share;
  bool paid;
  Participant({required this.name, required this.share, this.paid = false});

  Map<String, dynamic> toJson() => {'name': name, 'share': share, 'paid': paid};
  factory Participant.fromJson(Map<String, dynamic> j) =>
      Participant(name: j['name'] ?? '', share: _i(j['share']), paid: j['paid'] == true);
}

class SplitBill {
  String id;
  String title;
  DateTime date;
  int total;
  List<Participant> people;
  String note;

  SplitBill({
    required this.id,
    required this.title,
    required this.date,
    required this.total,
    required this.people,
    this.note = '',
  });

  int get collected => people.where((p) => p.paid).fold(0, (s, p) => s + p.share);
  bool get done => people.every((p) => p.paid);

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': date.toIso8601String(),
        'total': total,
        'people': people.map((e) => e.toJson()).toList(),
        'note': note,
      };

  factory SplitBill.fromJson(Map<String, dynamic> j) => SplitBill(
        id: j['id'],
        title: j['title'] ?? '',
        date: _d(j['date']),
        total: _i(j['total']),
        people: ((j['people'] as List?) ?? [])
            .map((e) => Participant.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        note: j['note'] ?? '',
      );
}

class Settings {
  String userName;
  String? pinHash;
  int monthStartDay;
  bool hideBalance;
  bool onboarded;
  int dailyLimit; // batas jajan harian (0 = tidak aktif)

  Settings({
    this.userName = '',
    this.pinHash,
    this.monthStartDay = 1,
    this.hideBalance = false,
    this.onboarded = false,
    this.dailyLimit = 0,
  });

  Map<String, dynamic> toJson() => {
        'userName': userName,
        'pinHash': pinHash,
        'monthStartDay': monthStartDay,
        'hideBalance': hideBalance,
        'onboarded': onboarded,
        'dailyLimit': dailyLimit,
      };

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
        userName: j['userName'] ?? '',
        pinHash: j['pinHash'],
        monthStartDay: _clampDay(_i(j['monthStartDay'] ?? 1)),
        hideBalance: j['hideBalance'] == true,
        onboarded: j['onboarded'] == true,
        dailyLimit: _i(j['dailyLimit'] ?? 0),
      );
}
