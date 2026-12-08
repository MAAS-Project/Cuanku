import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets/common.dart';

class SplitScreen extends StatelessWidget {
  const SplitScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final list = store.splits;
    final pending = list.fold<int>(0, (s, b) => s + (b.total - b.collected));
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar('Patungan (Split Bill)'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SplitEditor())),
        icon: const Icon(Icons.add),
        label: const Text('Patungan'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          SoftCard(
            gradient: const LinearGradient(colors: [Color(0xFFEA580C), Color(0xFFF59E0B)]),
            child: Row(children: [
              const Icon(Icons.groups_rounded, color: Colors.white, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Belum terkumpul', style: TextStyle(color: Colors.white70)),
                  Text(rp(pending), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                  const Text('Bagi tagihan makan bareng, kado, atau patungan lain dengan adil.',
                      style: TextStyle(color: Colors.white, fontSize: 12)),
                ]),
              ),
            ]),
          ),
          if (list.isEmpty)
            EmptyState(
              icon: Icons.restaurant,
              title: 'Belum ada patungan',
              subtitle: 'Habis makan bareng? Hitung bagian tiap orang di sini.',
              actionLabel: 'Buat patungan',
              onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SplitEditor())),
            ),
          for (final b in list)
            SoftCard(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SplitDetailScreen(splitId: b.id))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  CatAvatar(icon: 'restaurant', color: b.done ? 0xFF16A34A : 0xFFEA580C),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(b.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text('${fmtDateShort(b.date)} • ${b.people.length} orang',
                          style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ]),
                  ),
                  Text(rp(b.total), style: const TextStyle(fontWeight: FontWeight.w900)),
                ]),
                const SizedBox(height: 10),
                ProgressLine(
                  value: b.total == 0 ? 0.0 : b.collected / b.total,
                  color: b.done ? AppColors.income : const Color(0xFFEA580C),
                ),
                const SizedBox(height: 6),
                Text(b.done ? 'Semua sudah bayar ✅' : 'Terkumpul ${rp(b.collected)} dari ${rp(b.total)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ]),
            ),
        ],
      ),
    );
  }
}

class SplitDetailScreen extends StatelessWidget {
  final String splitId;
  const SplitDetailScreen({super.key, required this.splitId});

  String _shareText(SplitBill b) {
    final buf = StringBuffer();
    buf.writeln('🧾 ${b.title} (${fmtDateShort(b.date)})');
    buf.writeln('Total: ${rp(b.total)}');
    buf.writeln('');
    for (final p in b.people) {
      buf.writeln('${p.paid ? '✅' : '⏳'} ${p.name}: ${rp(p.share)}');
    }
    if (b.note.isNotEmpty) {
      buf.writeln('');
      buf.writeln(b.note);
    }
    buf.writeln('');
    buf.writeln('Dihitung dengan CuanKu');
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    SplitBill? found;
    for (final x in store.splits) {
      if (x.id == splitId) found = x;
    }
    if (found == null) return const Scaffold(body: Center(child: Text('Data tidak ditemukan')));
    final b = found;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar(b.title, actions: [
        IconButton(
          icon: const Icon(Icons.share_outlined),
          onPressed: () => SharePlus.instance.share(ShareParams(text: _shareText(b), subject: b.title)),
        ),
        IconButton(
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SplitEditor(existing: b))),
        ),
        IconButton(
          icon: const Icon(Icons.delete_outline, color: AppColors.expense),
          onPressed: () async {
            final ok = await confirm(context, 'Hapus patungan?', 'Data patungan ini akan dihapus.');
            if (!ok || !context.mounted) return;
            store.deleteSplit(b.id);
            Navigator.pop(context);
          },
        ),
      ]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SoftCard(
            child: Column(children: [
              Text(rp(b.total), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
              Text('${b.people.length} orang • ${fmtDate(b.date)}', style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 12),
              ProgressLine(value: b.total == 0 ? 0.0 : b.collected / b.total, color: AppColors.income, height: 10),
              const SizedBox(height: 6),
              Text('Terkumpul ${rp(b.collected)} • kurang ${rp(b.total - b.collected)}',
                  style: const TextStyle(color: AppColors.muted)),
              if (b.note.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(b.note, textAlign: TextAlign.center),
              ],
            ]),
          ),
          const SectionTitle('Peserta (ketuk untuk tandai lunas)'),
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Column(children: [
              for (int i = 0; i < b.people.length; i++)
                CheckboxListTile(
                  value: b.people[i].paid,
                  activeColor: AppColors.income,
                  onChanged: (_) => store.toggleSplitPaid(b, i),
                  title: Text(b.people[i].name,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        decoration: b.people[i].paid ? TextDecoration.lineThrough : null,
                      )),
                  secondary: Text(rp(b.people[i].share), style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
            ]),
          ),
        ],
      ),
    );
  }
}

class SplitEditor extends StatefulWidget {
  final SplitBill? existing;
  const SplitEditor({super.key, this.existing});

  @override
  State<SplitEditor> createState() => _SplitEditorState();
}

