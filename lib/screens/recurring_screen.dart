import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets/common.dart';

class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final list = [...store.recurrings]..sort((a, b) => a.nextDate.compareTo(b.nextDate));
    int monthlyOut = 0, monthlyIn = 0;
    for (final r in list.where((r) => r.active)) {
      final factor = r.freq == Freq.daily
          ? 30
          : r.freq == Freq.weekly
              ? 4
              : r.freq == Freq.monthly
                  ? 1
                  : 0;
      final v = r.freq == Freq.yearly ? (r.amount / 12).round() : r.amount * factor;
      if (r.type == TxType.expense) {
        monthlyOut += v;
      } else {
        monthlyIn += v;
      }
    }
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar('Transaksi Rutin & Tagihan'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecurringEditor())),
        icon: const Icon(Icons.add),
        label: const Text('Rutin'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          SoftCard(
            gradient: AppColors.headerGradient,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Perkiraan per bulan', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Masuk rutin', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    Text(rp(monthlyIn), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
                  ]),
                ),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Keluar rutin', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    Text(rp(monthlyOut), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
                  ]),
                ),
              ]),
              const SizedBox(height: 10),
              const Text(
                'Mode "Otomatis" langsung mencatat transaksi saat jatuh tempo (cocok untuk uang saku harian). '
                'Mode "Pengingat" hanya mengingatkan di Beranda sampai kamu tekan Bayar.',
                style: TextStyle(color: Colors.white, fontSize: 12, height: 1.4),
              ),
            ]),
          ),
          if (list.isEmpty)
            EmptyState(
              icon: Icons.event_repeat,
              title: 'Belum ada transaksi rutin',
              subtitle: 'Contoh: Uang saku Rp 30.000 setiap hari, bayar kos setiap tanggal 1, langganan Spotify.',
              actionLabel: 'Tambah',
              onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecurringEditor())),
            ),
          for (final r in list) _tile(context, store, r),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, AppStore store, Recurring r) {
    final cat = store.category(r.categoryId);
    final w = store.wallet(r.walletId);
    final inc = r.type == TxType.income;
    return Opacity(
      opacity: r.active ? 1.0 : 0.5,
      child: SoftCard(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecurringEditor(existing: r))),
        child: Row(children: [
          CatAvatar(icon: cat?.icon ?? 'receipt', color: cat?.color ?? 0xFF6366F1),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.name, style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text('${freqLabel(r.freq)} • ${w?.name ?? '-'}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 4),
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: (r.auto ? AppColors.primary : const Color(0xFFF59E0B)).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(r.auto ? 'Otomatis' : 'Pengingat',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: r.auto ? AppColors.primary : const Color(0xFFB45309))),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('Berikutnya: ${relativeDay(r.nextDate)}',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                ),
              ]),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${inc ? '+' : '-'}${rp(r.amount)}',
                style: TextStyle(fontWeight: FontWeight.w800, color: inc ? AppColors.income : AppColors.expense)),
            Switch(
              value: r.active,
              activeTrackColor: AppColors.primary,
              onChanged: (v) {
                r.active = v;
                store.upsertRecurring(r);
              },
            ),
          ]),
        ]),
      ),
    );
  }
}

class RecurringEditor extends StatefulWidget {
  final Recurring? existing;
  const RecurringEditor({super.key, this.existing});

  @override
  State<RecurringEditor> createState() => _RecurringEditorState();
}

