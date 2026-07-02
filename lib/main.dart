import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/teacher_home_screen.dart';
import 'screens/student_home_screen.dart';
import 'screens/admin_home_screen.dart';
import 'screens/tasmik_students_list.dart';
import 'screens/tasmik_level.dart';
import 'screens/tasmik_teacher_scale.dart';

void main() {
  runApp(const IqraApp());
}

class IqraApp extends StatelessWidget {
  const IqraApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Iqra Learning and Tasmik',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        useMaterial3: true,
      ),
      home: const LoginScreen(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/teacher_home': (context) => const TeacherHomeScreen(),
        '/student_home': (context) => const StudentHomeScreen(),
        '/admin_home': (context) => const AdminHomeScreen(),
        '/tasmik_students_list': (context) => const TasmikStudentsListScreen(),
        '/tasmik_level': (context) => const TasmikLevelScreen(),
        '/tasmik_teacher_scale': (context) => const TasmikTeacherScaleScreen(),
      },
    );
  }
}