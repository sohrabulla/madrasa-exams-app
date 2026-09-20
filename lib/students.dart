import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'db.dart';

class StudentsPage extends StatefulWidget {
  const StudentsPage({super.key});
  @override State<StudentsPage> createState() => _StudentsPageState();
}

class _StudentsPageState extends State<StudentsPage> {
  List<Map<String,dynamic>> rows=[], grades=[];
  String grade='', query='';
  @override void initState(){super.initState();load();}
  Future<void> load() async {
    grades=await ExamDb.instance.grades();
    rows=await ExamDb.instance.students(gradeUuid: grade.isEmpty?null:grade);
    if(mounted)setState((){});
  }
  @override Widget build(BuildContext context)=>Directionality(
    textDirection: TextDirection.rtl,
    child:Scaffold(
      appBar:AppBar(title:const Text('طلبہ'),actions:[IconButton(onPressed:()async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>const StudentForm()));load();},icon:const Icon(Icons.person_add))]),
      body:Column(children:[
        Padding(padding:const EdgeInsets.all(10),child:Column(children:[
          TextField(onChanged:(x)=>setState(()=>query=x.trim().toLowerCase()),decoration:const InputDecoration(labelText:'نام، والد، داخلہ یا رول نمبر تلاش کریں',prefixIcon:Icon(Icons.search))),
          const SizedBox(height:8),
          DropdownButtonFormField<String>(value:grade,decoration:const InputDecoration(labelText:'درجہ'),items:[const DropdownMenuItem(value:'',child:Text('تمام درجات')),...grades.map((x)=>DropdownMenuItem(value:'${x['uuid']}',child:Text('${x['name']}')))],onChanged:(x){grade=x??'';load();})
        ])),
        Expanded(child:Builder(builder:(_){
          final visible=rows.where((x)=>query.isEmpty||'${x['name']} ${x['father_name']} ${x['admission_number']} ${x['roll_number']}'.toLowerCase().contains(query)).toList();
          if(visible.isEmpty)return const Center(child:Text('کوئی طالب علم موجود نہیں۔'));
          return ListView.builder(itemCount:visible.length,itemBuilder:(_,i){final x=visible[i];final matches=grades.where((e)=>e['uuid']==x['grade_uuid']).toList();final gradeName=matches.isEmpty?'':'${matches.first['name']}';return Card(child:ListTile(title:Text('${x['name']}',style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),subtitle:Text('${x['father_name']} — $gradeName\nداخلہ: ${x['admission_number']}   رول: ${x['roll_number']}'),isThreeLine:true,trailing:PopupMenuButton<String>(onSelected:(a)async{if(a=='edit')await Navigator.push(context,MaterialPageRoute(builder:(_)=>StudentForm(row:x)));if(a=='delete'){final db=await ExamDb.instance.database;await db.delete('students',where:'uuid=?',whereArgs:[x['uuid']]);}load();},itemBuilder:(_)=>const[PopupMenuItem(value:'edit',child:Text('ترمیم')),PopupMenuItem(value:'delete',child:Text('حذف'))])));});
        }))
      ])
    ));
}

class StudentForm extends StatefulWidget {
  final Map<String,dynamic>? row;
  const StudentForm({super.key,this.row});
  @override State<StudentForm> createState()=>_StudentFormState();
}
class _StudentFormState extends State<StudentForm>{
  final name=TextEditingController(),father=TextEditingController(),admission=TextEditingController(),roll=TextEditingController(),phone=TextEditingController(),address=TextEditingController();
  List<Map<String,dynamic>> grades=[];String grade='';
  @override void initState(){super.initState();final x=widget.row;if(x!=null){name.text='${x['name']}';father.text='${x['father_name']}';admission.text='${x['admission_number']}';roll.text='${x['roll_number']}';phone.text='${x['phone']}';address.text='${x['address']}';grade='${x['grade_uuid']}';}load();}
  Future<void> load()async{grades=await ExamDb.instance.grades();if(grade.isEmpty&&grades.isNotEmpty)grade='${grades.first['uuid']}';if(mounted)setState((){});}
  Future<void> save()async{if(name.text.trim().isEmpty||grade.isEmpty)return;final old=widget.row;await ExamDb.instance.saveStudent({'uuid':old?['uuid']??const Uuid().v4(),'name':name.text.trim(),'father_name':father.text.trim(),'grade_uuid':grade,'admission_number':admission.text.trim(),'roll_number':roll.text.trim(),'phone':phone.text.trim(),'address':address.text.trim(),'status':old?['status']??'active','created_at':old?['created_at']??nowStamp(),'updated_at':nowStamp()});if(mounted)Navigator.pop(context);}
  Widget f(TextEditingController c,String l)=>Padding(padding:const EdgeInsets.only(bottom:10),child:TextField(controller:c,decoration:InputDecoration(labelText:l)));
  @override Widget build(BuildContext context)=>Directionality(textDirection:TextDirection.rtl,child:Scaffold(appBar:AppBar(title:Text(widget.row==null?'نیا طالب علم':'طالب علم میں ترمیم')),body:ListView(padding:const EdgeInsets.all(14),children:[f(name,'طالب علم کا نام *'),f(father,'والد کا نام'),DropdownButtonFormField<String>(value:grade.isEmpty?null:grade,decoration:const InputDecoration(labelText:'درجہ *'),items:grades.map((x)=>DropdownMenuItem(value:'${x['uuid']}',child:Text('${x['name']}'))).toList(),onChanged:(x)=>setState(()=>grade=x??'')),const SizedBox(height:10),f(admission,'داخلہ نمبر'),f(roll,'رول نمبر'),f(phone,'موبائل نمبر'),f(address,'پتہ'),FilledButton.icon(onPressed:save,icon:const Icon(Icons.save),label:const Text('محفوظ کریں'))])));
}