class _RecurringEditorState extends State<RecurringEditor> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _amount = TextEditingController();
  TxType _type = TxType.expense;
  String? _catId;
  String? _walletId;
  Freq _freq = Freq.monthly;
  DateTime _next = DateTime.now();
  bool _auto = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final store = context.read<AppStore>();
    if (e != null) {
      _name.text = e.name;
      _amount.text = groupNumber(e.amount);
      _type = e.type;
      _catId = e.categoryId;
      _walletId = e.walletId;
      _freq = e.freq;
      _next = e.nextDate;
      _auto = e.auto;
    } else {
      final ws = store.activeWallets;
      if (ws.isNotEmpty) _walletId = ws.first.id;
      _next = DateTime(_next.year, _next.month, _next.day, 7, 0);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_catId == null || _walletId == null) {
      toast(context, 'Lengkapi kategori dan dompet');
      return;
    }
    final store = context.read<AppStore>();
    final e = widget.existing;
    final r = Recurring(
      id: e?.id ?? newId(),
      name: _name.text.trim(),
      type: _type,
      amount: parseAmount(_amount.text),
      categoryId: _catId!,
      walletId: _walletId!,
      freq: _freq,
      nextDate: _next,
      auto: _auto,
      active: e?.active ?? true,
    );
    store.upsertRecurring(r);
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await confirm(context, 'Hapus transaksi rutin?',
        'Jadwal ini dihapus. Transaksi yang sudah tercatat sebelumnya tetap ada.');
    if (!ok || !mounted) return;
    context.read<AppStore>().deleteRecurring(widget.existing!.id);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final cat = store.category(_catId);
    final w = store.wallet(_walletId);
    final isEdit = widget.existing != null;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar(isEdit ? 'Ubah Rutin' : 'Transaksi Rutin Baru', actions: [
        if (isEdit) IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline, color: AppColors.expense)),
      ]),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<TxType>(
              segments: const [
                ButtonSegment(value: TxType.expense, label: Text('Pengeluaran')),
                ButtonSegment(value: TxType.income, label: Text('Pemasukan')),
              ],
              selected: {_type},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() {
                if (s.first != _type) _catId = null;
                _type = s.first;
              }),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: inputDeco('Nama', hint: _type == TxType.income ? 'cth: Uang saku harian' : 'cth: Bayar kos'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Isi nama' : null,
            ),
            const SizedBox(height: 12),
            AmountField(controller: _amount),
            const SizedBox(height: 12),
            SoftCard(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 10),
              onTap: () async {
                final id = await pickCategory(context, _type);
                if (id != null) setState(() => _catId = id);
              },
              child: Row(children: [
                CatAvatar(icon: cat?.icon ?? 'more', color: cat?.color ?? 0xFF7A8B85),
                const SizedBox(width: 12),
                Expanded(child: Text(cat?.name ?? 'Pilih kategori', style: const TextStyle(fontWeight: FontWeight.w700))),
                const Icon(Icons.chevron_right),
              ]),
            ),
            SoftCard(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 10),
              onTap: () async {
                final id = await pickWallet(context);
                if (id != null) setState(() => _walletId = id);
              },
              child: Row(children: [
                CatAvatar(icon: w?.icon ?? 'wallet', color: w?.color ?? 0xFF7A8B85),
                const SizedBox(width: 12),
                Expanded(child: Text(w?.name ?? 'Pilih dompet', style: const TextStyle(fontWeight: FontWeight.w700))),
                const Icon(Icons.chevron_right),
              ]),
            ),
            const SizedBox(height: 4),
            const Text('Frekuensi', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final f in Freq.values)
                ChoiceChip(
                  label: Text(freqLabel(f)),
                  selected: _freq == f,
                  showCheckmark: false,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(color: _freq == f ? Colors.white : AppColors.text),
                  onSelected: (_) => setState(() => _freq = f),
                ),
            ]),
            const SizedBox(height: 12),
            SoftCard(
              padding: const EdgeInsets.all(14),
              onTap: () async {
                final d = await pickDate(context, _next);
                if (d != null) setState(() => _next = DateTime(d.year, d.month, d.day, _next.hour, _next.minute));
              },
              child: Row(children: [
                const Icon(Icons.event, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(child: Text('${isEdit ? 'Jatuh tempo berikutnya' : 'Mulai'}: ${fmtDate(_next)}')),
                const Icon(Icons.chevron_right),
              ]),
            ),
            SoftCard(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: SwitchListTile(
                value: _auto,
                activeTrackColor: AppColors.primary,
                onChanged: (v) => setState(() => _auto = v),
                title: const Text('Catat otomatis', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(_auto
                    ? 'Transaksi langsung tercatat setiap jatuh tempo.'
                    : 'Hanya muncul sebagai pengingat di Beranda.'),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              onPressed: _save,
              child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}
