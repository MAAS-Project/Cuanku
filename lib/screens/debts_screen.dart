import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets/common.dart';

class DebtsScreen extends StatefulWidget {
  const DebtsScreen({super.key});

  @override
  State<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends State<DebtsScreen> {
  DebtKind _kind = DebtKind.hutang;
  bool _showSettled = false;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final all = store.debts.where((d) => d.kind == _kind).toList()
      ..sort((a, b) {
        if (a.settled != b.settled) return a.settled ? 1 : -1;
        final ad = a.dueDate ?? DateTime(2100);
        final bd = b.dueDate ?? DateTime(2100);
        return ad.compareTo(bd);
      });
    final list = all.where((d) => _showSettled || !d.settled).toList();
    final settledCount = all.where((d) => d.settled).length;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar('Utang & Piutang'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DebtEditor(kind: _kind))),
        icon: const Icon(Icons.add),
        label: Text(_kind == DebtKind.hutang ? 'Utang' : 'Piutang'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          Row(children: [
            Expanded(
              child: _summary('Utang saya', store.totalHutang, AppColors.expense, 'Yang harus kubayar'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _summary('Piutang', store.totalPiutang, AppColors.transfer, 'Yang harus ditagih'),
            ),
          ]),
          SegmentedButton<DebtKind>(
            segments: const [
              ButtonSegment(value: DebtKind.hutang, label: Text('Saya berutang')),
              ButtonSegment(value: DebtKind.piutang, label: Text('Orang berutang')),
            ],
            selected: {_kind},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _kind = s.first),
          ),
          const SizedBox(height: 12),
          if (list.isEmpty)
            EmptyState(
              icon: Icons.people_outline,
              title: _kind == DebtKind.hutang ? 'Tidak ada utang 🎉' : 'Tidak ada piutang',
              subtitle: _kind == DebtKind.hutang
                  ? 'Catat kalau kamu meminjam uang ke teman/keluarga supaya tidak lupa bayar.'
                  : 'Catat kalau temanmu meminjam uang supaya tidak lupa menagih.',
            ),
          for (final d in list) _tile(context, d),
          if (settledCount > 0)
            TextButton(
              onPressed: () => setState(() => _showSettled = !_showSettled),
              child: Text(_showSettled ? 'Sembunyikan yang lunas' : 'Tampilkan yang lunas ($settledCount)'),
            ),
        ],
      ),
    );
  }

  Widget _summary(String label, int v, Color c, String sub) {
    return SoftCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(rp(v), style: TextStyle(color: c, fontWeight: FontWeight.w900, fontSize: 18)),
        ),
        Text(sub, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
      ]),
    );
  }

  Widget _tile(BuildContext context, Debt d) {
    final c = d.kind == DebtKind.hutang ? AppColors.expense : AppColors.transfer;
    final overdue = !d.settled && d.dueDate != null && dateOnly(d.dueDate!).isBefore(dateOnly(DateTime.now()));
    return SoftCard(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DebtDetailScreen(debtId: d.id))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            backgroundColor: c.withValues(alpha: 0.12),
            child: Text(d.person.isEmpty ? '?' : d.person[0].toUpperCase(),
                style: TextStyle(color: c, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.person, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(
                d.settled
                    ? 'Lunas ✅'
                    : d.dueDate == null
                        ? 'Tanpa jatuh tempo'
                        : '${overdue ? 'Terlambat • ' : ''}Tempo ${fmtDateShort(d.dueDate!)}',
                style: TextStyle(fontSize: 12, color: overdue ? AppColors.expense : AppColors.muted),
              ),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(rp(d.remaining), style: TextStyle(fontWeight: FontWeight.w900, color: c)),
            Text('dari ${rp(d.amount)}', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          ]),
        ]),
        const SizedBox(height: 10),
        ProgressLine(value: d.amount == 0 ? 0.0 : d.paid / d.amount, color: d.settled ? AppColors.income : c),
      ]),
    );
  }
}

class DebtDetailScreen extends StatelessWidget {
  final String debtId;
  const DebtDetailScreen({super.key, required this.debtId});

