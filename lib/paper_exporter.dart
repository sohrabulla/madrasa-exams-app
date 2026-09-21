import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import 'db.dart';

/* سابق exporter صرف تاریخی حوالہ کے لیے محفوظ ہے۔
class LegacyPaperExporterV2 {
  static const _fontAssets = <String, String>{
    'Jameel Noori Nastaleeq': 'JameelNooriNastaleeqKasheeda.ttf',
    'Al Qalam Quran Majeed': 'AlQalamQuranMajeed.ttf',
    'Lotus 2007': 'Lotus2007Bold.ttf',
    'AlFajr Bold': 'AlFajrBold.ttf',
  };

  static List<Map<String, dynamic>> sections(Map<String, dynamic> paper) {
    try {
      return (jsonDecode('${paper['sections_json']}') as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  static Future<Map<String, String>> _meta(Map<String, dynamic> paper) async {
    final db = await ExamDb.instance.database;
    final gradeRows = await db.query('grades',
        columns: ['name'], where: 'uuid=?', whereArgs: [paper['grade_uuid']], limit: 1);
    final subjectRows = await db.query('subjects',
        columns: ['name'], where: 'uuid=?', whereArgs: [paper['subject_uuid']], limit: 1);
    return {
      'madrasa': await ExamDb.instance.setting('madrasa_name', 'مدرسہ'),
      'address': await ExamDb.instance.setting('address'),
      'grade': gradeRows.isEmpty ? '' : '${gradeRows.first['name']}',
      'subject': subjectRows.isEmpty ? '' : '${subjectRows.first['name']}',
    };
  }

  static Future<Map<String, pw.Font>> _fonts() async {
    final result = <String, pw.Font>{};
    for (final entry in _fontAssets.entries) {
      result[entry.key] = pw.Font.ttf(await rootBundle.load(entry.value));
    }
    return result;
  }

  static pw.TextStyle _style(
    pw.Font font,
    List<pw.Font> fallbacks, {
    double size = 15,
    bool bold = false,
  }) =>
      pw.TextStyle(
        font: font,
        fontFallback: fallbacks,
        fontSize: size,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        lineSpacing: 3,
      );

  static pw.Widget _header(
    Map<String, dynamic> paper,
    Map<String, String> meta,
    pw.Font font,
    List<pw.Font> fallbacks,
  ) {
    final pattern = '${paper['pattern'] ?? 'current'}';
    final madrasa = meta['madrasa'] ?? '';
    final address = meta['address'] ?? '';
    final title = '${paper['title'] ?? ''}';
    final year = '${paper['academic_year'] ?? ''}';
    final grade = meta['grade'] ?? '';
    final subject = meta['subject'] ?? '';
    final date = '${paper['exam_date'] ?? ''}';
    final duration = '${paper['duration'] ?? ''}';
    final total = '${paper['total_marks'] ?? ''}';

    if (pattern == 'bukhari') {
      return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        pw.Text(madrasa,
            textAlign: pw.TextAlign.center,
            style: _style(font, fallbacks, size: 20, bold: true)),
        if (address.isNotEmpty)
          pw.Text(address,
              textAlign: pw.TextAlign.center,
              style: _style(font, fallbacks, size: 12)),
        pw.SizedBox(height: 4),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text('وقت: $duration', style: _style(font, fallbacks, size: 13)),
          pw.Text('$title  —  $year',
              style: _style(font, fallbacks, size: 16, bold: true)),
          pw.Text('کل نمبر: $total', style: _style(font, fallbacks, size: 13)),
        ]),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text('تاریخ: $date', style: _style(font, fallbacks, size: 12)),
          pw.Text('درجہ: $grade', style: _style(font, fallbacks, size: 12)),
          pw.Text('مضمون: $subject', style: _style(font, fallbacks, size: 12)),
        ]),
        pw.Divider(thickness: 1.2),
      ]);
    }

    if (pattern == 'tarjuma') {
      final firstInstruction = sections(paper)
          .map((x) => '${x['instruction'] ?? ''}'.trim())
          .firstWhere((x) => x.isNotEmpty, orElse: () => '');
      return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        pw.Text(madrasa,
            textAlign: pw.TextAlign.center,
            style: _style(font, fallbacks, size: 25, bold: true)),
        if (address.isNotEmpty)
          pw.Text(address,
              textAlign: pw.TextAlign.center,
              style: _style(font, fallbacks, size: 13)),
        pw.SizedBox(height: 4),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text('امتحان: $title', style: _style(font, fallbacks, size: 14)),
          pw.Text('تعلیمی سال: $year', style: _style(font, fallbacks, size: 14)),
          pw.Text('درجہ: $grade', style: _style(font, fallbacks, size: 14)),
        ]),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text('کل وقت: $duration', style: _style(font, fallbacks, size: 13)),
          pw.Text('پرچہ: $subject', style: _style(font, fallbacks, size: 15, bold: true)),
          pw.Text('کل نمبر: $total', style: _style(font, fallbacks, size: 13)),
        ]),
        if (firstInstruction.isNotEmpty) ...[
          pw.SizedBox(height: 4),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: pw.BoxDecoration(border: pw.Border.all(width: .8)),
            child: pw.Text('ملاحظہ: $firstInstruction',
                textAlign: pw.TextAlign.center,
                style: _style(font, fallbacks, size: 14, bold: true)),
          ),
        ],
        pw.Divider(thickness: 1.4),
      ]);
    }

    return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
      pw.Text(madrasa,
          textAlign: pw.TextAlign.center,
          style: _style(font, fallbacks, size: 20, bold: true)),
      if (address.isNotEmpty)
        pw.Text(address,
            textAlign: pw.TextAlign.center,
            style: _style(font, fallbacks, size: 13)),
      pw.Text('$title   تعلیمی سال: $year',
          textAlign: pw.TextAlign.center,
          style: _style(font, fallbacks, size: 17, bold: true)),
      pw.Text('درجہ: $grade   مضمون: $subject',
          textAlign: pw.TextAlign.center,
          style: _style(font, fallbacks, size: 13)),
      pw.Text('تاریخ: $date   وقت: $duration   کل نمبر: $total',
          textAlign: pw.TextAlign.center,
          style: _style(font, fallbacks, size: 13)),
      pw.Divider(),
    ]);
  }

  static List<pw.Widget> _body(
    Map<String, dynamic> paper,
    Map<String, pw.Font> fonts,
    List<pw.Font> fallbacks,
  ) {
    final pattern = '${paper['pattern'] ?? 'current'}';
    final allSections = sections(paper);
    return allSections.asMap().entries.map((entry) {
      final section = entry.value;
      final font = fonts['${section['font']}'] ?? fonts.values.first;
      final size = (section['size'] as num?)?.toDouble() ?? 16;
      final questions = section['questions'] as List? ?? const [];
      final instruction = '${section['instruction'] ?? ''}'.trim();
      final hideFirstInstruction = pattern == 'tarjuma' && entry.key == 0;
      return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        if ('${section['title'] ?? ''}'.trim().isNotEmpty)
          pw.Text('${section['title']}',
              textAlign: pw.TextAlign.right,
              style: _style(font, fallbacks, size: size + 1, bold: true)),
        if (instruction.isNotEmpty && !hideFirstInstruction)
          pw.Text(instruction,
              textAlign: pw.TextAlign.right,
              style: _style(font, fallbacks, size: 13, bold: pattern == 'bukhari')),
        ...List.generate(questions.length, (index) {
          final question = Map<String, dynamic>.from(questions[index] as Map);
          final marks = '${question['marks'] ?? ''}'.trim();
          return pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 4),
            child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              if (marks.isNotEmpty)
                pw.Text('($marks)  ', style: _style(font, fallbacks, size: size - 1)),
              pw.Expanded(
                child: pw.Text('${index + 1}۔ ${question['text'] ?? ''}',
                    textAlign: pw.TextAlign.right,
                    style: _style(font, fallbacks, size: size)),
              ),
            ]),
          );
        }),
        pw.SizedBox(height: 5),
      ]);
    }).toList();
  }

  static Future<void> pdf(Map<String, dynamic> paper) async {
    final fonts = await _fonts();
    final base = fonts['Jameel Noori Nastaleeq']!;
    final fallbacks = fonts.values.toList();
    final meta = await _meta(paper);
    final document = pw.Document(
      theme: pw.ThemeData.withFont(base: base, bold: base, fontFallback: fallbacks),
    );
    document.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(28, 22, 28, 24),
      textDirection: pw.TextDirection.rtl,
      build: (_) => [
        _header(paper, meta, base, fallbacks),
        ..._body(paper, fonts, fallbacks),
        pw.Align(
          alignment: pw.Alignment.center,
          child: pw.Text('وفقکم اللہ', style: _style(base, fallbacks, size: 13)),
        ),
      ],
    ));
    final bytes = await document.save();
    if (bytes.isEmpty) throw Exception('PDF کا مواد خالی ہے۔');
    final file = File('${Directory.systemTemp.path}/${_fileName(paper, 'pdf')}');
    await file.writeAsBytes(bytes, flush: true);
    if (!await file.exists() || await file.length() == 0) {
      throw Exception('PDF فائل محفوظ نہیں ہوئی۔');
    }
    await Share.shareXFiles([XFile(file.path)], subject: '${paper['title'] ?? 'سوالیہ پرچہ'}');
  }

  static String _fileName(Map<String, dynamic> paper, String extension) {
    final raw = '${paper['title'] ?? 'Question_Paper'}'.trim();
    final safe = raw.replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
    return '${safe.isEmpty ? 'Question_Paper' : safe}_${DateTime.now().millisecondsSinceEpoch}.$extension';
  }

  static String _esc(dynamic value) => '$value'
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  static String _paragraph(String text,
          {bool bold = false, int size = 28, String align = 'right'}) =>
      '<w:p><w:pPr><w:bidi/><w:jc w:val="$align"/></w:pPr><w:r><w:rPr><w:rtl/><w:rFonts w:ascii="Jameel Noori Nastaleeq" w:hAnsi="Jameel Noori Nastaleeq" w:cs="Jameel Noori Nastaleeq"/><w:sz w:val="$size"/>${bold ? '<w:b/>' : ''}</w:rPr><w:t xml:space="preserve">${_esc(text)}</w:t></w:r></w:p>';

  static Future<void> word(Map<String, dynamic> paper) async {
    final meta = await _meta(paper);
    final pattern = '${paper['pattern'] ?? 'current'}';
    final body = StringBuffer();
    body.write(_paragraph(meta['madrasa'] ?? '', bold: true, size: pattern == 'tarjuma' ? 44 : 36, align: 'center'));
    if ((meta['address'] ?? '').isNotEmpty) {
      body.write(_paragraph(meta['address']!, size: 25, align: 'center'));
    }
    body.write(_paragraph('${paper['title']} — تعلیمی سال: ${paper['academic_year']}', bold: true, size: 32, align: 'center'));
    body.write(_paragraph('درجہ: ${meta['grade']}    مضمون: ${meta['subject']}    تاریخ: ${paper['exam_date']}', size: 26, align: 'center'));
    body.write(_paragraph('وقت: ${paper['duration']}    کل نمبر: ${paper['total_marks']}', size: 26, align: 'center'));
    for (final section in sections(paper)) {
      final size = ((section['size'] as num?)?.toInt() ?? 16) * 2;
      body.write(_paragraph('${section['title'] ?? ''}', bold: true, size: size));
      if ('${section['instruction'] ?? ''}'.trim().isNotEmpty) {
        body.write(_paragraph('${section['instruction']}', bold: pattern != 'current', size: 26));
      }
      final questions = section['questions'] as List? ?? const [];
      for (var index = 0; index < questions.length; index++) {
        final question = Map<String, dynamic>.from(questions[index] as Map);
        body.write(_paragraph('${index + 1}۔ ${question['text'] ?? ''}       (${question['marks'] ?? ''})', size: size));
      }
    }
    body.write(_paragraph('وفقکم اللہ', size: 26, align: 'center'));
    final document = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>$body<w:sectPr><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="700" w:right="700" w:bottom="700" w:left="700"/></w:sectPr></w:body></w:document>';
    const types = '<?xml version="1.0" encoding="UTF-8"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>';
    const relationships = '<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>';
    final archive = Archive();
    void add(String name, String value) {
      final bytes = utf8.encode(value);
      archive.addFile(ArchiveFile(name, bytes.length, bytes));
    }
    add('[Content_Types].xml', types);
    add('_rels/.rels', relationships);
    add('word/document.xml', document);
    final bytes = ZipEncoder().encode(archive);
    if (bytes == null || bytes.isEmpty) throw Exception('Word فائل تیار نہیں ہوئی۔');
    final file = File('${Directory.systemTemp.path}/${_fileName(paper, 'docx')}');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([XFile(file.path)], subject: '${paper['title'] ?? 'سوالیہ پرچہ'}');
  }
}

*/
/// محفوظ PDF/Word exporter: خالی فہرست سے `.first` استعمال نہیں کرتا۔
class PaperExporter {
  static const assets = <String, String>{
    'Jameel Noori Nastaleeq': 'JameelNooriNastaleeqKasheeda.ttf',
    'Al Qalam Quran Majeed': 'AlQalamQuranMajeed.ttf',
    'Lotus 2007': 'Lotus2007Bold.ttf',
    'AlFajr Bold': 'AlFajrBold.ttf',
  };

