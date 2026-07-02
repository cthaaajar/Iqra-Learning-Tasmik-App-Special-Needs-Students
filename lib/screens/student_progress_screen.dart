import 'package:flutter/material.dart';
import '../models/models.dart';
import '../screens/database_helper.dart';

/// Shows every student assigned to the logged-in teacher, grouped into tabs
/// by class (Syafie / Bukhari / Muslim / Tarmidzi / Nawawi). Each card shows
/// the student's furthest recorded Iqra' progress and lets the teacher
/// write/edit a free-text note, persisted to the database.
///
/// Pass the logged-in [TeacherProfile] in via the constructor.
class StudentProgressScreen extends StatefulWidget {
  final TeacherProfile teacher;

  const StudentProgressScreen({Key? key, required this.teacher})
      : super(key: key);

  @override
  State<StudentProgressScreen> createState() => _StudentProgressScreenState();
}

class _StudentProgressScreenState extends State<StudentProgressScreen>
    with SingleTickerProviderStateMixin {
  static const List<String> _classes = [
    'Syafie',
    'Bukhari',
    'Muslim',
    'Tarmidzi',
    'Nawawi',
  ];

  late TabController _tabController;
  late Future<List<Map<String, dynamic>>> _studentsFuture;
  Map<int, Map<String, int>?> _progressByStudent = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _classes.length, vsync: this);
    _load();
  }

  void _load() {
    setState(() {
      _studentsFuture = _loadStudentsWithProgress();
    });
  }

  Future<List<Map<String, dynamic>>> _loadStudentsWithProgress() async {
    final db = DatabaseHelper();
    final students = await db.getStudentsByTeacher(widget.teacher.teacherId);

    final Map<int, Map<String, int>?> progress = {};
    for (var s in students) {
      final studentId = s['studentId'] as int;
      progress[studentId] = await db.getCurrentProgress(studentId);
    }

    if (mounted) {
      setState(() => _progressByStudent = progress);
    }
    return students;
  }

  Future<void> _editNote(int studentId, String currentNote) async {
    final controller = TextEditingController(text: currentNote);

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Edit Note'),
        content: TextField(
          controller: controller,
          maxLines: 4,
          autofocus: true,
          decoration: InputDecoration(
            hintText: "Write a note about this student's progress...",
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7B1846),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null) {
      await DatabaseHelper().updateStudentNote(studentId, result);
      _load();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: const Text(
          'STUDENT LIST',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
          tabs: _classes.map((c) => Tab(text: c.toUpperCase())).toList(),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _studentsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              _progressByStudent.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final all = snapshot.data ?? [];

          return TabBarView(
            controller: _tabController,
            children: _classes.map((className) {
              final filtered = all
                  .where((s) =>
              (s['className'] as String).toLowerCase() ==
                  className.toLowerCase())
                  .toList();

              if (filtered.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.person_off_outlined,
                          size: 56, color: Colors.grey[300]),
                      const SizedBox(height: 12),
                      Text(
                        'No students assigned in $className yet.',
                        style: TextStyle(color: Colors.grey[500]),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final s = filtered[index];
                  final studentId = s['studentId'] as int;
                  final progress = _progressByStudent[studentId];
                  final note = (s['progressNote'] as String?) ?? '';

                  return _StudentProgressCard(
                    fullName: s['fullName'] as String,
                    className: s['className'] as String,
                    progress: progress,
                    note: note,
                    onEditNote: () => _editNote(studentId, note),
                  );
                },
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class _StudentProgressCard extends StatelessWidget {
  final String fullName;
  final String className;
  final Map<String, int>? progress;
  final String note;
  final VoidCallback onEditNote;

  const _StudentProgressCard({
    required this.fullName,
    required this.className,
    required this.progress,
    required this.note,
    required this.onEditNote,
  });

  @override
  Widget build(BuildContext context) {
    final progressLabel = progress == null
        ? 'Not started yet'
        : "Iqra' ${progress!['iqraLevel']} - M/S ${progress!['pageNumber']}";

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar + name + class
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.green[100],
                child: Icon(Icons.terrain, color: Colors.green[700]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fullName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      className.toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                        color: Colors.black54,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Progress badge
          const Text(
            'Progress',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: progress == null ? Colors.grey[300] : Colors.green[400],
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              progressLabel,
              style: TextStyle(
                color: progress == null ? Colors.black54 : Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Note
          const Text(
            'Note:',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: onEditNote,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      note.isEmpty ? 'Tap to add a note...' : note,
                      style: TextStyle(
                        fontSize: 13,
                        color: note.isEmpty ? Colors.grey[500] : Colors.black87,
                        fontStyle:
                        note.isEmpty ? FontStyle.italic : FontStyle.normal,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.edit, size: 16, color: Colors.grey[600]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}