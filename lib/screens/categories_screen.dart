import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets/common.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  TxType _type = TxType.expense;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final list = store.categoriesOf(_type);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar('Kategori'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryEditor(type: _type))),
        icon: const Icon(Icons.add),
        label: const Text('Kategori'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SegmentedButton<TxType>(
              segments: const [
                ButtonSegment(value: TxType.expense, label: Text('Pengeluaran')),
                ButtonSegment(value: TxType.income, label: Text('Pemasukan')),
              ],
              selected: {_type},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
              itemCount: list.length,
              itemBuilder: (c, i) {
                final cat = list[i];
                final count = store.txns.where((t) => t.categoryId == cat.id).length;
                return SoftCard(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  margin: const EdgeInsets.only(bottom: 8),
                  onTap: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => CategoryEditor(type: _type, existing: cat))),
                  child: Row(children: [
                    CatAvatar(icon: cat.icon, color: cat.color),
                    const SizedBox(width: 12),
                    Expanded(child: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.w700))),
                    Text('$count transaksi', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    const Icon(Icons.chevron_right, color: AppColors.muted),
                  ]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class CategoryEditor extends StatefulWidget {
  final TxType type;
  final Category? existing;
  const CategoryEditor({super.key, required this.type, this.existing});

  @override
  State<CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends State<CategoryEditor> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  String _icon = 'more';
  int _color = 0xFF0E8F6E;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _name.text = e.name;
      _icon = e.icon;
      _color = e.color;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _isFallback =>
      widget.existing != null && (widget.existing!.id == 'c_lainnya_in' || widget.existing!.id == 'c_lainnya_out');

  void _save() {
    if (!_form.currentState!.validate()) return;
    context.read<AppStore>().upsertCategory(Category(
          id: widget.existing?.id ?? newId(),
          name: _name.text.trim(),
          type: widget.existing?.type ?? widget.type,
          icon: _icon,
          color: _color,
        ));
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await confirm(context, 'Hapus kategori?',
        'Transaksi dengan kategori ini akan dipindah ke "Lain-lain". Anggaran kategori ini ikut dihapus.');
    if (!ok || !mounted) return;
    context.read<AppStore>().deleteCategory(widget.existing!.id);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar(isEdit ? 'Ubah Kategori' : 'Kategori Baru', actions: [
        if (isEdit && !_isFallback)
          IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline, color: AppColors.expense)),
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
              decoration: inputDeco('Nama kategori'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Isi nama kategori' : null,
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
