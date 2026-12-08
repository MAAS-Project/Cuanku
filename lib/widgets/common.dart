import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../screens/add_transaction_screen.dart';
import '../store.dart';
import '../utils.dart';

InputDecoration inputDeco(String label, {String? hint, Widget? prefix, IconData? icon, String? prefixText}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixText: prefixText,
    prefix: prefix,
    prefixIcon: icon == null ? null : Icon(icon, color: AppColors.muted),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.line),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
    ),
  );
}

/// Kolom input nominal Rupiah dengan pemisah ribuan otomatis.
class AmountField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool autofocus;
  final bool big;
  const AmountField({super.key, required this.controller, this.label = 'Jumlah', this.autofocus = false, this.big = false});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: TextInputType.number,
      inputFormatters: [ThousandsFormatter()],
      style: TextStyle(
        fontSize: big ? 26.0 : 16.0,
        fontWeight: big ? FontWeight.w800 : FontWeight.w600,
        color: AppColors.text,
      ),
      decoration: inputDeco(label, prefixText: 'Rp '),
      validator: (v) => parseAmount(v ?? '') <= 0 ? 'Masukkan jumlah' : null,
    );
  }
}

class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final Color color;
  final Gradient? gradient;
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.only(bottom: 12),
    this.onTap,
    this.color = AppColors.card,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: gradient == null ? color : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A5C4A).withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class CatAvatar extends StatelessWidget {
  final String icon;
  final int color;
  final double size;
  const CatAvatar({super.key, required this.icon, required this.color, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final c = Color(color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(iconOf(icon), color: c, size: size * 0.5),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionTitle(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.text)),
          ),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              child: Text(action!,
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle = '', this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
            child: Icon(icon, size: 40, color: AppColors.primary),
          ),
          const SizedBox(height: 14),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
          ],
          if (actionLabel != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(onPressed: onAction, icon: const Icon(Icons.add), label: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class ProgressLine extends StatelessWidget {
  final double value;
  final Color color;
  final double height;
  const ProgressLine({super.key, required this.value, required this.color, this.height = 8});

  @override
  Widget build(BuildContext context) {
    final v = value.isNaN ? 0.0 : (value < 0 ? 0.0 : (value > 1 ? 1.0 : value));
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Container(color: color.withValues(alpha: 0.14)),
            FractionallySizedBox(
              widthFactor: v,
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color budgetColor(double ratio) {
  if (ratio >= 1) return AppColors.expense;
  if (ratio >= 0.8) return const Color(0xFFF59E0B);
  return AppColors.primary;
}

/// Baris transaksi.
class TxnTile extends StatelessWidget {
  final Txn txn;
  final bool showDate;
  const TxnTile({super.key, required this.txn, this.showDate = false});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final t = txn;
    final cat = store.category(t.categoryId);
    final w = store.wallet(t.walletId);
    final to = store.wallet(t.toWalletId);
    final hide = store.settings.hideBalance;

    String title;
    String icon;
    int color;
    Color amountColor;
    String amountText;
    if (t.type == TxType.transfer) {
      title = 'Transfer';
      icon = 'undo';
      color = AppColors.transfer.toARGB32();
      amountColor = AppColors.transfer;
      amountText = rp(t.amount);
    } else {
      title = cat?.name ?? 'Tanpa kategori';
      icon = cat?.icon ?? 'more';
      color = cat?.color ?? 0xFF78716C;
      final inc = t.type == TxType.income;
      amountColor = inc ? AppColors.income : AppColors.expense;
      amountText = '${inc ? '+' : '-'}${rp(t.amount)}';
    }
    if (hide) amountText = 'Rp •••••';

    final sub = <String>[];
    if (t.type == TxType.transfer) {
      sub.add('${w?.name ?? '-'} → ${to?.name ?? '-'}');
    } else {
      sub.add(w?.name ?? '-');
    }
    if (showDate) sub.add(fmtDateShort(t.date));
    sub.add(fmtTime(t.date));

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => AddTransactionScreen(existing: t)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            CatAvatar(icon: icon, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.note.isNotEmpty ? t.note : title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
                  const SizedBox(height: 2),
                  Text(
                    t.note.isNotEmpty ? '$title • ${sub.join(' • ')}' : sub.join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(amountText, style: TextStyle(fontWeight: FontWeight.w800, color: amountColor)),
          ],
        ),
      ),
    );
  }
}

// ---------------- Grafik ----------------

class DonutSlice {
  final double value;
  final Color color;
  const DonutSlice(this.value, this.color);
}

class DonutChart extends StatelessWidget {
  final List<DonutSlice> slices;
  final double size;
  final Widget? center;
  const DonutChart({super.key, required this.slices, this.size = 180, this.center});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DonutPainter(slices),
        child: Center(child: center),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<DonutSlice> slices;
  _DonutPainter(this.slices);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.14;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final total = slices.fold<double>(0, (s, e) => s + e.value);
    final bg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.line;
    canvas.drawArc(rect, 0, math.pi * 2, false, bg);
    if (total <= 0) return;
    double start = -math.pi / 2;
    const gap = 0.025;
    for (final s in slices) {
      final sweep = (s.value / total) * math.pi * 2;
      if (sweep <= 0) continue;
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt
        ..color = s.color;
      final drawSweep = slices.length > 1 && sweep > gap * 2 ? sweep - gap : sweep;
      canvas.drawArc(rect, start, drawSweep, false, p);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => true;
}

/// Grafik batang sederhana (bisa dua seri: pemasukan & pengeluaran).
class BarChart extends StatelessWidget {
  final List<String> labels;
  final List<double> a; // pengeluaran
  final List<double>? b; // pemasukan
  final Color colorA;
  final Color colorB;
  final double height;
  const BarChart({
    super.key,
    required this.labels,
    required this.a,
    this.b,
    this.colorA = AppColors.expense,
    this.colorB = AppColors.income,
    this.height = 180,
  });

  @override
  Widget build(BuildContext context) {
    double maxV = 0;
    for (final v in a) {
      maxV = math.max(maxV, v);
    }
    if (b != null) {
      for (final v in b!) {
        maxV = math.max(maxV, v);
      }
    }
    if (maxV <= 0) maxV = 1;
    final n = labels.length;
    final showEvery = n > 16 ? (n / 8).ceil() : 1;
    return SizedBox(
      height: height + 34,
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text('maks ${rpShort(maxV)}', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(n, (i) {
                final va = a[i] / maxV;
                final vb = b == null ? 0.0 : b![i] / maxV;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: n > 20 ? 1.0 : 3.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (b != null)
                          Expanded(child: _bar(vb, colorB)),
                        if (b != null) const SizedBox(width: 1),
                        Expanded(child: _bar(va, colorA)),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: List.generate(n, (i) {
              return Expanded(
                child: Text(
                  i % showEvery == 0 ? labels[i] : '',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: const TextStyle(fontSize: 10, color: AppColors.muted),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _bar(double v, Color c) {
    return LayoutBuilder(builder: (context, cons) {
      final h = math.max(v * cons.maxHeight, v > 0 ? 3.0 : 0.0);
      return Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          height: h,
          decoration: BoxDecoration(
            color: c,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ),
      );
    });
  }
}

// ---------------- Dialog & pemilih ----------------

Future<bool> confirm(BuildContext context, String title, String message,
    {String yes = 'Hapus', bool danger = true}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: danger ? AppColors.expense : AppColors.primary),
          onPressed: () => Navigator.pop(c, true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return r == true;
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
}

Future<String?> pickWallet(BuildContext context, {String? exclude, String title = 'Pilih dompet'}) {
  final store = context.read<AppStore>();
  final list = store.activeWallets.where((w) => w.id != exclude).toList();
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (c) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (list.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Belum ada dompet. Tambahkan dulu di menu Dompet.'),
            ),
          for (final w in list)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CatAvatar(icon: w.icon, color: w.color),
              title: Text(w.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              trailing: Text(rp(store.balanceOf(w.id)), style: const TextStyle(color: AppColors.muted)),
              onTap: () => Navigator.pop(c, w.id),
            ),
        ],
      ),
    ),
  );
}

Future<String?> pickCategory(BuildContext context, TxType type, {bool allowAll = false}) {
  final store = context.read<AppStore>();
  final list = store.categoriesOf(type);
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (c) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.92,
      builder: (c2, scroll) => _CategoryGrid(
        list: list,
        scroll: scroll,
        allowAll: allowAll,
        onPick: (id) => Navigator.pop(c, id),
      ),
    ),
  );
}

class _CategoryGrid extends StatefulWidget {
  final List<Category> list;
  final ScrollController scroll;
  final bool allowAll;
  final ValueChanged<String> onPick;
  const _CategoryGrid({required this.list, required this.scroll, required this.allowAll, required this.onPick});

  @override
  State<_CategoryGrid> createState() => _CategoryGridState();
}

class _CategoryGridState extends State<_CategoryGrid> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final items = widget.list.where((c) => c.name.toLowerCase().contains(q.toLowerCase())).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            decoration: inputDeco('Cari kategori', icon: Icons.search),
            onChanged: (v) => setState(() => q = v),
          ),
        ),
        Expanded(
          child: GridView.builder(
            controller: widget.scroll,
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 0.78,
            ),
            itemCount: items.length + (widget.allowAll ? 1 : 0),
            itemBuilder: (c, i) {
              if (widget.allowAll && i == 0) {
                return _gridItem('Semua Pengeluaran', 'wallet', AppColors.primary.toARGB32(), () => widget.onPick('__all__'));
              }
              final cat = items[i - (widget.allowAll ? 1 : 0)];
              return _gridItem(cat.name, cat.icon, cat.color, () => widget.onPick(cat.id));
            },
          ),
        ),
      ],
    );
  }

  Widget _gridItem(String name, String icon, int color, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CatAvatar(icon: icon, color: color, size: 48),
          const SizedBox(height: 6),
          Text(name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Pemilih ikon & warna (untuk kategori, dompet, target).
class IconColorPicker extends StatelessWidget {
  final String icon;
  final int color;
  final ValueChanged<String> onIcon;
  final ValueChanged<int> onColor;
  const IconColorPicker({super.key, required this.icon, required this.color, required this.onIcon, required this.onColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Warna', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final c in AppColors.palette)
              GestureDetector(
                onTap: () => onColor(c),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Color(c),
                    shape: BoxShape.circle,
                    border: Border.all(color: c == color ? AppColors.text : Colors.white, width: 3),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Ikon', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final k in kIcons.keys)
              GestureDetector(
                onTap: () => onIcon(k),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: k == icon ? Color(color) : Color(color).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(kIcons[k], color: k == icon ? Colors.white : Color(color), size: 22),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// AppBar seragam.
PreferredSizeWidget simpleAppBar(String title, {List<Widget>? actions}) {
  return AppBar(
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
    backgroundColor: AppColors.bg,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    foregroundColor: AppColors.text,
    actions: actions,
    systemOverlayStyle: SystemUiOverlayStyle.dark,
  );
}

Future<DateTime?> pickDate(BuildContext context, DateTime initial) {
  return showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
  );
}
