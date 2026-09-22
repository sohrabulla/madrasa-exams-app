import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import 'db.dart';
import 'paper_exporter.dart';

const paperFonts = <String, String>{
  'Jameel Noori Nastaleeq': 'JameelNooriNastaleeqKasheeda.ttf',
  'Al Qalam Quran Majeed': 'AlQalamQuranMajeed.ttf',
  'Lotus 2007': 'Lotus2007Bold.ttf',
  'AlFajr Bold': 'AlFajrBold.ttf',
};

const paperPatterns = <String, String>{
  'custom': 'قابل ترتیب پیٹرن',
  'current': 'موجودہ سادہ پیٹرن',
  'bukhari': 'بخاری طرز',
  'tarjuma': 'ترجمہ طرز',
};

List<Map<String, dynamic>> defaultPaperLayout() => [
      {'id': 'madrasa', 'label': 'مدرسہ کا نام', 'visible': true, 'align': 'center', 'size': 22.0},
      {'id': 'address', 'label': 'مدرسہ کا پتہ', 'visible': true, 'align': 'center', 'size': 13.0},
      {'id': 'title', 'label': 'امتحان / پرچہ', 'visible': true, 'align': 'center', 'size': 17.0},
      {'id': 'year', 'label': 'تعلیمی سال', 'visible': true, 'align': 'right', 'size': 13.0},
      {'id': 'grade', 'label': 'درجہ', 'visible': true, 'align': 'right', 'size': 13.0},
      {'id': 'subject', 'label': 'مضمون', 'visible': true, 'align': 'right', 'size': 13.0},
      {'id': 'date', 'label': 'تاریخ', 'visible': true, 'align': 'left', 'size': 13.0},
      {'id': 'duration', 'label': 'وقت', 'visible': true, 'align': 'left', 'size': 13.0},
      {'id': 'total', 'label': 'کل نمبر', 'visible': true, 'align': 'left', 'size': 13.0},
    ];

class QuestionDraft {
  final text = TextEditingController();
  final marks = TextEditingController();
  String font = 'Jameel Noori Nastaleeq';
  double size = 16;

  QuestionDraft();
  QuestionDraft.from(Map<String, dynamic> data) {
    text.text = '${data['text'] ?? ''}';
    marks.text = '${data['marks'] ?? ''}';
    font = paperFonts.containsKey('${data['font']}')
        ? '${data['font']}'
        : 'Jameel Noori Nastaleeq';
    size = double.tryParse('${data['size'] ?? 16}') ?? 16;
  }
  Map<String, dynamic> toJson() => {
        'text': text.text.trim(),
        'marks': marks.text.trim(),
        'font': font,
        'size': size,
      };
}

class PapersPage extends StatefulWidget {
  const PapersPage({super.key});
  @override
  State<PapersPage> createState() => _PapersPageState();
}

class _PapersPageState extends State<PapersPage> {
  List<Map<String, dynamic>> rows = [];
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    rows = await ExamDb.instance.papers();
    if (mounted) setState(() {});
  }
  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(title: const Text('سوالیہ پرچے')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const PaperForm()));
              await load();
            },
            icon: const Icon(Icons.add), label: const Text('نیا پرچہ'),
          ),
          body: rows.isEmpty
              ? const Center(child: Text('کوئی سوالیہ پرچہ موجود نہیں۔'))
              : ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: rows.length,
                  itemBuilder: (_, index) {
                    final paper = rows[index];
                    return Card(child: ListTile(
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => PaperPreviewPage(paper: paper))),
                      title: Text('${paper['title']}',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      subtitle: Text('${paper['academic_year']} — ${paper['exam_date']}'),
                      trailing: PopupMenuButton<String>(
                        onSelected: (action) async {
                          if (action == 'view') {
                            await Navigator.push(context, MaterialPageRoute(
                                builder: (_) => PaperPreviewPage(paper: paper)));
                          } else if (action == 'edit') {
                            await Navigator.push(context, MaterialPageRoute(
                                builder: (_) => PaperForm(row: paper)));
                          } else if (action == 'delete') {
                            final db = await ExamDb.instance.database;
                            await db.delete('papers', where: 'uuid=?', whereArgs: [paper['uuid']]);
                          }
                          await load();
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'view', child: Text('مکمل پرچہ دیکھیں')),
                          PopupMenuItem(value: 'edit', child: Text('ترمیم')),
                          PopupMenuItem(value: 'delete', child: Text('حذف')),
                        ],
                      ),
                    ));
                  },
                ),
        ),
      );
}