  Future<void> _pay(BuildContext context, Debt d) async {
    final store = context.read<AppStore>();
    final c = TextEditingController(text: groupNumber(d.remaining));
    String? walletId = d.walletId;
    final r = await showDialog<int>(
      context: context,
      builder: (dc) => StatefulBuilder(builder: (dc, setS) {
        final w = store.wallet(walletId);
        return AlertDialog(
          title: Text(d.kind == DebtKind.hutang ? 'Bayar utang' : 'Terima pembayaran'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            AmountField(controller: c, autofocus: true),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.account_balance_wallet_outlined),
              title: Text(w?.name ?? 'Tidak dicatat ke dompet'),
              subtitle: const Text('Ketuk untuk ganti'),
              trailing: walletId == null
                  ? null
                  : IconButton(icon: const Icon(Icons.close), onPressed: () => setS(() => walletId = null)),
              onTap: () async {
                final id = await pickWallet(dc);
                if (id != null) setS(() => walletId = id);
              },
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dc), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(dc, parseAmount(c.text)), child: const Text('Simpan')),
          ],
        );
      }),
    );
    if (r == null || r <= 0 || !context.mounted) return;
    final amount = r > d.remaining ? d.remaining : r;
    if (amount <= 0) return;
    if (walletId != null) {
      store.addDebtPayment(d, amount, walletId: walletId);
    } else {
      d.payments.add(Entry(date: DateTime.now(), amount: amount));
      store.updateDebtInfo(d);
    }
    if (d.settled) toast(context, 'Lunas! 🎉');
  }

  Future<void> _delete(BuildContext context, Debt d) async {
    final store = context.read<AppStore>();
    final ok = await confirm(context, 'Hapus catatan ini?',
        'Catatan beserta transaksi dompet yang terkait (jika ada) akan dihapus.');
    if (!ok || !context.mounted) return;
    store.deleteDebt(d.id);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    Debt? found;
    for (final x in store.debts) {
      if (x.id == debtId) found = x;
    }
    if (found == null) return const Scaffold(body: Center(child: Text('Data tidak ditemukan')));
    final d = found;
    final hut = d.kind == DebtKind.hutang;
    final c = hut ? AppColors.expense : AppColors.transfer;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar(hut ? 'Utang ke ${d.person}' : 'Piutang ${d.person}', actions: [
        IconButton(
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DebtEditor(kind: d.kind, existing: d))),
        ),
        IconButton(onPressed: () => _delete(context, d), icon: const Icon(Icons.delete_outline, color: AppColors.expense)),
      ]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SoftCard(
            child: Column(children: [
              Text(hut ? 'Sisa yang harus dibayar' : 'Sisa yang belum kembali',
                  style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 4),
              Text(rp(d.remaining), style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: c)),
              const SizedBox(height: 10),
              ProgressLine(value: d.amount == 0 ? 0.0 : d.paid / d.amount, color: d.settled ? AppColors.income : c, height: 10),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: Text('Dibayar ${rp(d.paid)}', style: const TextStyle(color: AppColors.muted))),
                Text('Total ${rp(d.amount)}', style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
              const Divider(height: 24, color: AppColors.line),
              _info('Tanggal', fmtDate(d.date)),
              _info('Jatuh tempo', d.dueDate == null ? '-' : fmtDate(d.dueDate!)),
              _info('Dompet', store.wallet(d.walletId)?.name ?? 'Tidak dicatat'),
              if (d.note.isNotEmpty) _info('Catatan', d.note),
              const SizedBox(height: 12),
              if (!d.settled)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: c, minimumSize: const Size.fromHeight(50)),
                    onPressed: () => _pay(context, d),
                    icon: const Icon(Icons.payments_outlined),
                    label: Text(hut ? 'Bayar / Cicil' : 'Terima pembayaran'),
                  ),
                ),
            ]),
          ),
          const SectionTitle('Riwayat pembayaran'),
          SoftCard(
            child: d.payments.isEmpty
                ? const Text('Belum ada pembayaran.', style: TextStyle(color: AppColors.muted))
                : Column(children: [
                    for (final p in d.payments.reversed)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.check_circle, color: AppColors.income),
                        title: Text(rp(p.amount), style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${fmtDateShort(p.date)} ${fmtTime(p.date)}'),
                      ),
                  ]),
          ),
        ],
      ),
    );
  }

  Widget _info(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(k, style: const TextStyle(color: AppColors.muted))),
          Flexible(child: Text(v, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );
}