  static List<Map<String, dynamic>> _list(dynamic raw) {
    try {
      final value = raw is String ? jsonDecode(raw) : raw;
      if (value is! List) return [];
      return value.whereType<Map>().map((x) => Map<String, dynamic>.from(x)).toList();
    } catch (_) { return []; }
  }

  static List<Map<String, dynamic>> _questions(Map<String, dynamic> paper) {
    final source = _list(paper['sections_json']);
    final result = <Map<String, dynamic>>[];
    for (final item in source) {
      if (item['questions'] is List) {
        for (final raw in item['questions'] as List) {
          if (raw is! Map) continue;
          final q = Map<String, dynamic>.from(raw);
          q['font'] ??= item['font']; q['size'] ??= item['size'];
          result.add(q);
        }
      } else { result.add(item); }
    }
    return result;
  }

  static List<Map<String, dynamic>> _layout(Map<String, dynamic> paper) {
    final saved = _list(paper['layout_json']);
    if (saved.isNotEmpty) return saved;
    return [
      {'id':'madrasa','label':'مدرسہ کا نام','visible':true,'align':'center','size':22.0},
      {'id':'address','label':'مدرسہ کا پتہ','visible':true,'align':'center','size':13.0},
      {'id':'title','label':'امتحان / پرچہ','visible':true,'align':'center','size':17.0},
      {'id':'year','label':'تعلیمی سال','visible':true,'align':'right','size':13.0},
      {'id':'grade','label':'درجہ','visible':true,'align':'right','size':13.0},
      {'id':'subject','label':'مضمون','visible':true,'align':'right','size':13.0},
      {'id':'date','label':'تاریخ','visible':true,'align':'left','size':13.0},
      {'id':'duration','label':'وقت','visible':true,'align':'left','size':13.0},
      {'id':'total','label':'کل نمبر','visible':true,'align':'left','size':13.0},
    ];
  }

