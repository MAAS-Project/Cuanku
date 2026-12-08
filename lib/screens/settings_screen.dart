import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../store.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'lock_screen.dart';

String _stamp() {
  final n = DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${n.year}${two(n.month)}${two(n.day)}_${two(n.hour)}${two(n.minute)}';
}

Future<void> exportBackupFlow(BuildContext context) async {
  final store = context.read<AppStore>();
  try {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/CuanKu_backup_${_stamp()}.json');
    await f.writeAsString(store.exportJson());
    await SharePlus.instance.share(ShareParams(
      files: [XFile(f.path, mimeType: 'application/json')],
      text: 'Backup data CuanKu',
      subject: 'Backup CuanKu',
    ));
  } catch (e) {
    if (context.mounted) toast(context, 'Gagal membuat backup: $e');
  }
}

Future<void> exportCsvFlow(BuildContext context, {bool thisMonth = false}) async {
  final store = context.read<AppStore>();
  try {
    final dir = await getTemporaryDirectory();
    final range = thisMonth ? store.monthRange(DateTime.now()) : null;
    final f = File('${dir.path}/CuanKu_transaksi_${_stamp()}.csv');
    // BOM agar Excel membaca UTF-8 dengan benar
    await f.writeAsString('﻿${store.exportCsv(range: range)}');
    await SharePlus.instance.share(ShareParams(
      files: [XFile(f.path, mimeType: 'text/csv')],
      text: 'Data transaksi CuanKu',
      subject: 'Transaksi CuanKu',
    ));
  } catch (e) {
    if (context.mounted) toast(context, 'Gagal ekspor: $e');
  }
}

