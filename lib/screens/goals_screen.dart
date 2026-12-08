import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets/common.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final goals = store.goals;
    final totalSaved = goals.fold<int>(0, (s, g) => s + g.saved);
    final totalTarget = goals.fold<int>(0, (s, g) => s + g.target);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar('Target Tabungan'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.primaryDark,
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GoalEditor())),
        icon: const Icon(Icons.add),
        label: const Text('Target', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          SoftCard(
            gradient: const LinearGradient(colors: [Color(0xFFF2B33D), Color(0xFFE08E0B)]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Total terkumpul', style: TextStyle(color: Colors.white70)),
              Text(rp(totalSaved), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              ProgressLine(value: totalTarget == 0 ? 0.0 : totalSaved / totalTarget, color: Colors.white),
              const SizedBox(height: 6),
              Text('dari target ${rp(totalTarget)} • ${goals.length} target',
                  style: const TextStyle(color: Colors.white, fontSize: 12)),
            ]),
          ),
          if (goals.isEmpty)
            EmptyState(
              icon: Icons.savings_outlined,
              title: 'Belum ada target',
              subtitle: 'Mau beli HP baru, laptop, atau dana darurat? Buat targetnya di sini.',
              actionLabel: 'Buat target',
              onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GoalEditor())),
            ),
          for (final g in goals) _GoalCard(goal: g),
        ],
      ),
    );
  }
}

String? goalAdvice(Goal g) {
  if (g.done) return 'Target tercapai! 🎉';
  if (g.deadline == null) return null;
  final days = dateOnly(g.deadline!).difference(dateOnly(DateTime.now())).inDays;
  final need = g.target - g.saved;
  if (days <= 0) return 'Tenggat sudah lewat. Kurang ${rp(need)}.';
  final perDay = (need / days).ceil();
  if (days >= 60) {
    final perMonth = (need / (days / 30)).ceil();
    return 'Sisihkan ± ${rp(perMonth)}/bulan (${rp(perDay)}/hari) selama $days hari';
  }
  return 'Sisihkan ± ${rp(perDay)}/hari selama $days hari';
}

class _GoalCard extends StatelessWidget {
  final Goal goal;
  const _GoalCard({required this.goal});

  @override
  Widget build(BuildContext context) {
    final g = goal;
    final c = Color(g.color);
    final advice = goalAdvice(g);
    return SoftCard(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => GoalDetailScreen(goalId: g.id))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CatAvatar(icon: g.icon, color: g.color, size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(g.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              Text(g.deadline == null ? 'Tanpa tenggat' : 'Tenggat ${fmtDateShort(g.deadline!)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            ]),
          ),
          Text('${(g.progress * 100).round()}%', style: TextStyle(color: c, fontWeight: FontWeight.w900, fontSize: 18)),
        ]),
        const SizedBox(height: 12),
        ProgressLine(value: g.progress, color: c, height: 10),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Text(rp(g.saved), style: const TextStyle(fontWeight: FontWeight.w800))),
          Text('dari ${rp(g.target)}', style: const TextStyle(color: AppColors.muted)),
        ]),
        if (advice != null) ...[
          const SizedBox(height: 6),
          Text(advice, style: TextStyle(fontSize: 12, color: g.done ? AppColors.income : AppColors.primary, fontWeight: FontWeight.w600)),
        ],
      ]),
    );
  }
}

class GoalDetailScreen extends StatelessWidget {
  final String goalId;
  const GoalDetailScreen({super.key, required this.goalId});