  static Future<Map<String, String>> _meta(Map<String, dynamic> paper) async {
    final db = await ExamDb.instance.database;
    final grades = await db.query('grades', columns:['name'], where:'uuid=?', whereArgs:[paper['grade_uuid']], limit:1);
    final subjects = await db.query('subjects', columns:['name'], where:'uuid=?', whereArgs:[paper['subject_uuid']], limit:1);
    return {
      'madrasa': await ExamDb.instance.setting('madrasa_name', 'مدرسہ'),
      'address': await ExamDb.instance.setting('address'),
      'title': '${paper['title'] ?? ''}', 'year': '${paper['academic_year'] ?? ''}',
      'grade': grades.isEmpty ? '' : '${grades[0]['name']}',
      'subject': subjects.isEmpty ? '' : '${subjects[0]['name']}',
      'date': '${paper['exam_date'] ?? ''}', 'duration': '${paper['duration'] ?? ''}',
      'total': '${paper['total_marks'] ?? ''}',
    };
  }

  static String _fieldText(Map<String, dynamic> item, Map<String, String> meta) {
    final id = '${item['id']}'; final value = meta[id] ?? '';
    if (id == 'madrasa' || id == 'address' || id == 'title') return value;
    return '${item['label'] ?? ''}: $value';
  }

