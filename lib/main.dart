import 'package:flutter/material.dart';
import 'db.dart';
import 'students.dart';
import 'exams.dart';
import 'papers.dart';
import 'settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ExamDb.instance.database;
  runApp(const ExamApp());
}

class ExamApp extends StatelessWidget {
  const ExamApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'امتحانات و پرچہ',
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xff176b4d),
          fontFamily: 'Jameel Noori Nastaleeq',
          scaffoldBackgroundColor: const Color(0xfff6f8fb),
          cardTheme: CardThemeData(
            elevation: 2,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        ),
        home: const Dashboard(),
      );
}

class Dashboard extends StatelessWidget {
  const Dashboard({super.key});
  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('امتحانات و پرچہ'),
            backgroundColor: const Color(0xff176b4d),
            foregroundColor: Colors.white,
          ),
          body: GridView.count(
            padding: const EdgeInsets.all(14),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.05,
            children: [
              tile(context, 'طلبہ', 'طلبہ کا ریکارڈ', Icons.groups,
                  const Color(0xff1565c0), const StudentsPage()),
              tile(context, 'درجات و مضامین', 'کلاس اور مضامین', Icons.menu_book,
                  const Color(0xff00796b), const AcademicPage()),
              tile(context, 'امتحانات', 'نیا امتحان اور نمبرات', Icons.assignment,
                  const Color(0xffef6c00), const ExamsPage()),
              tile(context, 'نتائج', 'سال، امتحان اور درجہ', Icons.analytics,
                  const Color(0xff7b1fa2), const ResultsPage()),
              tile(context, 'سوالیہ پرچے', 'پرچہ تیار کریں', Icons.description,
                  const Color(0xffad1457), const PapersPage()),
              tile(context, 'ترتیبات و بیک اپ', 'مدرسہ اور حفاظت', Icons.settings,
                  const Color(0xff455a64), const SettingsPage()),
            ],
          ),
        ),
      );

  Widget tile(BuildContext context, String title, String subtitle,
          IconData icon, Color color, Widget page) =>
      Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(
              context, MaterialPageRoute<void>(builder: (_) => page)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              CircleAvatar(
                  radius: 27,
                  backgroundColor: color.withOpacity(.13),
                  child: Icon(icon, color: color, size: 31)),
              const SizedBox(height: 8),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 21, fontWeight: FontWeight.bold)),
              Text(subtitle, textAlign: TextAlign.center),
            ]),
          ),
        ),
      );
}
