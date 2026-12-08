import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'add_transaction_screen.dart';

class WalletsScreen extends StatelessWidget {
  const WalletsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final active = store.activeWallets;
    final archived = store.wallets.where((w) => w.archived).toList();
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar('Dompet', actions: [
        IconButton(
          tooltip: 'Transfer antar dompet',
          icon: const Icon(Icons.swap_horiz),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const AddTransactionScreen(initialType: TxType.transfer))),
        ),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletEditor())),
        icon: const Icon(Icons.add),
        label: const Text('Dompet'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          SoftCard(
            gradient: AppColors.headerGradient,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Total semua dompet', style: TextStyle(color: Colors.white70)),
              Text(rp(store.totalBalance),
                  style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
              Text('${active.length} dompet aktif', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
          ),
          for (final w in active) _tile(context, store, w),
          if (archived.isNotEmpty) ...[
            const SectionTitle('Diarsipkan'),
            for (final w in archived) _tile(context, store, w),
          ],
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, AppStore store, Wallet w) {
    final bal = store.balanceOf(w.id);
    final total = store.totalBalance;
    return Opacity(
      opacity: w.archived ? 0.55 : 1.0,
      child: SoftCard(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WalletDetailScreen(walletId: w.id))),
        child: Column(children: [
          Row(children: [
            CatAvatar(icon: w.icon, color: w.color, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(w.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                Text(w.archived ? 'Diarsipkan' : '${total > 0 && bal > 0 ? (bal / total * 100).round() : 0}% dari total',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ]),
            ),
            Text(rp(bal),
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: bal < 0 ? AppColors.expense : AppColors.text)),
          ]),
          if (!w.archived && total > 0 && bal > 0) ...[
            const SizedBox(height: 10),
            ProgressLine(value: bal / total, color: Color(w.color), height: 6),
          ],
        ]),
      ),
    );
  }
}

class WalletDetailScreen extends StatelessWidget {
  final String walletId;
  const WalletDetailScreen({super.key, required this.walletId});

  Future<void> _adjust(BuildContext context, AppStore store, Wallet w) async {
    final c = TextEditingController(text: groupNumber(store.balanceOf(w.id).abs()));
    final r = await showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Sesuaikan saldo'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Masukkan saldo asli saat ini. Selisihnya akan dicatat sebagai transaksi penyesuaian.',
              style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 12),
          AmountField(controller: c, label: 'Saldo sebenarnya', autofocus: true),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, parseAmount(c.text)), child: const Text('Simpan')),
        ],
      ),
    );
    if (r == null) return;
    final diff = r - store.balanceOf(w.id);
    if (diff == 0) return;
    store.upsertTxn(Txn(
      id: newId(),
      type: diff > 0 ? TxType.income : TxType.expense,
      amount: diff.abs(),
      categoryId: diff > 0 ? 'c_lainnya_in' : 'c_lainnya_out',
      walletId: w.id,
      date: DateTime.now(),
      note: 'Penyesuaian saldo',
      tag: 'adjust',
    ));
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final w = store.wallet(walletId);
    if (w == null) return const Scaffold(body: Center(child: Text('Dompet tidak ditemukan')));
    final month = store.monthRange(DateTime.now());
    final inc = store.sumOf(TxType.income, month, walletId: w.id);
    final exp = store.sumOf(TxType.expense, month, walletId: w.id);
    final txns = store.txns.where((t) => t.walletId == w.id || t.toWalletId == w.id).take(50).toList();
    final col = Color(w.color);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar(w.name, actions: [
        IconButton(
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WalletEditor(existing: w))),
        ),
      ]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SoftCard(
            gradient: LinearGradient(colors: [col, Color.lerp(col, Colors.black, 0.3)!]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(iconOf(w.icon), color: Colors.white),
                const SizedBox(width: 8),
                Text(w.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 14),
              const Text('Saldo', style: TextStyle(color: Colors.white70)),
              Text(rp(store.balanceOf(w.id)),
                  style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: Text('Masuk bulan ini\n${rp(inc)}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, height: 1.4)),
                ),
                Expanded(
                  child: Text('Keluar bulan ini\n${rp(exp)}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, height: 1.4)),
                ),
              ]),
            ]),
          ),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _adjust(context, store, w),
                icon: const Icon(Icons.tune),
                label: const Text('Sesuaikan saldo'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const AddTransactionScreen(initialType: TxType.transfer))),
                icon: const Icon(Icons.swap_horiz),
                label: const Text('Transfer'),
              ),
            ),
          ]),
          const SectionTitle('Riwayat (50 terakhir)'),
          SoftCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: txns.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Belum ada transaksi di dompet ini.', style: TextStyle(color: AppColors.muted)),
                  )
                : Column(children: [for (final t in txns) TxnTile(txn: t, showDate: true)]),
          ),
        ],
      ),
    );
  }
}

class WalletEditor extends StatefulWidget {
  final Wallet? existing;
  const WalletEditor({super.key, this.existing});

  @override
  State<WalletEditor> createState() => _WalletEditorState();
}

class _WalletEditorState extends State<WalletEditor> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _initial = TextEditingController();
  String _icon = 'wallet';
  int _color = 0xFF0E8F6E;
  bool _archived = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _name.text = e.name;
      _initial.text = e.initialBalance == 0 ? '' : groupNumber(e.initialBalance);
      _icon = e.icon;
      _color = e.color;
      _archived = e.archived;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _initial.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final e = widget.existing;
    context.read<AppStore>().upsertWallet(Wallet(
          id: e?.id ?? newId(),
          name: _name.text.trim(),
          icon: _icon,
          color: _color,
          initialBalance: parseAmount(_initial.text),
          archived: _archived,
        ));
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final store = context.read<AppStore>();
    final used = store.walletUsed(widget.existing!.id);
    final ok = await confirm(
      context,
      used ? 'Arsipkan dompet?' : 'Hapus dompet?',
      used
          ? 'Dompet ini sudah punya transaksi, jadi akan diarsipkan (disembunyikan) agar riwayat tetap aman.'
          : 'Dompet akan dihapus permanen.',
      yes: used ? 'Arsipkan' : 'Hapus',
    );
    if (!ok || !mounted) return;
    store.deleteWallet(widget.existing!.id);
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar(isEdit ? 'Ubah Dompet' : 'Dompet Baru', actions: [
        if (isEdit) IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline, color: AppColors.expense)),
      ]),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(child: CatAvatar(icon: _icon, color: _color, size: 72)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: inputDeco('Nama dompet', hint: 'cth: DANA, Tunai, BRI'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Isi nama dompet' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _initial,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsFormatter()],
              decoration: inputDeco('Saldo awal', prefixText: 'Rp ', hint: '0'),
            ),
            if (isEdit)
              const Padding(
                padding: EdgeInsets.only(top: 6, left: 4),
                child: Text('Untuk mengoreksi saldo sekarang, pakai tombol "Sesuaikan saldo" di detail dompet.',
                    style: TextStyle(fontSize: 12, color: AppColors.muted)),
              ),
            const SizedBox(height: 12),
            SoftCard(
              child: IconColorPicker(
                icon: _icon,
                color: _color,
                onIcon: (v) => setState(() => _icon = v),
                onColor: (v) => setState(() => _color = v),
              ),
            ),
            if (isEdit)
              SoftCard(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: SwitchListTile(
                  value: _archived,
                  onChanged: (v) => setState(() => _archived = v),
                  title: const Text('Arsipkan'),
                  subtitle: const Text('Sembunyikan dari daftar & total saldo'),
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
