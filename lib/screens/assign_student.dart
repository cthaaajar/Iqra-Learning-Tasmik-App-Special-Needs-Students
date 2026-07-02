import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/database_helper.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// SCREEN 1 — Select a Teacher
// ═══════════════════════════════════════════════════════════════════════════════

class AssignStudentScreen extends StatefulWidget {
  const AssignStudentScreen({Key? key}) : super(key: key);

  @override
  State<AssignStudentScreen> createState() => _AssignStudentScreenState();
}

class _AssignStudentScreenState extends State<AssignStudentScreen> {
  late Future<List<Map<String, dynamic>>> _teachersFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    setState(() {
      _teachersFuture = DatabaseHelper().getAllTeachersWithName();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            pinned: true,
            floating: true,
            snap: true,
            forceElevated: innerBoxIsScrolled,
            expandedHeight: 120,
            toolbarHeight: 60,
            scrolledUnderElevation: 6,
            elevation: 0,
            backgroundColor: Colors.teal[400],
            shadowColor: Colors.teal.withOpacity(0.4),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              titlePadding:
              const EdgeInsets.only(left: 56, bottom: 16, right: 16),
              title: Text(
                'Assigned Student',
                style: GoogleFonts.lora(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: 2.0,
                ),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Colors.teal[600]!, Colors.teal[400]!],
                  ),
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 20),
                    child: Icon(
                      Icons.person_add_alt_1,
                      size: 60,
                      color: Colors.white.withOpacity(0.15),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: _teachersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final teachers = snapshot.data ?? [];

            if (teachers.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.person_off,
                        size: 64, color: Colors.teal[200]),
                    const SizedBox(height: 12),
                    Text(
                      'No teachers found.\nAdd teachers first.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Colors.grey[500], fontSize: 15),
                    ),
                  ],
                ),
              );
            }

            return Column(
              children: [
                // "TEACHER" pill label
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.teal[300]!, width: 1.5),
                      borderRadius: BorderRadius.circular(30),
                      color: Colors.white,
                    ),
                    child: Center(
                      child: Text(
                        'TEACHER',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.teal[600],
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                  ),
                ),

                // Teacher list
                Expanded(
                  child: ListView.separated(
                    padding:
                    const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    itemCount: teachers.length,
                    separatorBuilder: (_, __) =>
                    const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final t = teachers[i];
                      return _TeacherTile(
                        teacherId: t['teacherId'] as int,
                        fullName: t['fullName'] as String,
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => _TeacherStudentsScreen(
                                teacherId: t['teacherId'] as int,
                                teacherName: t['fullName'] as String,
                              ),
                            ),
                          );
                          // Reload in case assignments changed
                          _load();
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TeacherTile extends StatelessWidget {
  final int teacherId;
  final String fullName;
  final VoidCallback onTap;

  const _TeacherTile({
    Key? key,
    required this.teacherId,
    required this.fullName,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
        const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: Colors.teal[50],
              child: Icon(Icons.person, color: Colors.teal[400], size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                fullName,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SCREEN 2 — Teacher's Assigned Students
// ═══════════════════════════════════════════════════════════════════════════════

class _TeacherStudentsScreen extends StatefulWidget {
  final int teacherId;
  final String teacherName;

  const _TeacherStudentsScreen({
    Key? key,
    required this.teacherId,
    required this.teacherName,
  }) : super(key: key);

  @override
  State<_TeacherStudentsScreen> createState() =>
      _TeacherStudentsScreenState();
}

class _TeacherStudentsScreenState extends State<_TeacherStudentsScreen> {
  late Future<List<Map<String, dynamic>>> _assignedFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    setState(() {
      _assignedFuture =
          DatabaseHelper().getStudentsByTeacher(widget.teacherId);
    });
  }

  Future<void> _removeStudent(
      int studentId, String studentName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Remove Assignment'),
        content: Text(
            'Remove "$studentName" from ${widget.teacherName}? The student will become unassigned.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[400],
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DatabaseHelper().unassignStudent(studentId);
      _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$studentName removed from assignment.'),
            backgroundColor: Colors.orange[700],
          ),
        );
      }
    }
  }

  Future<void> _goToAddStudents() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _AddStudentsScreen(
          teacherId: widget.teacherId,
          teacherName: widget.teacherName,
        ),
      ),
    );
    _load(); // refresh after returning
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.teal[400],
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Teacher: ${widget.teacherName}',
          style: GoogleFonts.lora(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 1.2,
          ),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _assignedFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final students = snapshot.data ?? [];

          return Column(
            children: [
              // Add New Student button
              Padding(
                padding:
                const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: _goToAddStudents,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add New Student'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal[500],
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),

              // Student list or empty state
              Expanded(
                child: students.isEmpty
                    ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.school_outlined,
                          size: 64,
                          color: Colors.teal[200]),
                      const SizedBox(height: 12),
                      Text(
                        'No students assigned yet.\nTap "Add New Student" to assign.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 14),
                      ),
                    ],
                  ),
                )
                    : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                      16, 8, 16, 32),
                  itemCount: students.length,
                  separatorBuilder: (_, __) =>
                  const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final s = students[i];
                    return _AssignedStudentCard(
                      fullName: s['fullName'] as String,
                      className: s['className'] as String,
                      specialNeed:
                      s['specialNeedCategory'] as String,
                      onDelete: () => _removeStudent(
                        s['studentId'] as int,
                        s['fullName'] as String,
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AssignedStudentCard extends StatelessWidget {
  final String fullName;
  final String className;
  final String specialNeed;
  final VoidCallback onDelete;

  const _AssignedStudentCard({
    Key? key,
    required this.fullName,
    required this.className,
    required this.specialNeed,
    required this.onDelete,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 26,
            backgroundColor: Colors.teal[50],
            child: Icon(Icons.school,
                color: Colors.teal[300], size: 26),
          ),
          const SizedBox(width: 12),
          // Name + class
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fullName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.teal[50],
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    className.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal[700],
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Delete button
          ElevatedButton(
            onPressed: onDelete,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[400],
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SCREEN 3 — Add Unassigned Students (filtered by class tabs)
// ═══════════════════════════════════════════════════════════════════════════════

class _AddStudentsScreen extends StatefulWidget {
  final int teacherId;
  final String teacherName;

  const _AddStudentsScreen({
    Key? key,
    required this.teacherId,
    required this.teacherName,
  }) : super(key: key);

  @override
  State<_AddStudentsScreen> createState() => _AddStudentsScreenState();
}

class _AddStudentsScreenState extends State<_AddStudentsScreen>
    with SingleTickerProviderStateMixin {
  static const List<String> _classes = [
    'Syafie',
    'Bukhari',
    'Muslim',
    'Tarmidzi',
    'Nawawi',
  ];

  late TabController _tabController;
  late Future<List<Map<String, dynamic>>> _unassignedFuture;

  // Track which students are currently being assigned (to show loading on button)
  final Set<int> _assigning = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _classes.length, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _load() {
    setState(() {
      _unassignedFuture = DatabaseHelper().getUnassignedStudents();
    });
  }

  Future<void> _assign(int studentId, String studentName) async {
    setState(() => _assigning.add(studentId));
    try {
      await DatabaseHelper()
          .assignStudentToTeacher(studentId, widget.teacherId);
      _load(); // refresh list — student disappears once assigned
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '$studentName assigned to ${widget.teacherName}.'),
            backgroundColor: Colors.teal[600],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _assigning.remove(studentId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.teal[400],
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Teacher: ${widget.teacherName}',
          style: GoogleFonts.lora(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 1.2,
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
            letterSpacing: 1.0,
          ),
          tabs: _classes
              .map((c) => Tab(text: c.toUpperCase()))
              .toList(),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _unassignedFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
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
                      Icon(Icons.check_circle_outline,
                          size: 56, color: Colors.teal[200]),
                      const SizedBox(height: 12),
                      Text(
                        'All students in $className\nare already assigned.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.grey[500], fontSize: 14),
                      ),
                    ],
                  ),
                );
              }

              return ListView.separated(
                padding:
                const EdgeInsets.fromLTRB(16, 16, 16, 32),
                itemCount: filtered.length,
                separatorBuilder: (_, __) =>
                const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final s = filtered[i];
                  final studentId = s['studentId'] as int;
                  final isAssigning = _assigning.contains(studentId);

                  return _UnassignedStudentCard(
                    fullName: s['fullName'] as String,
                    className: s['className'] as String,
                    specialNeed: s['specialNeedCategory'] as String,
                    isAssigning: isAssigning,
                    onAdd: isAssigning
                        ? null
                        : () => _assign(
                        studentId, s['fullName'] as String),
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

class _UnassignedStudentCard extends StatelessWidget {
  final String fullName;
  final String className;
  final String specialNeed;
  final bool isAssigning;
  final VoidCallback? onAdd;

  const _UnassignedStudentCard({
    Key? key,
    required this.fullName,
    required this.className,
    required this.specialNeed,
    required this.isAssigning,
    required this.onAdd,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 26,
            backgroundColor: Colors.blue[50],
            child:
            Icon(Icons.school, color: Colors.blue[300], size: 26),
          ),
          const SizedBox(width: 12),
          // Name + class badge
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fullName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    className.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue[700],
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Add button
          SizedBox(
            width: 64,
            height: 36,
            child: ElevatedButton(
              onPressed: onAdd,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue[700],
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: EdgeInsets.zero,
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              child: isAssigning
                  ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor:
                  AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
                  : const Text('Add'),
            ),
          ),
        ],
      ),
    );
  }
}