class DebtEditor extends StatefulWidget {
  final DebtKind kind;
  final Debt? existing;
  const DebtEditor({super.key, required this.kind, this.existing});

  @override
  State<DebtEditor> createState() => _DebtEditorState();
}

class _DebtEditorState extends State<DebtEditor> {
  final _form = GlobalKey<FormState>();
  final _person = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late DebtKind _kind;
  DateTime _date = DateTime.now();
  DateTime? _due;
  bool _record = false;
  String? _walletId;

  @override
  void initState() {
    super.initState();
    _kind = widget.kind;
    final e = widget.existing;
    if (e != null) {
      _person.text = e.person;
      _amount.text = groupNumber(e.amount);
      _note.text = e.note;
      _date = e.date;
      _due = e.dueDate;
      _walletId = e.walletId;
    } else {
      final ws = context.read<AppStore>().activeWallets;
      if (ws.isNotEmpty) _walletId = ws.first.id;
    }
  }

  @override
  void dispose() {
    _person.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final store = context.read<AppStore>();
    final e = widget.existing;
    if (e != null) {
      e.person = _person.text.trim();
      e.amount = parseAmount(_amount.text);
      e.note = _note.text.trim();
      e.date = _date;
      e.dueDate = _due;
      store.updateDebtInfo(e);
    } else {
      store.addDebt(Debt(
        id: newId(),
        kind: _kind,
        person: _person.text.trim(),
        amount: parseAmount(_amount.text),
        date: _date,
        dueDate: _due,
        note: _note.text.trim(),
        walletId: _record ? _walletId : null,
      ));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final isEdit = widget.existing != null;
    final w = store.wallet(_walletId);
    final hut = _kind == DebtKind.hutang;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar(isEdit ? 'Ubah Catatan' : (hut ? 'Catat Utang' : 'Catat Piutang')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!isEdit) ...[
              SegmentedButton<DebtKind>(
                segments: const [
                  ButtonSegment(value: DebtKind.hutang, label: Text('Saya pinjam')),
                  ButtonSegment(value: DebtKind.piutang, label: Text('Saya pinjamkan')),
                ],
                selected: {_kind},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _kind = s.first),
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              controller: _person,
              textCapitalization: TextCapitalization.words,
              decoration: inputDeco(hut ? 'Pinjam ke siapa?' : 'Dipinjam oleh siapa?', icon: Icons.person_outline),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Isi nama' : null,
            ),
            const SizedBox(height: 12),
            AmountField(controller: _amount),
            const SizedBox(height: 12),
            SoftCard(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 10),
              onTap: () async {
                final d = await pickDate(context, _date);
                if (d != null) setState(() => _date = d);
              },
              child: Row(children: [
                const Icon(Icons.today, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(child: Text('Tanggal: ${fmtDate(_date)}')),
              ]),
            ),
            SoftCard(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 10),
              onTap: () async {
                final d = await pickDate(context, _due ?? DateTime.now().add(const Duration(days: 7)));
                if (d != null) setState(() => _due = d);
              },
              child: Row(children: [
                const Icon(Icons.event_busy, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(child: Text(_due == null ? 'Jatuh tempo (opsional)' : 'Jatuh tempo: ${fmtDate(_due!)}')),
                if (_due != null) IconButton(onPressed: () => setState(() => _due = null), icon: const Icon(Icons.close)),
              ]),
            ),
            TextFormField(
              controller: _note,
              decoration: inputDeco('Catatan (opsional)', icon: Icons.edit_note),
            ),
            if (!isEdit) ...[
              const SizedBox(height: 12),
              SoftCard(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Column(children: [
                  SwitchListTile(
                    value: _record,
                    activeTrackColor: AppColors.primary,
                    onChanged: (v) => setState(() => _record = v),
                    title: const Text('Catat ke dompet', style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(hut
                        ? 'Uang pinjaman masuk ke dompet sebagai pemasukan.'
                        : 'Uang yang dipinjamkan keluar dari dompet.'),
                  ),
                  if (_record)
                    ListTile(
                      leading: CatAvatar(icon: w?.icon ?? 'wallet', color: w?.color ?? 0xFF7A8B85, size: 38),
                      title: Text(w?.name ?? 'Pilih dompet'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        final id = await pickWallet(context);
                        if (id != null) setState(() => _walletId = id);
                      },
                    ),
                ]),
              ),
            ],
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