class PaperForm extends StatefulWidget {
  final Map<String, dynamic>? row;
  const PaperForm({super.key, this.row});
  @override
  State<PaperForm> createState() => _PaperFormState();
}

class _PaperFormState extends State<PaperForm> {
  final title = TextEditingController();
  final year = TextEditingController();
  final date = TextEditingController(text: todayText());
  final duration = TextEditingController();
  final total = TextEditingController();
  final instructions = TextEditingController();
  final closing = TextEditingController(text: 'وفقکم اللہ');
  List<Map<String, dynamic>> grades = [], subjects = [], layout = [];
  final questions = <QuestionDraft>[];
  String grade = '', subject = '', pattern = 'custom';

  @override
  void initState() {
    super.initState();
    final row = widget.row;
    if (row != null) {
      title.text = '${row['title'] ?? ''}';
      year.text = '${row['academic_year'] ?? ''}';
      date.text = '${row['exam_date'] ?? ''}';
      duration.text = '${row['duration'] ?? ''}';
      total.text = '${row['total_marks'] ?? ''}';
      instructions.text = '${row['instructions'] ?? ''}';
      closing.text = '${row['closing_text'] ?? 'وفقکم اللہ'}';
      grade = '${row['grade_uuid'] ?? ''}';
      subject = '${row['subject_uuid'] ?? ''}';
      pattern = paperPatterns.containsKey('${row['pattern']}') ? '${row['pattern']}' : 'custom';
      layout = _readLayout('${row['layout_json'] ?? '[]'}');
      _readQuestions('${row['sections_json'] ?? '[]'}');
    }
    if (layout.isEmpty) layout = defaultPaperLayout();
    if (questions.isEmpty) questions.add(QuestionDraft());
    load();
  }

  List<Map<String, dynamic>> _readLayout(String raw) {
    try {
      return (jsonDecode(raw) as List).map((x) => Map<String, dynamic>.from(x as Map)).toList();
    } catch (_) { return []; }
  }

  void _readQuestions(String raw) {
    try {
      final decoded = jsonDecode(raw) as List;
      for (final value in decoded) {
        final item = Map<String, dynamic>.from(value as Map);
        if (item.containsKey('questions')) {
          if (instructions.text.isEmpty) instructions.text = '${item['instruction'] ?? ''}';
          for (final oldQuestion in (item['questions'] as List? ?? const [])) {
            final q = Map<String, dynamic>.from(oldQuestion as Map);
            q['font'] = item['font']; q['size'] = item['size'];
            questions.add(QuestionDraft.from(q));
          }
        } else {
          questions.add(QuestionDraft.from(item));
        }
      }
    } catch (_) {}
  }

  Future<void> load() async {
    grades = await ExamDb.instance.grades();
    if (year.text.isEmpty) year.text = await ExamDb.instance.setting('academic_year');
    if (grade.isEmpty && grades.isNotEmpty) grade = '${grades.first['uuid']}';
    subjects = grade.isEmpty ? [] : await ExamDb.instance.subjects(grade);
    if (subjects.isNotEmpty && !subjects.any((x) => '${x['uuid']}' == subject)) {
      subject = '${subjects.first['uuid']}';
    }
    if (mounted) setState(() {});
  }

  Future<void> changeGrade(String value) async {
    grade = value;
    subjects = await ExamDb.instance.subjects(value);
    subject = subjects.isEmpty ? '' : '${subjects.first['uuid']}';
    if (mounted) setState(() {});
  }

  Map<String, dynamic> currentPaper() => {
        'uuid': widget.row?['uuid'] ?? const Uuid().v4(),
        'title': title.text.trim(), 'academic_year': year.text.trim(),
        'grade_uuid': grade, 'subject_uuid': subject,
        'exam_date': date.text.trim(), 'duration': duration.text.trim(),
        'total_marks': total.text.trim(), 'pattern': pattern,
        'layout_json': jsonEncode(layout),
        'instructions': instructions.text.trim(),
        'closing_text': closing.text.trim(),
        'sections_json': jsonEncode(questions.map((x) => x.toJson()).toList()),
        'created_at': widget.row?['created_at'] ?? nowStamp(), 'updated_at': nowStamp(),
      };