class AcademicPage extends StatefulWidget{const AcademicPage({super.key});@override State<AcademicPage> createState()=>_AcademicPageState();}
class _AcademicPageState extends State<AcademicPage>{
  List<Map<String,dynamic>> grades=[],subjects=[];String selected='';final gradeName=TextEditingController(),subject=TextEditingController(),book=TextEditingController(),total=TextEditingController(text:'100'),pass=TextEditingController(text:'40');
  @override void initState(){super.initState();load();}
  Future<void> load()async{grades=await ExamDb.instance.grades(activeOnly:false);if(selected.isEmpty&&grades.isNotEmpty)selected='${grades.first['uuid']}';subjects=selected.isEmpty?[]:await ExamDb.instance.subjects(selected);if(mounted)setState((){});}
  Future<void> addGrade()async{if(gradeName.text.trim().isEmpty)return;await ExamDb.instance.saveGrade(gradeName.text);gradeName.clear();selected='';load();}
  Future<void> addSubject()async{if(selected.isEmpty||subject.text.trim().isEmpty)return;await ExamDb.instance.saveSubject({'uuid':const Uuid().v4(),'grade_uuid':selected,'name':subject.text.trim(),'book_name':book.text.trim(),'total_marks':double.tryParse(total.text)??100,'pass_marks':double.tryParse(pass.text)??40,'sort_order':DateTime.now().millisecondsSinceEpoch,'active':1});subject.clear();book.clear();load();}
  @override Widget build(BuildContext context)=>Directionality(textDirection:TextDirection.rtl,child:Scaffold(appBar:AppBar(title:const Text('درجات و مضامین')),body:ListView(padding:const EdgeInsets.all(12),children:[Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[const Text('نیا درجہ',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),Row(children:[Expanded(child:TextField(controller:gradeName,decoration:const InputDecoration(labelText:'درجہ کا نام'))),IconButton(onPressed:addGrade,icon:const Icon(Icons.add_circle,size:35))]),Wrap(spacing:6,children:grades.map((x)=>Chip(label:Text('${x['name']}'))).toList())]))),Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[const Text('مضامین',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),DropdownButtonFormField<String>(value:selected.isEmpty?null:selected,decoration:const InputDecoration(labelText:'درجہ'),items:grades.map((x)=>DropdownMenuItem(value:'${x['uuid']}',child:Text('${x['name']}'))).toList(),onChanged:(x){selected=x??'';load();}),const SizedBox(height:8),TextField(controller:subject,decoration:const InputDecoration(labelText:'مضمون')),const SizedBox(height:8),TextField(controller:book,decoration:const InputDecoration(labelText:'کتاب')),const SizedBox(height:8),Row(children:[Expanded(child:TextField(controller:total,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'کل نمبر'))),const SizedBox(width:8),Expanded(child:TextField(controller:pass,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'پاس نمبر')))]),FilledButton(onPressed:addSubject,child:const Text('مضمون شامل کریں')),...subjects.map((x)=>ListTile(title:Text('${x['name']}'),subtitle:Text('${x['book_name']} — کل: ${x['total_marks']}، پاس: ${x['pass_marks']}')))])))])));
}
