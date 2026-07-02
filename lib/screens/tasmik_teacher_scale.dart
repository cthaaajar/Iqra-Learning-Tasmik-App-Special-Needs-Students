import 'package:flutter/material.dart';
import '../screens/database_helper.dart';

/// Records the 1-30 MS (page) scale assessments for one student at one
/// IQRO' level. Saving persists every rated MS to the tasmik_iqra table
/// with its date, level, page number, and scale (1-5).
///
/// Expects a Map via ModalRoute arguments:
/// { 'studentId': int, 'studentName': String, 'teacherId': int, 'iqraLevel': int }
class TasmikTeacherScaleScreen extends StatefulWidget {
  const TasmikTeacherScaleScreen({Key? key}) : super(key: key);

  @override
  State<TasmikTeacherScaleScreen> createState() =>
      _TasmikTeacherScaleScreenState();
}

class _TasmikTeacherScaleScreenState extends State<TasmikTeacherScaleScreen> {
  static const int totalMs = 30;

  late int _studentId;
  late String _studentName;
  late int _teacherId;
  late int _iqraLevel;
  bool _argsLoaded = false;
  bool _isLoading = true;
  bool _isSaving = false;

  final List<int?> _scales = List<int?>.filled(totalMs, null);
  final List<String?> _dates = List<String?>.filled(totalMs, null);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_argsLoaded) {
      final args = ModalRoute.of(context)!.settings.arguments as Map;
      _studentId = args['studentId'] as int;
      _studentName = args['studentName'] as String;
      _teacherId = args['teacherId'] as int;
      _iqraLevel = args['iqraLevel'] as int;
      _argsLoaded = true;
      _loadExistingRecords();
    }
  }

  Future<void> _loadExistingRecords() async {
    final records =
    await DatabaseHelper().getTasmikRecords(_studentId, _iqraLevel);
    if (!mounted) return;
    setState(() {
      for (var r in records) {
        if (r.pageNumber >= 1 && r.pageNumber <= totalMs) {
          _scales[r.pageNumber - 1] = r.scaleRating;
          _dates[r.pageNumber - 1] = r.evaluationDate;
        }
      }
      _isLoading = false;
    });
  }

  String _today() {
    final now = DateTime.now();
    return '${now.day}/${now.month}/${now.year}';
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final db = DatabaseHelper();
    for (int i = 0; i < totalMs; i++) {
      if (_scales[i] != null) {
        await db.upsertTasmikRecord(
          studentId: _studentId,
          teacherId: _teacherId,
          iqraLevel: _iqraLevel,
          pageNumber: i + 1,
          scaleRating: _scales[i]!,
          evaluationDate: _dates[i] ?? _today(),
        );
      }
    }
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Progress saved')),
    );
    Navigator.pop(context, true);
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
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: ElevatedButton(
                onPressed: _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[700],
                  shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                child: _isSaving
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
                    : const Text(
                  'SAVE',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: totalMs,
        itemBuilder: (context, index) => _buildMsCard(index),
      ),
    );
  }

  Widget _buildMsCard(int index) {
    final msNumber = index + 1;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: Colors.amber[400],
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Text(
              'MS $msNumber',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text('Date: ${_dates[index] ?? ''}'),
          ),
          const Text(
            'SKALA',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(5, (i) {
                final value = i + 1;
                final selected = _scales[index] == value;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _scales[index] = value;
                      _dates[index] = _today();
                    });
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$value'),
                      const SizedBox(width: 4),
                      Icon(
                        selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: selected ? Colors.green : Colors.grey,
                        size: 20,
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}