  Future<void> save({bool close = true}) async {
    if (title.text.trim().isEmpty || grade.isEmpty || subject.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('عنوان، درجہ اور مضمون منتخب کریں۔')));
      return;
    }
    await ExamDb.instance.savePaper(currentPaper());
    if (close && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: Text(widget.row == null ? 'نیا سوالیہ پرچہ' : 'پرچہ میں ترمیم')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        TextField(controller: title, decoration: const InputDecoration(labelText: 'امتحان / پرچہ کا عنوان *')),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(value: pattern,
          decoration: const InputDecoration(labelText: 'پرچہ کا پیٹرن'),
          items: paperPatterns.entries.map((x) => DropdownMenuItem(value: x.key, child: Text(x.value))).toList(),
          onChanged: (x) => setState(() => pattern = x ?? 'custom')),
        const SizedBox(height: 8),
        TextField(controller: year, decoration: const InputDecoration(labelText: 'تعلیمی سال')),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: DropdownButtonFormField<String>(value: grade.isEmpty ? null : grade,
            decoration: const InputDecoration(labelText: 'درجہ'),
            items: grades.map((x) => DropdownMenuItem(value: '${x['uuid']}', child: Text('${x['name']}'))).toList(),
            onChanged: (x) { if (x != null) changeGrade(x); })),
          const SizedBox(width: 8),
          Expanded(child: DropdownButtonFormField<String>(value: subject.isEmpty ? null : subject,
            decoration: const InputDecoration(labelText: 'مضمون'),
            items: subjects.map((x) => DropdownMenuItem(value: '${x['uuid']}', child: Text('${x['name']}'))).toList(),
            onChanged: (x) => setState(() => subject = x ?? ''))),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: TextField(controller: date, decoration: const InputDecoration(labelText: 'تاریخ'))),
          const SizedBox(width: 7),
          Expanded(child: TextField(controller: duration, decoration: const InputDecoration(labelText: 'وقت'))),
          const SizedBox(width: 7),
          Expanded(child: TextField(controller: total, decoration: const InputDecoration(labelText: 'کل نمبر'))),
        ]),
        const SizedBox(height: 12),
        _layoutSettings(),
        const SizedBox(height: 12),
        TextField(controller: instructions, maxLines: null,
          decoration: const InputDecoration(labelText: 'ہدایات', hintText: 'مثلاً: تمام سوالات حل کریں')),
        const SizedBox(height: 10),
        const Text('سوالات', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
        const Text('سوال نمبر خودکار نہیں لگے گا؛ مکمل عنوان اور سوال خود لکھیں۔'),
        ...List.generate(questions.length, _questionCard),
        OutlinedButton.icon(onPressed: () => setState(() => questions.add(QuestionDraft())),
          icon: const Icon(Icons.add), label: const Text('نیا سوال شامل کریں')),
        const SizedBox(height: 10),
        TextField(controller: closing,
          decoration: const InputDecoration(labelText: 'اختتامی دعائیہ عبارت')),
        const SizedBox(height: 14),
        FilledButton.icon(onPressed: () => save(), icon: const Icon(Icons.save), label: const Text('پرچہ محفوظ کریں')),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: () async {
          await save(close: false);
          if (mounted) await Navigator.push(context, MaterialPageRoute(
              builder: (_) => PaperPreviewPage(paper: currentPaper(), editable: false)));
        }, icon: const Icon(Icons.preview), label: const Text('مکمل پرچہ دیکھیں')),
      ]),
    ),
  );

  Widget _layoutSettings() => Card(child: ExpansionTile(
    initiallyExpanded: true,
    title: const Text('پرچہ ہیڈر کی ترتیب', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    subtitle: const Text('دکھانا، چھپانا، جگہ اور اوپر نیچے ترتیب'),
    children: List.generate(layout.length, (index) {
      final item = layout[index];
      return Column(children: [
        ListTile(
          dense: true,
          title: Text('${item['label']}'),
          leading: Switch(value: item['visible'] != false,
              onChanged: (x) => setState(() => item['visible'] = x)),
          trailing: SizedBox(width: 155, child: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(onPressed: index == 0 ? null : () => setState(() {
              final x = layout.removeAt(index); layout.insert(index - 1, x);
            }), icon: const Icon(Icons.arrow_upward)),
            IconButton(onPressed: index == layout.length - 1 ? null : () => setState(() {
              final x = layout.removeAt(index); layout.insert(index + 1, x);
            }), icon: const Icon(Icons.arrow_downward)),
            PopupMenuButton<String>(tooltip: 'جگہ', initialValue: '${item['align']}',
              onSelected: (x) => setState(() => item['align'] = x),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'right', child: Text('دائیں')),
                PopupMenuItem(value: 'center', child: Text('درمیان')),
                PopupMenuItem(value: 'left', child: Text('بائیں')),
              ]),
          ])),
        ),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Row(children: [
          const Text('فونٹ سائز: '),
          Expanded(child: Slider(min: 10, max: 30, divisions: 20,
            value: (item['size'] as num?)?.toDouble() ?? 13,
            label: '${((item['size'] as num?)?.toDouble() ?? 13).round()}',
            onChanged: (x) => setState(() => item['size'] = x))),
        ])),
        const Divider(height: 1),
      ]);
    }),
  ));

  Widget _questionCard(int index) {
    final q = questions[index];
    return Card(child: Padding(padding: const EdgeInsets.all(10), child: Column(children: [
      Row(children: [
        Expanded(child: Text('سوال کا خانہ ${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold))),
        IconButton(onPressed: questions.length == 1 ? null : () => setState(() => questions.removeAt(index)),
          icon: const Icon(Icons.delete_outline, color: Colors.red)),
      ]),
      TextField(controller: q.text, maxLines: null,
        decoration: const InputDecoration(labelText: 'مکمل سوال', hintText: 'مثلاً: السؤال الأول (الف) ...')),
      const SizedBox(height: 8),
      Row(children: [
        SizedBox(width: 85, child: TextField(controller: q.marks,
          keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'نمبر'))),
        const SizedBox(width: 8),
        Expanded(child: DropdownButtonFormField<String>(value: q.font,
          decoration: const InputDecoration(labelText: 'فونٹ'),
          items: paperFonts.keys.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(),
          onChanged: (x) => setState(() => q.font = x ?? paperFonts.keys.first))),
        const SizedBox(width: 8),
        SizedBox(width: 80, child: DropdownButtonFormField<double>(value: q.size,
          decoration: const InputDecoration(labelText: 'سائز'),
          items: [12,14,16,18,20,22,24].map((x) => DropdownMenuItem(value: x.toDouble(), child: Text('$x'))).toList(),
          onChanged: (x) => setState(() => q.size = x ?? 16))),
      ]),
    ])));
  }
}

