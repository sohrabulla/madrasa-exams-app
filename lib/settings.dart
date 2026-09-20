import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'db.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final madrasaName = TextEditingController();
  final address = TextEditingController();
  final academicYear = TextEditingController();
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    madrasaName.text = await ExamDb.instance.setting('madrasa_name');
    address.text = await ExamDb.instance.setting('address');
    academicYear.text = await ExamDb.instance.setting('academic_year');
    if (mounted) setState(() => loading = false);
  }

  Future<void> save() async {
    await ExamDb.instance.saveSetting('madrasa_name', madrasaName.text.trim());
    await ExamDb.instance.saveSetting('address', address.text.trim());
    await ExamDb.instance.saveSetting('academic_year', academicYear.text.trim());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ترتیبات محفوظ ہوگئیں۔')),
    );
  }

  Future<void> exportBackup() async {
    try {
      final payload = await ExamDb.instance.exportData();
      final data = utf8.encode(jsonEncode(payload));
      final archive = Archive()
        ..addFile(ArchiveFile('backup.json', data.length, data));
      final zip = ZipEncoder().encode(archive);
      if (zip == null) throw Exception('ZIP تیار نہیں ہوئی۔');
      final file = File(
          '${Directory.systemTemp.path}/Madrasa_Exams_Backup_${DateTime.now().millisecondsSinceEpoch}.zip');
      await file.writeAsBytes(zip, flush: true);
      await Share.shareXFiles([XFile(file.path)],
          subject: 'امتحانات ایپ بیک اپ', text: 'امتحانات ایپ کا مکمل بیک اپ');
    } catch (error) {
      showMessage('بیک اپ تیار نہیں ہوا: $error');
    }
  }

  Future<void> importBackup() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['zip'],
      allowMultiple: false,
    );
    final filePath = picked?.files.single.path;
    if (filePath == null || !mounted) return;
    final accepted = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('بیک اپ بحال کریں؟'),
            content: const Text(
                'موجودہ امتحانات ایپ کا ڈیٹا منتخب بیک اپ سے تبدیل ہوجائے گا۔'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('منسوخ')),
              FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('بحال کریں')),
            ],
          ),
        ) ??
        false;
    if (!accepted) return;
    try {
      final bytes = await File(filePath).readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);
      final entry = archive.files.firstWhere((x) => x.name == 'backup.json');
      final payload = jsonDecode(utf8.decode(List<int>.from(entry.content as List)));
      await ExamDb.instance.importData(Map<String, dynamic>.from(payload as Map));
      await load();
      showMessage('بیک اپ کامیابی سے بحال ہوگیا۔');
    } catch (error) {
      showMessage('بیک اپ بحال نہیں ہوا: $error');
    }
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(title: const Text('ترتیبات و بیک اپ')),
          body: loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    TextField(
                      controller: madrasaName,
                      decoration:
                          const InputDecoration(labelText: 'مدرسہ کا نام'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: address,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'پتہ'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: academicYear,
                      decoration: const InputDecoration(
                          labelText: 'موجودہ تعلیمی سال، مثلاً 2026-27'),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: save,
                      icon: const Icon(Icons.save),
                      label: const Text('ترتیبات محفوظ کریں'),
                    ),
                    const SizedBox(height: 22),
                    const Divider(),
                    const Text('مکمل بیک اپ اور بحالی',
                        style: TextStyle(
                            fontSize: 21, fontWeight: FontWeight.bold)),
                    const Text(
                        'طلبہ، درجات، مضامین، امتحانات، نمبرات، نتائج اور سوالیہ پرچے بیک اپ میں شامل ہوں گے۔'),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: exportBackup,
                      icon: const Icon(Icons.backup),
                      label: const Text('بیک اپ محفوظ / شیئر کریں'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: importBackup,
                      icon: const Icon(Icons.restore),
                      label: const Text('بیک اپ بحال کریں'),
                    ),
                  ],
                ),
        ),
      );
}
