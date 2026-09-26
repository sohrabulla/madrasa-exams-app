import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import 'db.dart';

String gradeName(List<Map<String,dynamic>> grades,dynamic id){final x=grades.where((e)=>'${e['uuid']}'=='$id').toList();return x.isEmpty?'': '${x.first['name']}';}

class ExamsPage extends StatefulWidget{const ExamsPage({super.key});@override State<ExamsPage> createState()=>_ExamsPageState();}
class _ExamsPageState extends State<ExamsPage>{
  List<Map<String,dynamic>> exams=[],grades=[];String year='',grade='';
  @override void initState(){super.initState();load();}
  Future<void> load()async{grades=await ExamDb.instance.grades();exams=await ExamDb.instance.exams(year:year.isEmpty?null:year,gradeUuid:grade.isEmpty?null:grade);if(mounted)setState((){});}
  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('امتحانات'),
            actions: [
              IconButton(
                onPressed: () async {
                  await Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const ExamForm()));
                  await load();
                },
                icon: const Icon(Icons.add_circle),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (x) {
                          year = x.trim();
                          load();
                        },
                        decoration:
                            const InputDecoration(labelText: 'تعلیمی سال'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: grade,
                        decoration: const InputDecoration(labelText: 'درجہ'),
                        items: [
                          const DropdownMenuItem(
                              value: '', child: Text('تمام درجات')),
                          ...grades.map((x) => DropdownMenuItem(
                              value: '${x['uuid']}',
                              child: Text('${x['name']}'))),
                        ],
                        onChanged: (x) {
                          grade = x ?? '';
                          load();
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: exams.isEmpty
                    ? const Center(child: Text('کوئی امتحان موجود نہیں۔'))
                    : ListView.builder(
                        itemCount: exams.length,
                        itemBuilder: (_, i) {
                          final x = exams[i];
                          return Card(
                            child: ListTile(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => MarksPage(exam: x)),
                              ),
                              title: Text('${x['name']}',
                                  style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                  '${x['academic_year']} — ${gradeName(grades, x['grade_uuid'])}\n${x['start_date']}'),
                              isThreeLine: true,
                              trailing: PopupMenuButton<String>(
                                onSelected: (action) async {
                                  if (action == 'marks') {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => MarksPage(exam: x)),
                                    );
                                  }
                                  if (action == 'delete') {
                                    final db = await ExamDb.instance.database;
                                    await db.transaction((txn) async {
                                      await txn.delete('marks',
                                          where: 'exam_uuid=?',
                                          whereArgs: [x['uuid']]);
                                      await txn.delete('exam_students',
                                          where: 'exam_uuid=?',
                                          whereArgs: [x['uuid']]);
                                      await txn.delete('exams',
                                          where: 'uuid=?',
                                          whereArgs: [x['uuid']]);
                                    });
                                    await load();
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                      value: 'marks',
                                      child: Text('نمبرات درج کریں')),
                                  PopupMenuItem(
                                      value: 'delete', child: Text('حذف')),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      );
}

class ExamForm extends StatefulWidget{const ExamForm({super.key});@override State<ExamForm> createState()=>_ExamFormState();}
class _ExamFormState extends State<ExamForm>{
  final name=TextEditingController(),year=TextEditingController(),start=TextEditingController(text:todayText()),end=TextEditingController();List<Map<String,dynamic>> grades=[],subjects=[];String grade='';final selected=<String>{};
  @override void initState(){super.initState();load();}
  Future<void> load()async{grades=await ExamDb.instance.grades();year.text=await ExamDb.instance.setting('academic_year',year.text);if(grade.isEmpty&&grades.isNotEmpty)grade='${grades.first['uuid']}';subjects=grade.isEmpty?[]:await ExamDb.instance.subjects(grade);selected..clear()..addAll(subjects.map((x)=>'${x['uuid']}'));if(mounted)setState((){});}
  Future<void> changeGrade(String id)async{grade=id;subjects=await ExamDb.instance.subjects(grade);selected..clear()..addAll(subjects.map((x)=>'${x['uuid']}'));setState((){});}
  Future<void> save()async{if(name.text.trim().isEmpty||year.text.trim().isEmpty||grade.isEmpty||selected.isEmpty)return;final chosen=subjects.where((x)=>selected.contains('${x['uuid']}')).map((x)=>{'uuid':x['uuid'],'name':x['name'],'book_name':x['book_name'],'total_marks':x['total_marks'],'pass_marks':x['pass_marks']}).toList();await ExamDb.instance.createExam({'uuid':const Uuid().v4(),'name':name.text.trim(),'academic_year':year.text.trim(),'grade_uuid':grade,'start_date':start.text.trim(),'end_date':end.text.trim(),'status':'ongoing','subjects_json':jsonEncode(chosen),'created_at':nowStamp(),'updated_at':nowStamp()});if(mounted)Navigator.pop(context);}
  @override Widget build(BuildContext context)=>Directionality(textDirection:TextDirection.rtl,child:Scaffold(appBar:AppBar(title:const Text('نیا امتحان')),body:ListView(padding:const EdgeInsets.all(14),children:[TextField(controller:name,decoration:const InputDecoration(labelText:'امتحان کا نام *')),const SizedBox(height:10),TextField(controller:year,decoration:const InputDecoration(labelText:'تعلیمی سال *')),const SizedBox(height:10),DropdownButtonFormField<String>(value:grade.isEmpty?null:grade,decoration:const InputDecoration(labelText:'درجہ *'),items:grades.map((x)=>DropdownMenuItem(value:'${x['uuid']}',child:Text('${x['name']}'))).toList(),onChanged:(x){if(x!=null)changeGrade(x);}),const SizedBox(height:10),Row(children:[Expanded(child:TextField(controller:start,decoration:const InputDecoration(labelText:'تاریخ آغاز'))),const SizedBox(width:8),Expanded(child:TextField(controller:end,decoration:const InputDecoration(labelText:'تاریخ اختتام')))]),const SizedBox(height:12),const Text('اسی درجہ کے مضامین',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),...subjects.map((x)=>CheckboxListTile(value:selected.contains('${x['uuid']}'),title:Text('${x['name']}'),subtitle:Text('${x['book_name']}'),onChanged:(v)=>setState(()=>v==true?selected.add('${x['uuid']}'):selected.remove('${x['uuid']}')))),const Text('امتحان محفوظ ہونے کے وقت اسی درجہ کے فعال طلبہ کا تاریخی ریکارڈ محفوظ ہوگا۔',style:TextStyle(color:Colors.teal)),FilledButton.icon(onPressed:save,icon:const Icon(Icons.save),label:const Text('امتحان محفوظ کریں'))])));
}

class MarksPage extends StatefulWidget{final Map<String,dynamic> exam;const MarksPage({super.key,required this.exam});@override State<MarksPage> createState()=>_MarksPageState();}
class _MarksPageState extends State<MarksPage>{
  List<Map<String,dynamic>> students=[],subjects=[],marks=[];final controllers=<String,TextEditingController>{};final statuses=<String,String>{};bool loading=true;
  String key(String s,String sub)=>'$s|$sub';
  @override void initState(){super.initState();load();}
  Future<void> load()async{students=await ExamDb.instance.examStudents('${widget.exam['uuid']}');subjects=ExamDb.instance.decodeSubjects(widget.exam['subjects_json']);marks=await ExamDb.instance.marks('${widget.exam['uuid']}');for(final s in students){for(final sub in subjects){final k=key('${s['student_uuid']}','${sub['uuid']}');final found=marks.where((m)=>'${m['student_uuid']}'=='${s['student_uuid']}'&&'${m['subject_uuid']}'=='${sub['uuid']}').toList();controllers[k]=TextEditingController(text:found.isEmpty?'':'${found.first['score']}');statuses[k]=found.isEmpty?'normal':'${found.first['status']}';}}loading=false;if(mounted)setState((){});}
  Future<void> save()async{for(final s in students){for(final sub in subjects){final k=key('${s['student_uuid']}','${sub['uuid']}');await ExamDb.instance.saveMark('${widget.exam['uuid']}','${s['student_uuid']}','${sub['uuid']}',controllers[k]!.text,statuses[k]??'normal');}}if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تمام نمبرات محفوظ ہوگئے۔')));}
  @override Widget build(BuildContext context)=>Directionality(textDirection:TextDirection.rtl,child:Scaffold(appBar:AppBar(title:Text('نمبرات: ${widget.exam['name']}')),body:loading?const Center(child:CircularProgressIndicator()):Column(children:[Container(color:const Color(0xffe8f3ef),padding:const EdgeInsets.all(8),child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[const SizedBox(width:170,child:Text('طالب علم',style:TextStyle(fontWeight:FontWeight.bold))),...subjects.map((x)=>SizedBox(width:170,child:Text('${x['name']}\nکل: ${x['total_marks']}',textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.bold))))]))),Expanded(child:ListView.builder(itemCount:students.length,itemBuilder:(_,i){final s=students[i];return Card(child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[SizedBox(width:170,child:ListTile(title:Text('${s['name']}'),subtitle:Text('${s['father_name']}'))),...subjects.map((sub){final k=key('${s['student_uuid']}','${sub['uuid']}');final absent=statuses[k]=='absent';return SizedBox(width:170,child:Padding(padding:const EdgeInsets.all(6),child:Column(children:[DropdownButton<String>(value:statuses[k],isExpanded:true,items:const[DropdownMenuItem(value:'normal',child:Text('نمبر')),DropdownMenuItem(value:'absent',child:Text('غائب'))],onChanged:(v)=>setState(()=>statuses[k]=v??'normal')),TextField(controller:controllers[k],enabled:!absent,keyboardType:const TextInputType.numberWithOptions(decimal:true),textAlign:TextAlign.center,decoration:InputDecoration(labelText:absent?'غائب':'حاصل نمبر'))])));})]))); })),Padding(padding:const EdgeInsets.all(10),child:FilledButton.icon(onPressed:save,icon:const Icon(Icons.save),label:const Text('تمام نمبرات محفوظ کریں')))])));
}