  static TextAlign _flutterAlign(String value) => value == 'left'
      ? TextAlign.left : value == 'center' ? TextAlign.center : TextAlign.right;
  static pw.TextAlign _pdfAlign(String value) => value == 'left'
      ? pw.TextAlign.left : value == 'center' ? pw.TextAlign.center : pw.TextAlign.right;

  static Future<Widget> flutterPreview(Map<String, dynamic> paper) async {
    final meta = await _meta(paper);
    final fields = _layout(paper).where((x) => x['visible'] != false);
    final questions = _questions(paper);
    return Card(color: Colors.white, child: Padding(padding: const EdgeInsets.all(16), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...fields.map((x) => Text(_fieldText(x, meta),
          textAlign: _flutterAlign('${x['align'] ?? 'right'}'),
          style: TextStyle(color: Colors.black, fontSize:(x['size'] as num?)?.toDouble() ?? 13,
            fontWeight: '${x['id']}' == 'madrasa' || '${x['id']}' == 'title' ? FontWeight.bold : FontWeight.normal))),
        const Divider(color: Colors.black),
        if ('${paper['instructions'] ?? ''}'.trim().isNotEmpty)
          Text('ہدایات: ${paper['instructions']}', style: const TextStyle(color:Colors.black,fontSize:16,fontWeight:FontWeight.bold)),
        ...questions.map((q) => Padding(padding: const EdgeInsets.symmetric(vertical:5), child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children:[
            if ('${q['marks'] ?? ''}'.trim().isNotEmpty) Text('(${q['marks']})  ', style: const TextStyle(color:Colors.black)),
            Expanded(child: Text('${q['text'] ?? ''}', style: TextStyle(color:Colors.black,fontSize:(q['size'] as num?)?.toDouble() ?? 16))),
          ]))),
        if ('${paper['closing_text'] ?? ''}'.trim().isNotEmpty)
          Text('${paper['closing_text']}', textAlign:TextAlign.center, style:const TextStyle(color:Colors.black,fontSize:16)),
      ],
    )));
  }

  static Future<Map<String, pw.Font>> _loadFonts() async {
    final result = <String, pw.Font>{};
    for (final entry in assets.entries) {
      try { result[entry.key] = pw.Font.ttf(await rootBundle.load(entry.value)); } catch (_) {}
    }
    if (!result.containsKey('Jameel Noori Nastaleeq')) {
      throw Exception('JameelNooriNastaleeqKasheeda.ttf فونٹ دستیاب نہیں۔');
    }
    return result;
  }

  static Future<void> pdf(Map<String, dynamic> paper) async {
    final fonts = await _loadFonts();
    final base = fonts['Jameel Noori Nastaleeq']!;
    final meta = await _meta(paper);
    final fields = _layout(paper).where((x) => x['visible'] != false).toList();
    final questions = _questions(paper);
    final document = pw.Document();
    document.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.fromLTRB(28,22,28,24),
      textDirection: pw.TextDirection.rtl,
      build: (_) => [
        ...fields.map((x) => pw.Text(_fieldText(x, meta),
          textAlign:_pdfAlign('${x['align'] ?? 'right'}'),
          style:pw.TextStyle(font:base,fontSize:(x['size'] as num?)?.toDouble() ?? 13,
            fontWeight:'${x['id']}' == 'madrasa' || '${x['id']}' == 'title' ? pw.FontWeight.bold : pw.FontWeight.normal))),
        pw.Divider(color:PdfColors.black),
        if ('${paper['instructions'] ?? ''}'.trim().isNotEmpty)
          pw.Text('ہدایات: ${paper['instructions']}', textAlign:pw.TextAlign.right,
            style:pw.TextStyle(font:base,fontSize:15,fontWeight:pw.FontWeight.bold)),
        ...questions.map((q) {
          final selected = fonts['${q['font']}'] ?? base;
          final marks = '${q['marks'] ?? ''}'.trim();
          return pw.Padding(padding:const pw.EdgeInsets.symmetric(vertical:4), child:pw.Row(
            crossAxisAlignment:pw.CrossAxisAlignment.start, children:[
              if (marks.isNotEmpty) pw.Text('($marks)  ',style:pw.TextStyle(font:base,fontSize:13)),
              pw.Expanded(child:pw.Text('${q['text'] ?? ''}',textAlign:pw.TextAlign.right,
                style:pw.TextStyle(font:selected,fontSize:(q['size'] as num?)?.toDouble() ?? 16))),
            ]));
        }),
        if ('${paper['closing_text'] ?? ''}'.trim().isNotEmpty)
          pw.Text('${paper['closing_text']}',textAlign:pw.TextAlign.center,style:pw.TextStyle(font:base,fontSize:14)),
      ],
    ));
    final bytes = await document.save();
    if (bytes.isEmpty) throw Exception('PDF خالی تیار ہوئی۔');
    final file = File('${Directory.systemTemp.path}/${_name(paper,'pdf')}');
    await file.writeAsBytes(bytes,flush:true);
    if (!await file.exists() || await file.length() < 10) throw Exception('PDF محفوظ نہیں ہوئی۔');
    await Share.shareXFiles([XFile(file.path)],subject:'${paper['title'] ?? 'سوالیہ پرچہ'}');
  }

  static String _name(Map<String,dynamic> paper,String extension) {
    final raw='${paper['title'] ?? 'Question_Paper'}';
    final safe=raw.replaceAll(RegExp(r'[\\/:*?"<>|\s]+'),'_');
    return '${safe.isEmpty ? 'Question_Paper' : safe}_${DateTime.now().millisecondsSinceEpoch}.$extension';
  }
  static String _esc(dynamic x)=>'$x'.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;');
  static String _p(String text,{bool bold=false,int size=28,String align='right'})=>
    '<w:p><w:pPr><w:bidi/><w:jc w:val="$align"/></w:pPr><w:r><w:rPr><w:rtl/><w:sz w:val="$size"/>${bold?'<w:b/>':''}</w:rPr><w:t xml:space="preserve">${_esc(text)}</w:t></w:r></w:p>';

  static Future<void> word(Map<String,dynamic> paper) async {
    final meta=await _meta(paper); final body=StringBuffer();
    for(final item in _layout(paper).where((x)=>x['visible']!=false)) {
      final align='${item['align']}'=='left'?'left':'${item['align']}'=='center'?'center':'right';
      body.write(_p(_fieldText(item,meta),align:align,size:(((item['size'] as num?)?.toDouble()??13)*2).round(),bold:'${item['id']}'=='madrasa'||'${item['id']}'=='title'));
    }
    if('${paper['instructions']??''}'.trim().isNotEmpty) body.write(_p('ہدایات: ${paper['instructions']}',bold:true,size:30));
    for(final q in _questions(paper)) body.write(_p('${q['text']??''}       ${'${q['marks']??''}'.trim().isEmpty?'':'(${q['marks']})'}',size:(((q['size'] as num?)?.toDouble()??16)*2).round()));
    if('${paper['closing_text']??''}'.trim().isNotEmpty) body.write(_p('${paper['closing_text']}',align:'center',size:28));
    final document='<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>$body<w:sectPr><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="700" w:right="700" w:bottom="700" w:left="700"/></w:sectPr></w:body></w:document>';
    const types='<?xml version="1.0" encoding="UTF-8"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>';
    const rels='<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>';
    final archive=Archive(); void add(String n,String v){final b=utf8.encode(v);archive.addFile(ArchiveFile(n,b.length,b));}
    add('[Content_Types].xml',types);add('_rels/.rels',rels);add('word/document.xml',document);
    final bytes=ZipEncoder().encode(archive);if(bytes==null||bytes.isEmpty)throw Exception('Word فائل تیار نہیں ہوئی۔');
    final file=File('${Directory.systemTemp.path}/${_name(paper,'docx')}');await file.writeAsBytes(bytes,flush:true);
    await Share.shareXFiles([XFile(file.path)],subject:'${paper['title']??'سوالیہ پرچہ'}');
  }
}
