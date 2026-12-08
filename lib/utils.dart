import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Palet warna CuanKu (tema keuangan: hijau zamrud + emas).
class AppColors {
  static const primary = Color(0xFF0E8F6E);
  static const primaryDark = Color(0xFF0A5C4A);
  static const primarySoft = Color(0xFFE3F4EE);
  static const gold = Color(0xFFF2B33D);
  static const goldSoft = Color(0xFFFFF4DC);
  static const bg = Color(0xFFF4F7F5);
  static const card = Colors.white;
  static const text = Color(0xFF15261F);
  static const muted = Color(0xFF7A8B85);
  static const line = Color(0xFFE6ECE9);
  static const income = Color(0xFF16A34A);
  static const expense = Color(0xFFE5484D);
  static const transfer = Color(0xFF3B82F6);

  static const headerGradient = LinearGradient(
    colors: [Color(0xFF0B6B54), Color(0xFF13A07B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Pilihan warna untuk kategori / dompet / target.
  static const palette = <int>[
    0xFF0E8F6E, 0xFF16A34A, 0xFF65A30D, 0xFFF2B33D, 0xFFF59E0B,
    0xFFEA580C, 0xFFE5484D, 0xFFDB2777, 0xFFC026D3, 0xFF9333EA,
    0xFF6366F1, 0xFF3B82F6, 0xFF0284C7, 0xFF0891B2, 0xFF0D9488,
    0xFF78716C, 0xFF475569, 0xFF8B5E34,
  ];
}

/// Peta ikon (disimpan sebagai string agar bisa masuk JSON).
const Map<String, IconData> kIcons = {
  'restaurant': Icons.restaurant,
  'fastfood': Icons.fastfood,
  'cafe': Icons.local_cafe,
  'coffee': Icons.coffee,
  'grocery': Icons.local_grocery_store,
  'bus': Icons.directions_bus,
  'gas': Icons.local_gas_station,
  'motor': Icons.two_wheeler,
  'taxi': Icons.local_taxi,
  'parking': Icons.local_parking,
  'build': Icons.build,
  'home': Icons.home,
  'bolt': Icons.bolt,
  'water': Icons.water_drop,
  'school': Icons.school,
  'book': Icons.menu_book,
  'print': Icons.print,
  'phone': Icons.phone_android,
  'wifi': Icons.wifi,
  'bag': Icons.shopping_bag,
  'cloth': Icons.checkroom,
  'spa': Icons.spa,
  'movie': Icons.movie,
  'game': Icons.sports_esports,
  'subs': Icons.subscriptions,
  'party': Icons.celebration,
  'hospital': Icons.local_hospital,
  'medicine': Icons.medication,
  'fitness': Icons.fitness_center,
  'charity': Icons.volunteer_activism,
  'gift': Icons.card_giftcard,
  'love': Icons.favorite,
  'pets': Icons.pets,
  'child': Icons.child_care,
  'family': Icons.family_restroom,
  'flight': Icons.flight,
  'receipt': Icons.receipt_long,
  'security': Icons.security,
  'card': Icons.credit_card,
  'savings': Icons.savings,
  'clean': Icons.cleaning_services,
  'cut': Icons.content_cut,
  'laundry': Icons.local_laundry_service,
  'laptop': Icons.laptop,
  'more': Icons.more_horiz,
  'payments': Icons.payments,
  'work': Icons.work,
  'trophy': Icons.emoji_events,
  'trend': Icons.trending_up,
  'redeem': Icons.redeem,
  'store': Icons.storefront,
  'sell': Icons.sell,
  'bank': Icons.account_balance,
  'wallet': Icons.account_balance_wallet,
  'money': Icons.attach_money,
  'people': Icons.people,
  'undo': Icons.undo,
  'cake': Icons.cake,
  'music': Icons.music_note,
  'computer': Icons.computer,
  'quote': Icons.request_quote,
  'star': Icons.star,
  'smartphone': Icons.smartphone,
  'car': Icons.directions_car,
  'train': Icons.train,
};

IconData iconOf(String key) => kIcons[key] ?? Icons.category;

/// Format angka ke Rupiah: 12500 -> "Rp 12.500".
String rp(num value, {bool sign = false}) {
  final v = value.round();
  final neg = v < 0;
  final s = _group(v.abs());
  final prefix = neg ? '-' : (sign && v > 0 ? '+' : '');
  return '${prefix}Rp $s';
}

String _group(int v) {
  final s = v.toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    final fromEnd = s.length - i;
    buf.write(s[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buf.write('.');
  }
  return buf.toString();
}

String groupNumber(int v) => _group(v);

/// Format ringkas untuk grafik: 1.250.000 -> "1,3 jt".
String rpShort(num value) {
  final v = value.abs().toDouble();
  final neg = value < 0 ? '-' : '';
  if (v >= 1e9) return '$neg${_dec(v / 1e9)} M';
  if (v >= 1e6) return '$neg${_dec(v / 1e6)} jt';
  if (v >= 1e3) return '$neg${_dec(v / 1e3)} rb';
  return '$neg${v.round()}';
}

String _dec(double v) {
  final r = (v * 10).round() / 10;
  if (r == r.roundToDouble()) return r.round().toString();
  return r.toStringAsFixed(1).replaceAll('.', ',');
}

int parseAmount(String s) {
  final digits = s.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return 0;
  return int.tryParse(digits) ?? 0;
}

/// Pemisah ribuan otomatis saat mengetik angka.
class ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    final trimmed = digits.length > 13 ? digits.substring(0, 13) : digits;
    final n = int.parse(trimmed);
    final text = _group(n);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

// ---------------- Tanggal (Bahasa Indonesia) ----------------

const kMonths = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
];
const kMonthsShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
];
const kDays = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const kDaysShort = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String fmtDate(DateTime d) => '${d.day} ${kMonths[d.month - 1]} ${d.year}';
String fmtDateShort(DateTime d) => '${d.day} ${kMonthsShort[d.month - 1]} ${d.year}';
String fmtDayLong(DateTime d) =>
    '${kDays[d.weekday - 1]}, ${d.day} ${kMonths[d.month - 1]} ${d.year}';
String fmtTime(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
String fmtMonthYear(DateTime d) => '${kMonths[d.month - 1]} ${d.year}';

String relativeDay(DateTime d) {
  final today = dateOnly(DateTime.now());
  final diff = dateOnly(d).difference(today).inDays;
  if (diff == 0) return 'Hari ini';
  if (diff == -1) return 'Kemarin';
  if (diff == 1) return 'Besok';
  return fmtDayLong(d);
}

/// Tambah bulan dengan aman (31 Jan + 1 bulan = 28/29 Feb).
DateTime addMonths(DateTime d, int months) {
  final y = d.year + ((d.month - 1 + months) ~/ 12);
  final m = (d.month - 1 + months) % 12 + 1;
  final lastDay = DateTime(y, m + 1, 0).day;
  return DateTime(y, m, min(d.day, lastDay), d.hour, d.minute);
}

String greeting() {
  final h = DateTime.now().hour;
  if (h < 11) return 'Selamat pagi';
  if (h < 15) return 'Selamat siang';
  if (h < 18) return 'Selamat sore';
  return 'Selamat malam';
}

String newId() {
  final r = Random();
  return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${r.nextInt(1 << 30).toRadixString(36)}';
}

String csvCell(String s) {
  if (s.contains(',') || s.contains('"') || s.contains('\n')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}
