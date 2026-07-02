import 'package:flutter/material.dart';
import '../models/models.dart';
import '../screens/database_helper.dart';

/// Shows every student assigned to the logged-in teacher, separated into
/// tabs by className. Tapping the TASMIK button on a student card opens
/// [TasmikLevelScreen] for that student.
///
/// Expects a [TeacherProfile] passed via ModalRoute arguments.
class TasmikStudentsListScreen extends StatefulWidget {
  const TasmikStudentsListScreen({Key? key}) : super(key: key);

  @override
  State<TasmikStudentsListScreen> createState() =>
      _TasmikStudentsListScreenState();
}

class _TasmikStudentsListScreenState extends State<TasmikStudentsListScreen>
    with TickerProviderStateMixin {
  late TeacherProfile _teacher;
  late Future<List<Map<String, dynamic>>> _studentsFuture;

  TabController? _tabController;
  List<String> _classNames = [];
  Map<String, List<Map<String, dynamic>>> _studentsByClass = {};
  Map<int, Map<int, int>> _completionByStudent = {};

  bool _argsLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_argsLoaded) {
      _teacher = ModalRoute.of(context)!.settings.arguments as TeacherProfile;
      _studentsFuture = _loadStudents();
      _argsLoaded = true;
    }
  }

  Future<List<Map<String, dynamic>>> _loadStudents() async {
    final db = DatabaseHelper();
    final students = await db.getStudentsByTeacher(_teacher.teacherId);

    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (var s in students) {
      final className = (s['className'] ?? 'Unassigned').toString();
      grouped.putIfAbsent(className, () => []).add(s);
    }

    final Map<int, Map<int, int>> completion = {};
    for (var s in students) {
      final studentId = s['studentId'] as int;
      completion[studentId] = await db.getCompletionCountsByLevel(studentId);
    }

    setState(() {
      _studentsByClass = grouped;
      _classNames = grouped.keys.toList()..sort();
      _completionByStudent = completion;
      _tabController?.dispose();
      _tabController = TabController(length: _classNames.length, vsync: this);
    });

    return students;
  }

  int _completedLevelsCount(int studentId) {
    final counts = _completionByStudent[studentId] ?? {};
    return counts.values.where((cnt) => cnt >= 30).length;
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const maroon = Color(0xFF7B1846);
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: maroon,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'STUDENT LIST',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 2),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _studentsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              _classNames.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (_classNames.isEmpty) {
            return const Center(
              child: Text('No students assigned to you yet.'),
            );
          }

          return Column(
            children: [
              Container(
                color: maroon,
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  indicatorColor: Colors.white,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white60,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                  tabs: _classNames
                      .map((c) => Tab(text: c.toUpperCase()))
                      .toList(),
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: _classNames.map((className) {
                    final students = _studentsByClass[className] ?? [];
                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: students.length,
                      itemBuilder: (context, index) =>
                          _buildStudentCard(students[index]),
                    );
                  }).toList(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStudentCard(Map<String, dynamic> s) {
    final studentId = s['studentId'] as int;
    final fullName = s['fullName'] as String;
    final className = s['className'] as String;
    final completedCount = _completedLevelsCount(studentId);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: Colors.blue[100],
            child: const Icon(Icons.person, color: Colors.blueGrey),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fullName,
                  style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  '${className.toUpperCase()} · $completedCount/5 IQRA done',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green[600],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            onPressed: () async {
              await Navigator.pushNamed(
                context,
                '/tasmik_level',
                arguments: {
                  'studentId': studentId,
                  'studentName': fullName,
                  'className': className,
                  'teacherId': _teacher.teacherId,
                },
              );
              // Refresh completion badges in case progress changed.
              setState(() {
                _studentsFuture = _loadStudents();
              });
            },
            icon: const Icon(Icons.edit, size: 16, color: Colors.white),
            label: const Text(
              'TASMIK',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}