Future<void> restoreBackupFlow(BuildContext context) async {
  final store = context.read<AppStore>();
  try {
    final res = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
    if (res == null || res.files.isEmpty) return;
    final file = res.files.single;
    String raw;
    if (file.bytes != null) {
      raw = utf8.decode(file.bytes!, allowMalformed: true);
    } else if (file.path != null) {
      raw = await File(file.path!).readAsString();
    } else {
      if (context.mounted) toast(context, 'File tidak bisa dibaca');
      return;
    }
    if (!context.mounted) return;
    final ok = store.settings.onboarded
        ? await confirm(context, 'Pulihkan data?',
            'Semua data di HP ini akan DIGANTI dengan isi file backup. Lanjutkan?',
            yes: 'Pulihkan', danger: false)
        : true;
    if (!ok) return;
    final err = store.importJson(raw);
    if (context.mounted) toast(context, err ?? 'Data berhasil dipulihkan ✅');
  } catch (e) {
    if (context.mounted) toast(context, 'Gagal memulihkan: $e');
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editName(BuildContext context, AppStore store) async {
    final c = TextEditingController(text: store.settings.userName);
    final r = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Nama panggilan'),
        content: TextField(controller: c, autofocus: true, textCapitalization: TextCapitalization.words),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Simpan')),
        ],
      ),
    );
    if (r != null) store.updateSettings((s) => s.userName = r);
  }

  Future<void> _editStartDay(BuildContext context, AppStore store) async {
    final r = await showDialog<int>(
      context: context,
      builder: (d) => SimpleDialog(
        title: const Text('Tanggal mulai periode bulanan'),
        children: [
          SizedBox(
            width: 300,
            height: 320,
            child: GridView.count(
              crossAxisCount: 7,
              padding: const EdgeInsets.all(12),
              children: [
                for (int i = 1; i <= 28; i++)
                  InkWell(
                    onTap: () => Navigator.pop(d, i),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      margin: const EdgeInsets.all(3),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: store.settings.monthStartDay == i ? AppColors.primary : AppColors.primarySoft,
                      ),
                      child: Text('$i',
                          style: TextStyle(
                              color: store.settings.monthStartDay == i ? Colors.white : AppColors.text,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (r != null) store.updateSettings((s) => s.monthStartDay = r);
  }

  Future<void> _dailyLimit(BuildContext context, AppStore store) async {
    final c = TextEditingController(
        text: store.settings.dailyLimit > 0 ? groupNumber(store.settings.dailyLimit) : '');
    final r = await showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Batas jajan harian'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Isi 0 untuk mematikan.', style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 10),
          AmountField(controller: c, label: 'Batas per hari', autofocus: true),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, parseAmount(c.text)), child: const Text('Simpan')),
        ],
      ),
    );
    if (r != null) store.updateSettings((s) => s.dailyLimit = r);
  }

  Future<void> _togglePin(BuildContext context, AppStore store) async {
    if (store.hasPin) {
      final ok = await confirm(context, 'Matikan PIN?', 'Aplikasi tidak akan meminta PIN lagi saat dibuka.',
          yes: 'Matikan', danger: true);
      if (ok) {
        store.setPin(null);
        if (context.mounted) toast(context, 'PIN dimatikan');
      }
    } else {
      final pin = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const PinSetupScreen()));
      if (pin != null) {
        store.setPin(pin);
        if (context.mounted) toast(context, 'PIN aktif 🔒');
      }
    }
  }

  Future<void> _changePin(BuildContext context, AppStore store) async {
    final pin = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const PinSetupScreen()));
    if (pin != null) {
      store.setPin(pin);
      if (context.mounted) toast(context, 'PIN diganti');
    }
  }

  Future<void> _reset(BuildContext context, AppStore store) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Hapus semua data?'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Semua transaksi, dompet, anggaran, tabungan, utang, dan patungan akan dihapus permanen. '
              'Sebaiknya buat backup dulu.\n\nKetik HAPUS untuk konfirmasi:'),
          const SizedBox(height: 10),
          TextField(controller: c, decoration: inputDeco('HAPUS')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expense),
            onPressed: () => Navigator.pop(d, c.text.trim().toUpperCase() == 'HAPUS'),
            child: const Text('Hapus semua'),
          ),
        ],
      ),
    );
    if (ok == true) {
      store.resetAll();
      if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.settings;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: simpleAppBar('Pengaturan'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          const SectionTitle('Umum'),
          _group([
            _item(Icons.person_outline, 'Nama panggilan', s.userName.isEmpty ? '-' : s.userName,
                () => _editName(context, store)),
            _item(Icons.calendar_month_outlined, 'Mulai periode bulanan', 'Tanggal ${s.monthStartDay} setiap bulan',
                () => _editStartDay(context, store)),
            _item(Icons.speed_outlined, 'Batas jajan harian', s.dailyLimit > 0 ? rp(s.dailyLimit) : 'Tidak aktif',
                () => _dailyLimit(context, store)),
            SwitchListTile(
              secondary: const Icon(Icons.visibility_off_outlined, color: AppColors.primary),
              title: const Text('Sembunyikan saldo', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Nominal disamarkan di layar'),
              value: s.hideBalance,
              activeTrackColor: AppColors.primary,
              onChanged: (v) => store.updateSettings((x) => x.hideBalance = v),
            ),
          ]),
          const SectionTitle('Keamanan'),
          _group([
            SwitchListTile(
              secondary: const Icon(Icons.lock_outline, color: AppColors.primary),
              title: const Text('Kunci dengan PIN', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Diminta saat membuka aplikasi'),
              value: store.hasPin,
              activeTrackColor: AppColors.primary,
              onChanged: (_) => _togglePin(context, store),
            ),
            if (store.hasPin) _item(Icons.password, 'Ganti PIN', '', () => _changePin(context, store)),
          ]),
          const SectionTitle('Data'),
          _group([
            _item(Icons.cloud_upload_outlined, 'Buat backup', 'Simpan file ke Google Drive, WA, atau email',
                () => exportBackupFlow(context)),
            _item(Icons.restore, 'Pulihkan dari backup', 'Pindah HP? Pulihkan data di sini', () => restoreBackupFlow(context)),
            _item(Icons.table_chart_outlined, 'Ekspor CSV (bulan ini)', 'Bisa dibuka di Excel / Google Sheets',
                () => exportCsvFlow(context, thisMonth: true)),
            _item(Icons.table_view_outlined, 'Ekspor CSV (semua)', '${store.txns.length} transaksi',
                () => exportCsvFlow(context)),
          ]),
          const SectionTitle('Zona bahaya'),
          _group([
            ListTile(
              leading: const Icon(Icons.delete_forever_outlined, color: AppColors.expense),
              title: const Text('Hapus semua data', style: TextStyle(color: AppColors.expense, fontWeight: FontWeight.w700)),
              onTap: () => _reset(context, store),
            ),
          ]),
          const SizedBox(height: 20),
          const Center(
            child: Text('CuanKu v1.0.0\nData tersimpan hanya di HP kamu.',
                textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _group(List<Widget> children) => SoftCard(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(children: children),
      );

  Widget _item(IconData icon, String title, String sub, VoidCallback onTap) => ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: sub.isEmpty ? null : Text(sub),
        trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
        onTap: onTap,
      );
}
