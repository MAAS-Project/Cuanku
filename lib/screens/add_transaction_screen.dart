import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets/common.dart';

class AddTransactionScreen extends StatefulWidget {
  final Txn? existing;
  final TxType initialType;
  const AddTransactionScreen({super.key, this.existing, this.initialType = TxType.expense});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late TxType _type;
  String? _categoryId;
  String? _walletId;
  String? _toWalletId;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final store = context.read<AppStore>();
    final e = widget.existing;
    if (e != null) {
      _type = e.type;
      _amount.text = groupNumber(e.amount);
      _note.text = e.note;
      _categoryId = e.categoryId;
      _walletId = e.walletId;
      _toWalletId = e.toWalletId;
      _date = e.date;
    } else {
      _type = widget.initialType;
      _date = DateTime.now();
      final ws = store.activeWallets;
      if (ws.isNotEmpty) _walletId = ws.first.id;
      if (ws.length > 1) _toWalletId = ws[1].id;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Color get _color => _type == TxType.expense
      ? AppColors.expense
      : _type == TxType.income
          ? AppColors.income
          : AppColors.transfer;

  void _save({bool again = false}) {
    if (!_form.currentState!.validate()) return;
    final store = context.read<AppStore>();
    if (_walletId == null) {
      toast(context, 'Pilih dompet dulu');
      return;
    }
    if (_type != TxType.transfer && _categoryId == null) {
      toast(context, 'Pilih kategori dulu');
      return;
    }
    if (_type == TxType.transfer) {
      if (_toWalletId == null || _toWalletId == _walletId) {
        toast(context, 'Pilih dompet tujuan yang berbeda');
        return;
      }
    }
    final amount = parseAmount(_amount.text);
    final t = Txn(
      id: widget.existing?.id ?? newId(),
      type: _type,
      amount: amount,
      categoryId: _type == TxType.transfer ? null : _categoryId,
      walletId: _walletId!,
      toWalletId: _type == TxType.transfer ? _toWalletId : null,
      date: _date,
      note: _note.text.trim(),
      tag: widget.existing?.tag,
    );
    store.upsertTxn(t);

    // Peringatan anggaran
    if (_type == TxType.expense) {
      for (final b in store.budgets) {
        if (b.categoryId != null && b.categoryId != _categoryId) continue;
        final spent = store.budgetSpent(b);
        if (b.amount > 0 && spent > b.amount) {
          final name = b.categoryId == null ? 'total pengeluaran' : (store.category(b.categoryId)?.name ?? '');
          toast(context, 'Anggaran ${periodLabel(b.period).toLowerCase()} $name terlewati ${rp(spent - b.amount)}');
          break;
        }
      }
      if (store.balanceOf(_walletId!) < 0) {
        toast(context, 'Saldo ${store.wallet(_walletId)?.name} jadi minus. Cek lagi ya!');
      }
    }

    if (again) {
      setState(() {
        _amount.clear();
        _note.clear();
        _date = DateTime.now();
      });
      toast(context, 'Tersimpan. Silakan catat lagi.');
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _delete() async {
    final ok = await confirm(context, 'Hapus transaksi?', 'Transaksi ini akan dihapus permanen.');
    if (!ok || !mounted) return;
    context.read<AppStore>().deleteTxn(widget.existing!.id);
    Navigator.pop(context);
  }

  Future<void> _pickDateTime() async {
    final d = await pickDate(context, _date);
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_date));
    if (!mounted) return;
    setState(() {
      _date = DateTime(d.year, d.month, d.day, t?.hour ?? _date.hour, t?.minute ?? _date.minute);
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final cat = store.category(_categoryId);
    final w = store.wallet(_walletId);
    final to = store.wallet(_toWalletId);
    final isEdit = widget.existing != null;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar(isEdit ? 'Ubah Transaksi' : 'Catat Transaksi', actions: [
        if (isEdit)
          IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline, color: AppColors.expense)),
      ]),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
          children: [
            SegmentedButton<TxType>(
              segments: const [
                ButtonSegment(value: TxType.expense, label: Text('Keluar'), icon: Icon(Icons.arrow_upward)),
                ButtonSegment(value: TxType.income, label: Text('Masuk'), icon: Icon(Icons.arrow_downward)),
                ButtonSegment(value: TxType.transfer, label: Text('Transfer'), icon: Icon(Icons.swap_horiz)),
              ],
              selected: {_type},
              showSelectedIcon: false,
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith(
                    (s) => s.contains(WidgetState.selected) ? _color : Colors.white),
                foregroundColor: WidgetStateProperty.resolveWith(
                    (s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.text),
              ),
              onSelectionChanged: (s) {
                setState(() {
                  if (s.first != _type) _categoryId = null;
                  _type = s.first;
                });
              },
            ),
            const SizedBox(height: 16),
            AmountField(controller: _amount, big: true, autofocus: !isEdit),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final v in const [5000, 10000, 15000, 20000, 25000, 50000, 100000])
                  ActionChip(
                    label: Text(rpShort(v)),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.line),
                    onPressed: () => setState(() => _amount.text = groupNumber(v)),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (_type != TxType.transfer)
              _pickerTile(
                label: 'Kategori',
                value: cat?.name ?? 'Pilih kategori',
                leading: cat == null
                    ? const CatAvatar(icon: 'more', color: 0xFF7A8B85)
                    : CatAvatar(icon: cat.icon, color: cat.color),
                onTap: () async {
                  final id = await pickCategory(context, _type);
                  if (id != null) setState(() => _categoryId = id);
                },
              ),
            _pickerTile(
              label: _type == TxType.transfer ? 'Dari dompet' : 'Dompet',
              value: w == null ? 'Pilih dompet' : '${w.name}  •  ${rp(store.balanceOf(w.id))}',
              leading: w == null
                  ? const CatAvatar(icon: 'wallet', color: 0xFF7A8B85)
                  : CatAvatar(icon: w.icon, color: w.color),
              onTap: () async {
                final id = await pickWallet(context);
                if (id != null) setState(() => _walletId = id);
              },
            ),
            if (_type == TxType.transfer)
              _pickerTile(
                label: 'Ke dompet',
                value: to == null ? 'Pilih dompet tujuan' : '${to.name}  •  ${rp(store.balanceOf(to.id))}',
                leading: to == null
                    ? const CatAvatar(icon: 'wallet', color: 0xFF7A8B85)
                    : CatAvatar(icon: to.icon, color: to.color),
                onTap: () async {
                  final id = await pickWallet(context, exclude: _walletId, title: 'Pilih dompet tujuan');
                  if (id != null) setState(() => _toWalletId = id);
                },
              ),
            _pickerTile(
              label: 'Tanggal & jam',
              value: '${relativeDay(_date)} • ${fmtTime(_date)}',
              leading: const CatAvatar(icon: 'receipt', color: 0xFF0E8F6E),
              onTap: _pickDateTime,
            ),
            const SizedBox(height: 4),
            TextFormField(
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 120,
              decoration: inputDeco('Catatan (opsional)', hint: 'cth: Nasi padang + es teh', icon: Icons.edit_note),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              if (!isEdit)
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () => _save(again: true),
                    child: const Text('Simpan & Lagi'),
                  ),
                ),
              if (!isEdit) const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _color,
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => _save(),
                  child: Text(isEdit ? 'Simpan Perubahan' : 'Simpan',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pickerTile({required String label, required String value, required Widget leading, required VoidCallback onTap}) {
    return SoftCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      margin: const EdgeInsets.only(bottom: 10),
      onTap: onTap,
      child: Row(
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                const SizedBox(height: 2),
                Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.muted),
        ],
      ),
    );
  }
}