class ResultsPage extends StatefulWidget{const ResultsPage({super.key});@override State<ResultsPage> createState()=>_ResultsPageState();}
class _ResultsPageState extends State<ResultsPage>{
  List<String> years=[];List<Map<String,dynamic>> grades=[],exams=[],students=[],subjects=[],marks=[];String year='',grade='',exam='';bool loading=false;
  @override void initState(){super.initState();loadBase();}
  Future<void> loadBase()async{years=await ExamDb.instance.academicYears();grades=await ExamDb.instance.grades();if(year.isEmpty&&years.isNotEmpty)year=years.first;await loadExams();}
  Future<void> loadExams()async{exams=await ExamDb.instance.exams(year:year.isEmpty?null:year,gradeUuid:grade.isEmpty?null:grade);if(!exams.any((x)=>'${x['uuid']}'==exam))exam=exams.isEmpty?'':'${exams.first['uuid']}';await loadResult();}
  Future<void> loadResult()async{if(exam.isEmpty){students=[];subjects=[];marks=[];}else{loading=true;final e=exams.firstWhere((x)=>'${x['uuid']}'==exam);students=await ExamDb.instance.examStudents(exam);subjects=ExamDb.instance.decodeSubjects(e['subjects_json']);marks=await ExamDb.instance.marks(exam);loading=false;}if(mounted)setState((){});}
  Map<String,dynamic> result(Map<String,dynamic> s){double got=0,total=0;bool absent=false,incomplete=false,failed=false;for(final sub in subjects){total+=(double.tryParse('${sub['total_marks']}')??0);final found=marks.where((m)=>'${m['student_uuid']}'=='${s['student_uuid']}'&&'${m['subject_uuid']}'=='${sub['uuid']}').toList();if(found.isEmpty){incomplete=true;continue;}final m=found.first;if('${m['status']}'=='absent'){absent=true;continue;}final score=double.tryParse('${m['score']}');if(score==null){incomplete=true;continue;}got+=score;if(score<(double.tryParse('${sub['pass_marks']}')??0))failed=true;}final status=absent?'غائب':incomplete?'نامکمل':failed?'ناکام':'کامیاب';return{'got':got,'total':total,'percent':total==0?0:got*100/total,'status':status};}
  Future<void> sharePdf() async {
    if (exam.isEmpty) return;
    final e = exams.firstWhere((x) => '${x['uuid']}' == exam);
    final urduFont = pw.Font.ttf(
        await rootBundle.load('JameelNooriNastaleeqKasheeda.ttf'));
    final madrasa =
        await ExamDb.instance.setting('madrasa_name', 'مدرسہ');
    final normalStyle = pw.TextStyle(font: urduFont, fontSize: 10);
    final boldStyle = pw.TextStyle(
        font: urduFont, fontSize: 11, fontWeight: pw.FontWeight.bold);

    pw.Widget cell(String value, {bool heading = false}) => pw.Container(
          alignment: pw.Alignment.center,
          padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 5),
          child: pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Text(
              value,
              textAlign: pw.TextAlign.center,
              style: heading ? boldStyle : normalStyle,
            ),
          ),
        );

    final tableRows = <pw.TableRow>[
      pw.TableRow(
        decoration: pw.BoxDecoration(color: PdfColor.fromInt(0xffe8f3ef)),
        children: [
          cell('حیثیت', heading: true),
          cell('فیصد', heading: true),
          cell('حاصل', heading: true),
          cell('کل', heading: true),
          cell('والد', heading: true),
          cell('طالب علم', heading: true),
          cell('نمبر', heading: true),
        ],
      ),
      ...List.generate(students.length, (i) {
        final s = students[i];
        final r = result(s);
        return pw.TableRow(children: [
          cell('${r['status']}'),
          cell((r['percent'] as double).toStringAsFixed(1)),
          cell('${r['got']}'),
          cell('${r['total']}'),
          cell('${s['father_name'] ?? ''}'),
          cell('${s['name'] ?? ''}'),
          cell('${i + 1}'),
        ]);
      }),
    ];

    final doc = pw.Document();
    doc.addPage(pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(25),
        theme: pw.ThemeData.withFont(
            base: urduFont,
            bold: urduFont,
            italic: urduFont,
            boldItalic: urduFont),
        build: (_) => [
              pw.Directionality(
                  textDirection: pw.TextDirection.rtl,
                  child: pw.Column(children: [
                    pw.Text(madrasa,
                        textDirection: pw.TextDirection.rtl,
                        style: pw.TextStyle(
                            font: urduFont,
                            fontSize: 20,
                            fontWeight: pw.FontWeight.bold)),
                    pw.Text(
                        'نتائج: ${e['name']} — ${e['academic_year']}',
                        textDirection: pw.TextDirection.rtl,
                        style: pw.TextStyle(
                            font: urduFont,
                            fontSize: 17,
                            fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 10),
                    pw.Table(
                        border: pw.TableBorder.all(),
                        columnWidths: const {
                          0: pw.FlexColumnWidth(1.0),
                          1: pw.FlexColumnWidth(.8),
                          2: pw.FlexColumnWidth(.8),
                          3: pw.FlexColumnWidth(.7),
                          4: pw.FlexColumnWidth(1.5),
                          5: pw.FlexColumnWidth(1.7),
                          6: pw.FlexColumnWidth(.55),
                        },
                        children: tableRows),
                  ]))
            ]));
    final file = File(
        '${Directory.systemTemp.path}/Result_${DateTime.now().millisecondsSinceEpoch}.pdf');
    await file.writeAsBytes(await doc.save(), flush: true);
    await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/pdf')],
        text: 'امتحانی نتیجہ');
  }
  @override Widget build(BuildContext context)=>Directionality(textDirection:TextDirection.rtl,child:Scaffold(appBar:AppBar(title:const Text('نتائج'),actions:[IconButton(onPressed:sharePdf,icon:const Icon(Icons.picture_as_pdf))]),body:Column(children:[Padding(padding:const EdgeInsets.all(10),child:Column(children:[Row(children:[Expanded(child:DropdownButtonFormField<String>(value:year.isEmpty?null:year,decoration:const InputDecoration(labelText:'تعلیمی سال'),items:years.map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(x){year=x??'';loadExams();})),const SizedBox(width:8),Expanded(child:DropdownButtonFormField<String>(value:grade,decoration:const InputDecoration(labelText:'درجہ'),items:[const DropdownMenuItem(value:'',child:Text('تمام درجات')),...grades.map((x)=>DropdownMenuItem(value:'${x['uuid']}',child:Text('${x['name']}')))],onChanged:(x){grade=x??'';loadExams();}))]),const SizedBox(height:8),DropdownButtonFormField<String>(value:exam.isEmpty?null:exam,decoration:const InputDecoration(labelText:'امتحان'),items:exams.map((x)=>DropdownMenuItem(value:'${x['uuid']}',child:Text('${x['name']} — ${gradeName(grades,x['grade_uuid'])}'))).toList(),onChanged:(x){exam=x??'';loadResult();})])),Expanded(child:loading?const Center(child:CircularProgressIndicator()):students.isEmpty?const Center(child:Text('منتخب امتحان میں کوئی تاریخی طالب علم موجود نہیں۔')):ListView.builder(itemCount:students.length,itemBuilder:(_,i){final s=students[i],r=result(s);return Card(child:ListTile(leading:CircleAvatar(child:Text('${i+1}')),title:Text('${s['name']}',style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),subtitle:Text('${s['father_name']}\nکل: ${r['total']}  حاصل: ${r['got']}  فیصد: ${(r['percent'] as double).toStringAsFixed(1)}'),isThreeLine:true,trailing:Text('${r['status']}',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:r['status']=='کامیاب'?Colors.green:r['status']=='غائب'?Colors.orange:Colors.red))));}))])));
}
