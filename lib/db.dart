import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

String nowStamp() => DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
String todayText() => DateFormat('yyyy-MM-dd').format(DateTime.now());

class ExamDb {
  ExamDb._();
  static final instance = ExamDb._();
  Database? _db;
  Future<Database> get database async => _db ??= await openDatabase(
        p.join(await getDatabasesPath(), 'madrasa_exams.db'),
        version: 3,
        onCreate: (db, _) async {
          await db.execute('''CREATE TABLE settings(
            setting_key TEXT PRIMARY KEY, setting_value TEXT NOT NULL DEFAULT '')''');
          await db.execute('''CREATE TABLE grades(
            uuid TEXT PRIMARY KEY, name TEXT UNIQUE NOT NULL,
            sort_order INTEGER DEFAULT 0, active INTEGER DEFAULT 1)''');
          await db.execute('''CREATE TABLE subjects(
            uuid TEXT PRIMARY KEY, grade_uuid TEXT NOT NULL,
            name TEXT NOT NULL, book_name TEXT DEFAULT '',
            total_marks REAL DEFAULT 100, pass_marks REAL DEFAULT 40,
            sort_order INTEGER DEFAULT 0, active INTEGER DEFAULT 1)''');
          await db.execute('''CREATE TABLE students(
            uuid TEXT PRIMARY KEY, name TEXT NOT NULL, father_name TEXT DEFAULT '',
            grade_uuid TEXT NOT NULL, admission_number TEXT DEFAULT '',
            roll_number TEXT DEFAULT '', phone TEXT DEFAULT '',
            address TEXT DEFAULT '', status TEXT DEFAULT 'active',
            created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''');
          await db.execute('''CREATE TABLE exams(
            uuid TEXT PRIMARY KEY, name TEXT NOT NULL, academic_year TEXT NOT NULL,
            grade_uuid TEXT NOT NULL, start_date TEXT DEFAULT '', end_date TEXT DEFAULT '',
            status TEXT DEFAULT 'ongoing', subjects_json TEXT NOT NULL DEFAULT '[]',
            created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''');
          await db.execute('''CREATE TABLE exam_students(
            exam_uuid TEXT NOT NULL, student_uuid TEXT NOT NULL,
            name TEXT NOT NULL, father_name TEXT DEFAULT '', grade_uuid TEXT NOT NULL,
            admission_number TEXT DEFAULT '', roll_number TEXT DEFAULT '',
            PRIMARY KEY(exam_uuid,student_uuid))''');
          await db.execute('''CREATE TABLE marks(
            exam_uuid TEXT NOT NULL, student_uuid TEXT NOT NULL,
            subject_uuid TEXT NOT NULL, score TEXT DEFAULT '',
            status TEXT DEFAULT 'normal', note TEXT DEFAULT '', updated_at TEXT NOT NULL,
            PRIMARY KEY(exam_uuid,student_uuid,subject_uuid))''');
          await db.execute('''CREATE TABLE papers(
            uuid TEXT PRIMARY KEY, title TEXT NOT NULL, academic_year TEXT DEFAULT '',
            grade_uuid TEXT DEFAULT '', subject_uuid TEXT DEFAULT '',
            exam_date TEXT DEFAULT '', duration TEXT DEFAULT '', total_marks TEXT DEFAULT '',
            pattern TEXT NOT NULL DEFAULT 'current',
            layout_json TEXT NOT NULL DEFAULT '[]', instructions TEXT DEFAULT '',
            closing_text TEXT DEFAULT 'وفقکم اللہ',
            sections_json TEXT NOT NULL DEFAULT '[]', created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL)''');
          await db.execute('CREATE INDEX idx_students_grade ON students(grade_uuid,status)');
          await db.execute('CREATE INDEX idx_exams_year ON exams(academic_year,grade_uuid)');
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute(
                "ALTER TABLE papers ADD COLUMN pattern TEXT NOT NULL DEFAULT 'current'");
          }
          if (oldVersion < 3) {
            await db.execute(
                "ALTER TABLE papers ADD COLUMN layout_json TEXT NOT NULL DEFAULT '[]'");
            await db.execute(
                "ALTER TABLE papers ADD COLUMN instructions TEXT DEFAULT ''");
            await db.execute(
                "ALTER TABLE papers ADD COLUMN closing_text TEXT DEFAULT 'وفقکم اللہ'");
          }
        },
      );

  Future<String> setting(String key, [String fallback = '']) async {
    final db = await database;
    final rows = await db.query('settings',
        where: 'setting_key=?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? fallback : '${rows.first['setting_value']}';
  }

  Future<void> saveSetting(String key, String value) async {
    final db = await database;
    await db.insert('settings', {'setting_key': key, 'setting_value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> grades({bool activeOnly = true}) async {
    final db = await database;
    return db.query('grades',
        where: activeOnly ? 'active=1' : null,
        orderBy: 'sort_order,name');
  }

  Future<void> saveGrade(String name, {String? uuid}) async {
    final db = await database;
    await db.insert(
        'grades',
        {
          'uuid': uuid ?? const Uuid().v4(),
          'name': name.trim(),
          'sort_order': DateTime.now().millisecondsSinceEpoch,
          'active': 1
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> subjects(String gradeUuid) async {
    final db = await database;
    return db.query('subjects',
        where: 'grade_uuid=? AND active=1',
        whereArgs: [gradeUuid], orderBy: 'sort_order,name');
  }

  Future<void> saveSubject(Map<String, dynamic> value) async {
    final db = await database;
    await db.insert('subjects', value,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> students({String? gradeUuid}) async {
    final db = await database;
    return db.query('students',
        where: gradeUuid == null ? null : 'grade_uuid=?',
        whereArgs: gradeUuid == null ? null : [gradeUuid],
        orderBy: 'name,admission_number');
  }

  Future<void> saveStudent(Map<String, dynamic> value) async {
    final db = await database;
    await db.insert('students', value,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> exams(
      {String? year, String? gradeUuid}) async {
    final db = await database;
    final clauses = <String>[];
    final args = <Object?>[];
    if (year != null && year.isNotEmpty) {
      clauses.add('academic_year=?');
      args.add(year);
    }
    if (gradeUuid != null && gradeUuid.isNotEmpty) {
      clauses.add('grade_uuid=?');
      args.add(gradeUuid);
    }
    return db.query('exams',
        where: clauses.isEmpty ? null : clauses.join(' AND '),
        whereArgs: args.isEmpty ? null : args,
        orderBy: 'start_date DESC,name');
  }

  Future<List<String>> academicYears() async {
    final db = await database;
    final rows = await db.rawQuery(
        "SELECT DISTINCT academic_year FROM exams WHERE TRIM(academic_year)<>'' ORDER BY academic_year DESC");
    final result = rows.map((x) => '${x['academic_year']}').toList();
    final configured = await setting('academic_year');
    if (configured.isNotEmpty && !result.contains(configured)) result.insert(0, configured);
    return result;
  }

  Future<void> createExam(Map<String, dynamic> exam) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert('exams', exam,
          conflictAlgorithm: ConflictAlgorithm.replace);
      final students = await txn.query('students',
          where: "grade_uuid=? AND status='active'",
          whereArgs: [exam['grade_uuid']], orderBy: 'name');
      for (final student in students) {
        await txn.insert('exam_students', {
          'exam_uuid': exam['uuid'],
          'student_uuid': student['uuid'],
          'name': student['name'],
          'father_name': student['father_name'],
          'grade_uuid': student['grade_uuid'],
          'admission_number': student['admission_number'],
          'roll_number': student['roll_number'],
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    });
  }

  Future<List<Map<String, dynamic>>> examStudents(String examUuid) async {
    final db = await database;
    return db.query('exam_students',
        where: 'exam_uuid=?', whereArgs: [examUuid], orderBy: 'name');
  }

  Future<List<Map<String, dynamic>>> marks(String examUuid) async {
    final db = await database;
    return db.query('marks', where: 'exam_uuid=?', whereArgs: [examUuid]);
  }

  Future<void> saveMark(String exam, String student, String subject,
      String score, String status) async {
    final db = await database;
    await db.insert('marks', {
      'exam_uuid': exam,
      'student_uuid': student,
      'subject_uuid': subject,
      'score': score.trim(),
      'status': status,
      'note': '',
      'updated_at': nowStamp()
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> papers() async {
    final db = await database;
    return db.query('papers', orderBy: 'updated_at DESC');
  }

  Future<void> savePaper(Map<String, dynamic> paper) async {
    final db = await database;
    await db.insert('papers', paper,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>> exportData() async {
    final db = await database;
    final result = <String, dynamic>{};
    for (final table in ['settings','grades','subjects','students','exams','exam_students','marks','papers']) {
      result[table] = await db.query(table);
    }
    return {'format': 'madrasa-exams-backup', 'version': 1, 'data': result};
  }

  Future<void> importData(Map<String, dynamic> payload) async {
    if (payload['format'] != 'madrasa-exams-backup' || payload['data'] is! Map) {
      throw const FormatException('درست امتحانات بیک اپ منتخب کریں۔');
    }
    final db = await database;
    final data = Map<String, dynamic>.from(payload['data'] as Map);
    const tables = ['settings','grades','subjects','students','exams','exam_students','marks','papers'];
    await db.transaction((txn) async {
      for (final table in tables.reversed) { await txn.delete(table); }
      for (final table in tables) {
        for (final raw in (data[table] as List? ?? const [])) {
          await txn.insert(table, Map<String, dynamic>.from(raw as Map),
              conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
    });
  }

  List<Map<String, dynamic>> decodeSubjects(dynamic raw) {
    try {
      return (jsonDecode('$raw') as List)
          .map((x) => Map<String, dynamic>.from(x as Map)).toList();
    } catch (_) { return []; }
  }
}