class PaperPreviewPage extends StatefulWidget {
  final Map<String, dynamic> paper;
  final bool editable;
  const PaperPreviewPage({super.key, required this.paper, this.editable = true});
  @override
  State<PaperPreviewPage> createState() => _PaperPreviewPageState();
}

class _PaperPreviewPageState extends State<PaperPreviewPage> {
  bool busy = false;
  final GlobalKey previewKey = GlobalKey();
  void message(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  Future<void> export(bool pdf) async {
    setState(() => busy = true);
    try {
      if (pdf) { await PaperExporter.pdf(widget.paper, previewKey: previewKey); } else { await PaperExporter.word(widget.paper); }
    } catch (error) { if (mounted) message('${pdf ? 'PDF' : 'Word فائل'} تیار نہیں ہوئی: $error'); }
    finally { if (mounted) setState(() => busy = false); }
  }
  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl, child: Scaffold(
    appBar: AppBar(title: const Text('مکمل پرچہ'), actions: [
      if (widget.editable) IconButton(tooltip: 'ترمیم', icon: const Icon(Icons.edit), onPressed: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => PaperForm(row: widget.paper)));
        if (mounted) Navigator.pop(context);
      }),
    ]),
    body: ListView(padding: const EdgeInsets.all(12), children: [
      FutureBuilder<Widget>(future: PaperExporter.flutterPreview(widget.paper),
        builder: (_, snap) => snap.hasData
            ? RepaintBoundary(key: previewKey, child: snap.data!)
            : const Center(child: CircularProgressIndicator())),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: FilledButton.icon(onPressed: busy ? null : () => export(true), icon: const Icon(Icons.picture_as_pdf), label: const Text('PDF / WhatsApp'))),
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton.icon(onPressed: busy ? null : () => export(false), icon: const Icon(Icons.description), label: const Text('Word / WhatsApp'))),
      ]),
      if (busy) const Padding(
        padding: EdgeInsets.only(top: 12),
        child: Center(child: CircularProgressIndicator()),
      ),
    ]),
  ));
}
