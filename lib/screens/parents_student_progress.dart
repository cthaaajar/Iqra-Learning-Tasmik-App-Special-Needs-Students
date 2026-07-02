import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../screens/database_helper.dart';

/// Student/parent-facing "My Progress" screen.
/// Shows the student's Iqra' 1-6 status (DONE / IN PROGRESS / -) derived
/// from their current recorded progress, plus the latest M/S scale and the
/// teacher's note — all pulled live from the database.
///
/// Pass the logged-in [User] and their [StudentProfile] in via constructor.
class ParentsStudentProgressScreen extends StatefulWidget {
  final User user;
  final StudentProfile student;

  const ParentsStudentProgressScreen({
    Key? key,
    required this.user,
    required this.student,
  }) : super(key: key);

  @override
  State<ParentsStudentProgressScreen> createState() =>
      _ParentsStudentProgressScreenState();
}

class _ParentsStudentProgressScreenState
    extends State<ParentsStudentProgressScreen> {
  static const int _totalLevels = 6;

  late Future<_ProgressData> _dataFuture;

  @override
  void initState() {
    super.initState();
    _dataFuture = _loadData();
  }

  Future<_ProgressData> _loadData() async {
    final db = DatabaseHelper();
    final progress = await db.getCurrentProgress(widget.student.studentId);
    // Re-fetch the student profile so the note is always up to date,
    // in case the teacher edited it after this screen's profile was loaded.
    final freshStudent =
        await db.getStudentByUserId(widget.user.userId) ?? widget.student;

    return _ProgressData(
      iqraLevel: progress?['iqraLevel'],
      pageNumber: progress?['pageNumber'],
      note: freshStudent.progressNote,
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _dataFuture = _loadData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        toolbarHeight: 90,
        backgroundColor: Colors.blue[700],
        elevation: 0,
        centerTitle: false,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: Text(
                  'SK',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${widget.user.fullName} (Student)',
                    style: GoogleFonts.lora(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 1.5,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${widget.student.parentsName} (Ibu)',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
          child: FutureBuilder<_ProgressData>(
            future: _dataFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 60),
                  child: Center(
                    child: Text('Failed to load progress: ${snapshot.error}'),
                  ),
                );
              }

              final data = snapshot.data!;
              final currentLevel = data.iqraLevel;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    "Student's Progress",
                    style: GoogleFonts.lora(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.blue[700],
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ----- Floating progress table -----
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue[700]!.withOpacity(0.12),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: List.generate(_totalLevels, (i) {
                        final level = i + 1;
                        final status = _statusFor(level, currentLevel);
                        final isLast = level == _totalLevels;

                        return Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            border: isLast
                                ? null
                                : Border(
                              bottom: BorderSide(
                                color: Colors.grey[200]!,
                                width: 1,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Iqro' $level",
                                style: TextStyle(
                                  color: Colors.blue[900],
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 6),
                                decoration: BoxDecoration(
                                  color: status.bgColor,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  status.label,
                                  style: TextStyle(
                                    color: status.textColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ----- Floating status + note card -----
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue[700]!.withOpacity(0.12),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          currentLevel == null
                              ? 'Not started yet'
                              : 'In Progress',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: Colors.blue[900],
                          ),
                        ),
                        if (currentLevel != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE3F6E8),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              "Iqro' $currentLevel - M/S ${data.pageNumber}",
                              style: const TextStyle(
                                color: Color(0xFF1E8E3E),
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        Text(
                          'Note',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: Colors.blue[900],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            data.note.isEmpty
                                ? 'No notes from your teacher yet.'
                                : data.note,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: data.note.isEmpty
                                  ? Colors.grey[500]
                                  : Colors.black87,
                              fontStyle: data.note.isEmpty
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  _LevelStatus _statusFor(int level, int? currentLevel) {
    if (currentLevel == null) {
      return _LevelStatus('-', Colors.grey[200]!, Colors.grey[600]!);
    }
    if (level < currentLevel) {
      return _LevelStatus(
          'DONE', const Color(0xFFE3F6E8), const Color(0xFF1E8E3E));
    }
    if (level == currentLevel) {
      return _LevelStatus(
          'IN PROGRESS', const Color(0xFFFFF1DB), const Color(0xFFE08A00));
    }
    return _LevelStatus('-', Colors.grey[200]!, Colors.grey[600]!);
  }
}

class _ProgressData {
  final int? iqraLevel;
  final int? pageNumber;
  final String note;

  _ProgressData({this.iqraLevel, this.pageNumber, required this.note});
}

class _LevelStatus {
  final String label;
  final Color bgColor;
  final Color textColor;
  _LevelStatus(this.label, this.bgColor, this.textColor);
}