  Future<void> _entry(BuildContext context, Goal g, bool add) async {
    final c = TextEditingController();
    final note = TextEditingController();
    final r = await showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(add ? 'Tambah tabungan' : 'Ambil tabungan'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          AmountField(controller: c, autofocus: true),
          const SizedBox(height: 10),
          TextField(controller: note, decoration: inputDeco('Catatan (opsional)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, parseAmount(c.text)), child: const Text('Simpan')),
        ],
      ),
    );
    if (r == null || r <= 0 || !context.mounted) return;
    final store = context.read<AppStore>();
    if (!add && r > g.saved) {
      toast(context, 'Tabungan tidak cukup');
      return;
    }
    final wasDone = g.done;
    store.addGoalEntry(g, add ? r : -r, note.text.trim());
    if (!wasDone && g.done) toast(context, 'Selamat! Target "${g.name}" tercapai 🎉');
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    Goal? g;
    for (final x in store.goals) {
      if (x.id == goalId) g = x;
    }
    if (g == null) return const Scaffold(body: Center(child: Text('Target tidak ditemukan')));
    final goal = g;
    final c = Color(goal.color);
    final entries = goal.entries.reversed.toList();
    final advice = goalAdvice(goal);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar(goal.name, actions: [
        IconButton(
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => GoalEditor(existing: goal))),
        ),
      ]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          SoftCard(
            child: Column(children: [
              const SizedBox(height: 8),
              DonutChart(
                size: 170,
                slices: [DonutSlice(goal.progress, c), DonutSlice(1 - goal.progress, AppColors.line)],
                center: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(iconOf(goal.icon), color: c, size: 30),
                  Text('${(goal.progress * 100).round()}%',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: c)),
                ]),
              ),
              const SizedBox(height: 14),
              Text(rp(goal.saved), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
              Text('dari ${rp(goal.target)} • kurang ${rp((goal.target - goal.saved) < 0 ? 0 : goal.target - goal.saved)}',
                  style: const TextStyle(color: AppColors.muted)),
              if (advice != null) ...[
                const SizedBox(height: 8),
                Text(advice, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
              ],
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _entry(context, goal, false),
                    icon: const Icon(Icons.remove),
                    label: const Text('Ambil'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: c),
                    onPressed: () => _entry(context, goal, true),
                    icon: const Icon(Icons.add),
                    label: const Text('Nabung'),
                  ),
                ),
              ]),
            ]),
          ),
          const SectionTitle('Riwayat'),
          SoftCard(
            child: entries.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Belum ada setoran.', style: TextStyle(color: AppColors.muted)),
                  )
                : Column(children: [
                    for (final e in entries)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(e.amount >= 0 ? Icons.add_circle : Icons.remove_circle,
                            color: e.amount >= 0 ? AppColors.income : AppColors.expense),
                        title: Text(rp(e.amount.abs()), style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${fmtDateShort(e.date)} ${fmtTime(e.date)}${e.note.isEmpty ? '' : ' • ${e.note}'}'),
                      ),
                  ]),
          ),
        ],
      ),
    );
  }
}

class GoalEditor extends StatefulWidget {
  final Goal? existing;
  const GoalEditor({super.key, this.existing});

  @override
  State<GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends State<GoalEditor> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _target = TextEditingController();
  final _initial = TextEditingController();
  String _icon = 'savings';
  int _color = 0xFFF2B33D;
  DateTime? _deadline;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _name.text = e.name;
      _target.text = groupNumber(e.target);
      _icon = e.icon;
      _color = e.color;
      _deadline = e.deadline;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _initial.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final store = context.read<AppStore>();
    final e = widget.existing;
    final g = Goal(
      id: e?.id ?? newId(),
      name: _name.text.trim(),
      target: parseAmount(_target.text),
      icon: _icon,
      color: _color,
      deadline: _deadline,
      entries: e?.entries,
      createdAt: e?.createdAt,
    );
    final init = parseAmount(_initial.text);
    if (e == null && init > 0) g.entries.add(Entry(date: DateTime.now(), amount: init, note: 'Saldo awal'));
    store.upsertGoal(g);
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await confirm(context, 'Hapus target?', 'Target dan riwayatnya akan dihapus.');
    if (!ok || !mounted) return;
    context.read<AppStore>().deleteGoal(widget.existing!.id);
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar(isEdit ? 'Ubah Target' : 'Target Baru', actions: [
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
              textCapitalization: TextCapitalization.sentences,
              decoration: inputDeco('Nama target', hint: 'cth: Laptop baru, Dana darurat'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Isi nama target' : null,
            ),
            const SizedBox(height: 12),
            AmountField(controller: _target, label: 'Jumlah target'),
            if (!isEdit) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _initial,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsFormatter()],
                decoration: inputDeco('Sudah terkumpul (opsional)', prefixText: 'Rp '),
              ),
            ],
            const SizedBox(height: 12),
            SoftCard(
              padding: const EdgeInsets.all(14),
              onTap: () async {
                final d = await pickDate(context, _deadline ?? DateTime.now().add(const Duration(days: 90)));
                if (d != null) setState(() => _deadline = d);
              },
              child: Row(children: [
                const Icon(Icons.event, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(child: Text(_deadline == null ? 'Tenggat (opsional)' : 'Tenggat: ${fmtDate(_deadline!)}')),
                if (_deadline != null)
                  IconButton(onPressed: () => setState(() => _deadline = null), icon: const Icon(Icons.close)),
              ]),
            ),
            SoftCard(
              child: IconColorPicker(
                icon: _icon,
                color: _color,
                onIcon: (v) => setState(() => _icon = v),
                onColor: (v) => setState(() => _color = v),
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