class _Row {
  final TextEditingController name;
  final TextEditingController share;
  bool paid;
  _Row(String n, int s, this.paid)
      : name = TextEditingController(text: n),
        share = TextEditingController(text: s > 0 ? groupNumber(s) : '');
}

class _SplitEditorState extends State<SplitEditor> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _total = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateTime.now();
  bool _equal = true;
  final List<_Row> _rows = [];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _title.text = e.title;
      _total.text = groupNumber(e.total);
      _note.text = e.note;
      _date = e.date;
      for (final p in e.people) {
        _rows.add(_Row(p.name, p.share, p.paid));
      }
      if (_rows.isNotEmpty) {
        final first = e.people.first.share;
        _equal = e.people.every((p) => (p.share - first).abs() <= 1);
      }
    } else {
      final me = context.read<AppStore>().settings.userName;
      _rows.add(_Row(me.isEmpty ? 'Saya' : me, 0, true));
      _rows.add(_Row('', 0, false));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _total.dispose();
    _note.dispose();
    for (final r in _rows) {
      r.name.dispose();
      r.share.dispose();
    }
    super.dispose();
  }

  List<int> _equalShares(int total, int n) {
    if (n == 0) return [];
    final base = total ~/ n;
    final rem = total - base * n;
    return List.generate(n, (i) => base + (i < rem ? 1 : 0));
  }

  int get _customSum => _rows.fold(0, (s, r) => s + parseAmount(r.share.text));

  void _save() {
    if (!_form.currentState!.validate()) return;
    final total = parseAmount(_total.text);
    final rows = _rows.where((r) => r.name.text.trim().isNotEmpty).toList();
    if (rows.length < 2) {
      toast(context, 'Minimal 2 orang');
      return;
    }
    List<int> shares;
    if (_equal) {
      shares = _equalShares(total, rows.length);
    } else {
      shares = rows.map((r) => parseAmount(r.share.text)).toList();
      final sum = shares.fold<int>(0, (s, v) => s + v);
      if (sum != total) {
        toast(context, 'Jumlah bagian (${rp(sum)}) harus sama dengan total (${rp(total)})');
        return;
      }
    }
    final people = <Participant>[];
    for (int i = 0; i < rows.length; i++) {
      people.add(Participant(name: rows[i].name.text.trim(), share: shares[i], paid: rows[i].paid));
    }
    context.read<AppStore>().upsertSplit(SplitBill(
          id: widget.existing?.id ?? newId(),
          title: _title.text.trim(),
          date: _date,
          total: total,
          people: people,
          note: _note.text.trim(),
        ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final total = parseAmount(_total.text);
    final named = _rows.where((r) => r.name.text.trim().isNotEmpty).length;
    final per = named == 0 ? 0 : (total / named).ceil();
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar(widget.existing == null ? 'Patungan Baru' : 'Ubah Patungan'),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: inputDeco('Judul', hint: 'cth: Makan bakso bareng'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Isi judul' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _total,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsFormatter()],
              decoration: inputDeco('Total tagihan', prefixText: 'Rp '),
              validator: (v) => parseAmount(v ?? '') <= 0 ? 'Isi total' : null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            SoftCard(
              padding: const EdgeInsets.all(14),
              onTap: () async {
                final d = await pickDate(context, _date);
                if (d != null) setState(() => _date = d);
              },
              child: Row(children: [
                const Icon(Icons.today, color: AppColors.primary),
                const SizedBox(width: 12),
                Text('Tanggal: ${fmtDate(_date)}'),
              ]),
            ),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Bagi rata')),
                ButtonSegment(value: false, label: Text('Atur manual')),
              ],
              selected: {_equal},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _equal = s.first),
            ),
            const SizedBox(height: 8),
            if (_equal && named > 0)
              Text('± ${rp(per)} per orang ($named orang)',
                  textAlign: TextAlign.center, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
            if (!_equal)
              Text('Jumlah bagian: ${rp(_customSum)} / ${rp(total)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: _customSum == total ? AppColors.income : AppColors.expense, fontWeight: FontWeight.w700)),
            const SectionTitle('Peserta'),
            for (int i = 0; i < _rows.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  Checkbox(
                    value: _rows[i].paid,
                    activeColor: AppColors.income,
                    onChanged: (v) => setState(() => _rows[i].paid = v ?? false),
                  ),
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _rows[i].name,
                      textCapitalization: TextCapitalization.words,
                      decoration: inputDeco('Nama ${i + 1}'),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  if (!_equal) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _rows[i].share,
                        keyboardType: TextInputType.number,
                        inputFormatters: [ThousandsFormatter()],
                        decoration: inputDeco('Bagian'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                  IconButton(
                    onPressed: _rows.length <= 2
                        ? null
                        : () => setState(() => _rows.removeAt(i)),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                ]),
              ),
            TextButton.icon(
              onPressed: () => setState(() => _rows.add(_Row('', 0, false))),
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Tambah orang'),
            ),
            const SizedBox(height: 8),
            Text('Centang = sudah bayar', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 12),
            TextFormField(controller: _note, decoration: inputDeco('Catatan / info rekening (opsional)')),
            const SizedBox(height: 16),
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
