import 'package:flutter/material.dart';
import '../screens/database_helper.dart';

/// Shows the 5 IQRO' levels for one student. Each level's checkbox turns
/// green only when all 30 MS pages for that level have a recorded scale.
/// Tapping a level opens [TasmikTeacherScaleScreen] to record/edit it.
///
/// Expects a Map via ModalRoute arguments:
/// { 'studentId': int, 'studentName': String, 'teacherId': int, 'className': String }
class TasmikLevelScreen extends StatefulWidget {
  const TasmikLevelScreen({Key? key}) : super(key: key);

  @override
  State<TasmikLevelScreen> createState() => _TasmikLevelScreenState();
}

class _TasmikLevelScreenState extends State<TasmikLevelScreen> {
  late int _studentId;
  late String _studentName;
  late int _teacherId;
  late Future<Map<int, int>> _completionFuture;
  bool _argsLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_argsLoaded) {
      final args = ModalRoute.of(context)!.settings.arguments as Map;
      _studentId = args['studentId'] as int;
      _studentName = args['studentName'] as String;
      _teacherId = args['teacherId'] as int;
      _completionFuture =
          DatabaseHelper().getCompletionCountsByLevel(_studentId);
      _argsLoaded = true;
    }
  }

  void _refresh() {
    setState(() {
      _completionFuture =
          DatabaseHelper().getCompletionCountsByLevel(_studentId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: const Color(0xFF7B1846),
        elevation: 0,
        centerTitle: true,
        title: Text(
          _studentName,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      body: FutureBuilder<Map<int, int>>(
        future: _completionFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final counts = snapshot.data ?? {};

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: 5,
            itemBuilder: (context, index) {
              final level = index + 1;
              final recorded = counts[level] ?? 0;
              final isComplete = recorded >= 30;

              return GestureDetector(
                onTap: () async {
                  await Navigator.pushNamed(
                    context,
                    '/tasmik_teacher_scale',
                    arguments: {
                      'studentId': _studentId,
                      'studentName': _studentName,
                      'teacherId': _teacherId,
                      'iqraLevel': level,
                    },
                  );
                  _refresh();
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "IQRO' $level",
                        style: const TextStyle(
                          color: Color(0xFFD2691E),
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            '$recorded/30',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            isComplete
                                ? Icons.check_box
                                : Icons.check_box_outline_blank,
                            color: isComplete ? Colors.green : Colors.grey[400],
                            size: 26,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}