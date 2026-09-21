/*
 * سوالیہ پرچہ ماڈیول کا مکمل نیا قابل ترتیب ورژن paper_builder.dart میں ہے۔
 * یہ export پرانی imports کو برقرار رکھتا ہے۔
 */
export 'paper_builder.dart';
/*
import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import 'db.dart';
import 'paper_exporter.dart';

const paperFonts=<String,String>{
  'Jameel Noori Nastaleeq':'JameelNooriNastaleeqKasheeda.ttf',
  'Al Qalam Quran Majeed':'AlQalamQuranMajeed.ttf',
  'Lotus 2007':'Lotus2007Bold.ttf',
  'AlFajr Bold':'AlFajrBold.ttf'
};

const paperPatterns = <String, String>{
  'current': 'موجودہ سادہ پیٹرن',
  'bukhari': 'بخاری طرز',
  'tarjuma': 'ترجمہ طرز',
};

class PapersPage extends StatefulWidget{const PapersPage({super.key});@override State<PapersPage> createState()=>_PapersPageState();}
class _PapersPageState extends State<PapersPage> {
  List<Map<String, dynamic>> rows = [];

  @override
  void initState() {
    super.initState();
    load();
  }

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
              await Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const PaperForm()));
              await load();
            },
            icon: const Icon(Icons.add),
            label: const Text('نیا پرچہ'),
          ),
          body: rows.isEmpty
              ? const Center(child: Text('کوئی سوالیہ پرچہ موجود نہیں۔'))
              : ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: rows.length,
                  itemBuilder: (_, i) {
                    final x = rows[i];
                    return Card(
                      child: ListTile(
                        onTap: () async {
                          await Navigator.push(context,
                              MaterialPageRoute(builder: (_) => PaperForm(row: x)));
                          await load();
                        },
                        title: Text('${x['title']}',
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                        subtitle:
                            Text('${x['academic_year']} — ${x['exam_date']}'),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) async {
                            if (action == 'edit') {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => PaperForm(row: x)),
                              );
                            }
                            if (action == 'pdf') {
                              try {
                                await PaperExporter.pdf(x);
                              } catch (error) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('PDF تیار نہیں ہوئی: $error')),
                                  );
                                }
                              }
                            }
                            if (action == 'word') {
                              try {
                                await PaperExporter.word(x);
                              } catch (error) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Word فائل تیار نہیں ہوئی: $error')),
                                  );
                                }
                              }
                            }
                            if (action == 'delete') {
                              final db = await ExamDb.instance.database;
                              await db.delete('papers',
                                  where: 'uuid=?', whereArgs: [x['uuid']]);
                            }
                            await load();
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                                value: 'edit', child: Text('ترمیم')),
                            PopupMenuItem(
                                value: 'pdf', child: Text('PDF / WhatsApp')),
                            PopupMenuItem(
                                value: 'word', child: Text('Word / WhatsApp')),
                            PopupMenuItem(
                                value: 'delete', child: Text('حذف')),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      );
}

class SectionDraft{
  final title=TextEditingController(),instruction=TextEditingController();
  String font='Jameel Noori Nastaleeq';double size=16;final questions=<QuestionDraft>[];
  SectionDraft(){questions.add(QuestionDraft());}
  SectionDraft.from(Map<String,dynamic>x){title.text='${x['title']??''}';instruction.text='${x['instruction']??''}';font='${x['font']??'Jameel Noori Nastaleeq'}';size=double.tryParse('${x['size']??16}')??16;for(final q in(x['questions'] as List? ?? const [])){questions.add(QuestionDraft.from(Map<String,dynamic>.from(q as Map)));}if(questions.isEmpty)questions.add(QuestionDraft());}
  Map<String,dynamic> json()=>{'title':title.text.trim(),'instruction':instruction.text.trim(),'font':font,'size':size,'questions':questions.map((x)=>x.json()).toList()};
}
class QuestionDraft{final text=TextEditingController(),marks=TextEditingController();QuestionDraft();QuestionDraft.from(Map<String,dynamic>x){text.text='${x['text']??''}';marks.text='${x['marks']??''}';}Map<String,dynamic>json()=>{'text':text.text.trim(),'marks':marks.text.trim()};}

class PaperForm extends StatefulWidget{final Map<String,dynamic>? row;const PaperForm({super.key,this.row});@override State<PaperForm> createState()=>_PaperFormState();}
class _PaperFormState extends State<PaperForm>{
  final title=TextEditingController(),year=TextEditingController(),date=TextEditingController(text:todayText()),duration=TextEditingController(),total=TextEditingController();List<Map<String,dynamic>> grades=[],subjects=[];String grade='',subject='',pattern='current';final sections=<SectionDraft>[];
  @override void initState(){super.initState();final x=widget.row;if(x!=null){title.text='${x['title']}';year.text='${x['academic_year']}';date.text='${x['exam_date']}';duration.text='${x['duration']}';total.text='${x['total_marks']}';grade='${x['grade_uuid']}';subject='${x['subject_uuid']}';pattern=paperPatterns.containsKey('${x['pattern']}')?'${x['pattern']}':'current';try{for(final s in jsonDecode('${x['sections_json']}')as List){sections.add(SectionDraft.from(Map<String,dynamic>.from(s as Map)));}}catch(_){}}if(sections.isEmpty)sections.add(SectionDraft());load();}
  Future<void> load()async{grades=await ExamDb.instance.grades();if(year.text.isEmpty)year.text=await ExamDb.instance.setting('academic_year');if(grade.isEmpty&&grades.isNotEmpty)grade='${grades.first['uuid']}';subjects=grade.isEmpty?[]:await ExamDb.instance.subjects(grade);if(subjects.isNotEmpty&&!subjects.any((x)=>'${x['uuid']}'==subject))subject='${subjects.first['uuid']}';if(mounted)setState((){});}
  Future<void> changeGrade(String x)async{grade=x;subjects=await ExamDb.instance.subjects(x);subject=subjects.isEmpty?'':'${subjects.first['uuid']}';setState((){});}
  Future<void> save()async{if(title.text.trim().isEmpty||grade.isEmpty||subject.isEmpty)return;await ExamDb.instance.savePaper(currentPaper());if(mounted)Navigator.pop(context);}
  @override Widget build(BuildContext context)=>Directionality(textDirection:TextDirection.rtl,child:Scaffold(appBar:AppBar(title:Text(widget.row==null?'نیا سوالیہ پرچہ':'پرچہ میں ترمیم')),body:ListView(padding:const EdgeInsets.all(12),children:[TextField(controller:title,decoration:const InputDecoration(labelText:'پرچہ / امتحان کا عنوان *')),const SizedBox(height:8),DropdownButtonFormField<String>(value:pattern,decoration:const InputDecoration(labelText:'پرچہ کا پیٹرن'),items:paperPatterns.entries.map((x)=>DropdownMenuItem(value:x.key,child:Text(x.value))).toList(),onChanged:(x)=>setState(()=>pattern=x??'current')),const SizedBox(height:8),TextField(controller:year,decoration:const InputDecoration(labelText:'تعلیمی سال')),const SizedBox(height:8),Row(children:[Expanded(child:DropdownButtonFormField<String>(value:grade.isEmpty?null:grade,decoration:const InputDecoration(labelText:'درجہ'),items:grades.map((x)=>DropdownMenuItem(value:'${x['uuid']}',child:Text('${x['name']}'))).toList(),onChanged:(x){if(x!=null)changeGrade(x);})),const SizedBox(width:8),Expanded(child:DropdownButtonFormField<String>(value:subject.isEmpty?null:subject,decoration:const InputDecoration(labelText:'مضمون'),items:subjects.map((x)=>DropdownMenuItem(value:'${x['uuid']}',child:Text('${x['name']}'))).toList(),onChanged:(x)=>setState(()=>subject=x??'')))]),const SizedBox(height:8),Row(children:[Expanded(child:TextField(controller:date,decoration:const InputDecoration(labelText:'تاریخ'))),const SizedBox(width:8),Expanded(child:TextField(controller:duration,decoration:const InputDecoration(labelText:'وقت'))),const SizedBox(width:8),Expanded(child:TextField(controller:total,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'کل نمبر')))]),const SizedBox(height:10),...List.generate(sections.length,(i)=>sectionCard(i)),OutlinedButton.icon(onPressed:()=>setState(()=>sections.add(SectionDraft())),icon:const Icon(Icons.add),label:const Text('نیا حصہ شامل کریں')),FilledButton.icon(onPressed:save,icon:const Icon(Icons.save),label:const Text('پرچہ محفوظ کریں')),if(widget.row!=null)Row(children:[Expanded(child:OutlinedButton.icon(onPressed:()=>exportPdf(),icon:const Icon(Icons.picture_as_pdf),label:const Text('PDF / WhatsApp'))),const SizedBox(width:8),Expanded(child:OutlinedButton.icon(onPressed:()=>exportWord(),icon:const Icon(Icons.description),label:const Text('Word / WhatsApp')))])])));
  Widget sectionCard(int i){final s=sections[i];return Card(child:Padding(padding:const EdgeInsets.all(10),child:Column(children:[Row(children:[Expanded(child:Text('حصہ ${i+1}',style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold))),if(sections.length>1)IconButton(onPressed:()=>setState(()=>sections.removeAt(i)),icon:const Icon(Icons.delete,color:Colors.red))]),TextField(controller:s.title,decoration:const InputDecoration(labelText:'حصہ کا عنوان')),const SizedBox(height:8),TextField(controller:s.instruction,decoration:const InputDecoration(labelText:'ہدایات')),const SizedBox(height:8),Row(children:[Expanded(child:DropdownButtonFormField<String>(value:s.font,decoration:const InputDecoration(labelText:'فونٹ'),items:paperFonts.keys.map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(x)=>setState(()=>s.font=x??paperFonts.keys.first))),const SizedBox(width:8),Expanded(child:DropdownButtonFormField<double>(value:s.size,decoration:const InputDecoration(labelText:'سائز'),items:[12,14,16,18,20,22,24].map((x)=>DropdownMenuItem(value:x.toDouble(),child:Text('$x'))).toList(),onChanged:(x)=>setState(()=>s.size=x??16)))]),...List.generate(s.questions.length,(q)=>Padding(padding:const EdgeInsets.only(top:8),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('${q+1}۔ ',style:const TextStyle(fontSize:18)),Expanded(child:TextField(controller:s.questions[q].text,maxLines:null,decoration:const InputDecoration(labelText:'سوال'))),const SizedBox(width:6),SizedBox(width:75,child:TextField(controller:s.questions[q].marks,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'نمبر'))),IconButton(onPressed:s.questions.length==1?null:()=>setState(()=>s.questions.removeAt(q)),icon:const Icon(Icons.remove_circle_outline))]))),TextButton.icon(onPressed:()=>setState(()=>s.questions.add(QuestionDraft())),icon:const Icon(Icons.add),label:const Text('سوال شامل کریں'))])));}
  Map<String,dynamic> currentPaper()=>{'uuid':widget.row?['uuid']??const Uuid().v4(),'title':title.text.trim(),'academic_year':year.text.trim(),'grade_uuid':grade,'subject_uuid':subject,'exam_date':date.text.trim(),'duration':duration.text.trim(),'total_marks':total.text.trim(),'pattern':pattern,'sections_json':jsonEncode(sections.map((x)=>x.json()).toList()),'created_at':widget.row?['created_at']??nowStamp(),'updated_at':nowStamp()};
  Future<void> saveWithoutClose()=>ExamDb.instance.savePaper(currentPaper());
  Future<void> exportPdf() async {try{await saveWithoutClose();await PaperExporter.pdf(currentPaper());}catch(error){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('PDF تیار نہیں ہوئی: $error')));}}
  Future<void> exportWord() async {try{await saveWithoutClose();await PaperExporter.word(currentPaper());}catch(error){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Word فائل تیار نہیں ہوئی: $error')));}}
}

class LegacyPaperExporter{
  static List<Map<String,dynamic>> sections(Map<String,dynamic>x){try{return(jsonDecode('${x['sections_json']}')as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();}catch(_){return[];}}
  static Future<String> header(Map<String,dynamic>x)async{final madrasa=await ExamDb.instance.setting('madrasa_name','مدرسہ');final address=await ExamDb.instance.setting('address');return '$madrasa\n$address\n${x['title']}   تعلیمی سال: ${x['academic_year']}\nتاریخ: ${x['exam_date']}   وقت: ${x['duration']}   کل نمبر: ${x['total_marks']}';}
  static Future<void> pdf(Map<String,dynamic>x)async{final doc=pw.Document();final fonts=<String,pw.Font>{};for(final e in paperFonts.entries){fonts[e.key]=pw.Font.ttf(await rootBundle.load(e.value));}final head=await header(x);doc.addPage(pw.MultiPage(pageFormat:PdfPageFormat.a4,margin:const pw.EdgeInsets.all(28),theme:pw.ThemeData.withFont(base:fonts['Jameel Noori Nastaleeq']!),build:(_)=>[pw.Directionality(textDirection:pw.TextDirection.rtl,child:pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.stretch,children:[pw.Text(head,textAlign:pw.TextAlign.center,style:pw.TextStyle(fontSize:17,fontWeight:pw.FontWeight.bold)),pw.Divider(),...sections(x).map((s){final font=fonts['${s['font']}']??fonts.values.first;final questions=(s['questions'] as List? ?? const []);return pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.stretch,children:[pw.Text('${s['title']}',style:pw.TextStyle(font:font,fontSize:(s['size']as num?)?.toDouble()??16,fontWeight:pw.FontWeight.bold)),if('${s['instruction']??''}'.isNotEmpty)pw.Text('${s['instruction']}',style:pw.TextStyle(font:font,fontSize:13)),...List.generate(questions.length,(i){final q=Map<String,dynamic>.from(questions[i]as Map);return pw.Padding(padding:const pw.EdgeInsets.symmetric(vertical:5),child:pw.Row(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[pw.Text('(${q['marks']})  ',style:pw.TextStyle(font:font,fontSize:14)),pw.Expanded(child:pw.Text('${i+1}۔ ${q['text']}',style:pw.TextStyle(font:font,fontSize:(s['size']as num?)?.toDouble()??16))) ]));}),pw.SizedBox(height:8)]);})]))]));final file=File('${Directory.systemTemp.path}/Question_Paper_${DateTime.now().millisecondsSinceEpoch}.pdf');await file.writeAsBytes(await doc.save());await Share.shareXFiles([XFile(file.path)],subject:'سوالیہ پرچہ',text:'سوالیہ پرچہ PDF');}
  static String esc(dynamic v)=>'$v'.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;');
  static String para(String text,{bool bold=false,int size=28})=>'<w:p><w:pPr><w:bidi/></w:pPr><w:r><w:rPr><w:rtl/><w:sz w:val="$size"/>${bold?'<w:b/>':''}</w:rPr><w:t xml:space="preserve">${esc(text)}</w:t></w:r></w:p>';
  static Future<void> word(Map<String,dynamic>x)async{final body=StringBuffer();for(final line in(await header(x)).split('\n')){body.write(para(line,bold:true,size:32));}body.write('<w:p><w:r><w:br/></w:r></w:p>');for(final s in sections(x)){body.write(para('${s['title']}',bold:true,size:((s['size']as num?)?.toInt()??16)*2));if('${s['instruction']??''}'.isNotEmpty)body.write(para('${s['instruction']}',size:26));final qs=s['questions'] as List? ?? const [];for(var i=0;i<qs.length;i++){final q=Map<String,dynamic>.from(qs[i]as Map);body.write(para('${i+1}۔ ${q['text']}                         (${q['marks']})',size:((s['size']as num?)?.toInt()??16)*2));}}final document='<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>${body.toString()}<w:sectPr><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="900" w:right="900" w:bottom="900" w:left="900"/></w:sectPr></w:body></w:document>';const types='<?xml version="1.0" encoding="UTF-8"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>';const rels='<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>';final a=Archive();void add(String n,String v){final b=utf8.encode(v);a.addFile(ArchiveFile(n,b.length,b));}add('[Content_Types].xml',types);add('_rels/.rels',rels);add('word/document.xml',document);final bytes=ZipEncoder().encode(a);if(bytes==null)throw Exception('Word فائل تیار نہیں ہوئی');final file=File('${Directory.systemTemp.path}/Question_Paper_${DateTime.now().millisecondsSinceEpoch}.docx');await file.writeAsBytes(bytes);await Share.shareXFiles([XFile(file.path)],subject:'سوالیہ پرچہ',text:'سوالیہ پرچہ Word فائل');}
}
*/
