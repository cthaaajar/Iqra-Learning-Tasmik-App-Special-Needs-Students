import 'dart:io';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'hijaiyah_letter.dart';

/// IQRO' PRACTICE flashcard screen.
///
/// Shows one Hijaiyah letter at a time over a forest background.
///   - Tap the letter image  -> plays the reference pronunciation.
///   - Tap the mic button    -> records the student's own voice for that
///                              letter. Recording again overwrites the old
///                              file automatically.
///   - Tap the playback button (shown once a recording exists) -> plays
///                              the student's recorded voice back.
///   - BACK / NEXT            -> move between the 28 letters.
///   - Home button            -> pops back to whichever home screen pushed
///                              this page (Teacher or Student).
///
/// Each letter's recording is saved to the app's documents directory as
/// `recordings/letter_<number>.m4a`, so progress persists across app
/// restarts and each letter keeps its own independent recording.
class IqraPracticeScreen extends StatefulWidget {
  const IqraPracticeScreen({Key? key}) : super(key: key);

  @override
  State<IqraPracticeScreen> createState() => _IqraPracticeScreenState();
}

class _IqraPracticeScreenState extends State<IqraPracticeScreen> {
  int _currentIndex = 0; // 0-based index into hijaiyahLetters

  // Two separate players, one per source type. Reusing a single AudioPlayer
  // for both AssetSource (pronunciation) and DeviceFileSource (recording)
  // can leave the native MediaPlayer/ExoPlayer mid-teardown when switching
  // quickly between the two, which shows up as repeated
  // "resetDrmState"/"cleanDrmObj" log spam and silent playback failures.
  final AudioPlayer _letterPlayer = AudioPlayer();
  final AudioPlayer _recordingPlayer = AudioPlayer();
  final AudioRecorder _recorder = AudioRecorder();

  bool _isRecording = false;
  bool _isPlayingRecording = false;
  // Stores the exact path returned by _recorder.stop() for the current
  // letter. Using the recorder's own returned path avoids any mismatch
  // between the path we pre-computed and where the file actually landed.
  String? _lastRecordingPath;
  bool _hasRecording = false; // whether a saved file exists for this letter


  HijaiyahLetter get _currentLetter => hijaiyahLetters[_currentIndex];

  @override
  void initState() {
    super.initState();
    _checkRecordingExists();

    // Stop-and-release each clip fully when it finishes, instead of
    // leaving the native player idle/looping — this is what was triggering
    // repeated DRM-state resets.
    _letterPlayer.setReleaseMode(ReleaseMode.stop);
    _recordingPlayer.setReleaseMode(ReleaseMode.stop);

    // Reset the "is playing" flag whenever the recording finishes, so the
    // playback icon flips back to its default state.
    _recordingPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _isPlayingRecording = false);
    });

    // Surface native player errors instead of letting them fail silently.
    _letterPlayer.onLog.listen((msg) => debugPrint('[letterPlayer] $msg'));
    _recordingPlayer.onLog.listen((msg) => debugPrint('[recordingPlayer] $msg'));
  }

  @override
  void dispose() {
    _letterPlayer.dispose();
    _recordingPlayer.dispose();
    _recorder.dispose();
    super.dispose();
  }

  /// Full path to the recording file for the currently shown letter.
  Future<String> _recordingPathFor(int letterNumber) async {
    final dir = await getApplicationDocumentsDirectory();
    final recordingsDir = Directory('${dir.path}/recordings');
    if (!await recordingsDir.exists()) {
      await recordingsDir.create(recursive: true);
    }
    return '${recordingsDir.path}/letter_$letterNumber.m4a';
  }

  Future<void> _checkRecordingExists() async {
    final path = await _recordingPathFor(_currentLetter.number);
    final exists = await File(path).exists();
    if (mounted) setState(() => _hasRecording = exists);
  }

  // ---------------------------------------------------------------------
  // Reference pronunciation playback (tap the letter card)
  // ---------------------------------------------------------------------
  Future<void> _playLetterSound() async {
    try {
      await _letterPlayer.stop();
      final assetPath = _currentLetter.audioAsset.replaceFirst('assets/', '');
      await _letterPlayer.play(AssetSource(assetPath));
    } catch (e) {
      debugPrint('Could not play sound for ${_currentLetter.name}: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Audio file missing for ${_currentLetter.name}')),
        );
      }
    }
  }

  // ---------------------------------------------------------------------
  // Student voice recording
  // ---------------------------------------------------------------------
  Future<void> _toggleRecording() async {
    if (_isRecording) {
      await _stopRecording();
    } else {
      await _startRecording();
    }
  }

  Future<void> _startRecording() async {
    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Microphone permission is required')),
        );
      }
      return;
    }

    // Stop any reference pronunciation or recording playback that might be
    // playing.
    await _letterPlayer.stop();
    await _recordingPlayer.stop();

    final path = await _recordingPathFor(_currentLetter.number);

    // If an old recording exists, delete it first so the new one
    // cleanly replaces it.
    final oldFile = File(path);
    if (await oldFile.exists()) {
      await oldFile.delete();
    }

    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: path,
    );

    if (mounted) setState(() => _isRecording = true);
  }

  Future<void> _stopRecording() async {
    // stop() returns the actual path where the file was saved — this is the
    // authoritative path to use for playback, not the one we pre-computed.
    final savedPath = await _recorder.stop();
    if (!mounted) return;

    if (savedPath == null) {
      debugPrint('recorder.stop() returned null — file may not have saved');
      setState(() => _isRecording = false);
      return;
    }

    // Guard against a 0-byte file (recording stopped immediately, or
    // permission was revoked mid-record).
    final file = File(savedPath);
    final fileSize = await file.exists() ? await file.length() : 0;
    debugPrint('Recording saved: $savedPath  (${fileSize} bytes)');

    if (fileSize == 0) {
      await file.delete();
      if (mounted) {
        setState(() => _isRecording = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recording was empty — please try again')),
        );
      }
      return;
    }

    // Keep a reference to the actual saved path for playback.
    _lastRecordingPath = savedPath;

    setState(() {
      _isRecording = false;
      _hasRecording = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Recording saved')),
    );
  }

  // ---------------------------------------------------------------------
  // Student voice playback
  // ---------------------------------------------------------------------
  Future<void> _playRecording() async {
    // Prefer the path returned by recorder.stop() for the freshest recording.
    // Fall back to the computed path for recordings saved in a previous session.
    final path = _lastRecordingPath ?? await _recordingPathFor(_currentLetter.number);
    final file = File(path);

    if (!await file.exists()) {
      debugPrint('No recording file found at $path');
      if (mounted) setState(() => _hasRecording = false);
      return;
    }

    final fileSize = await file.length();
    if (fileSize == 0) {
      debugPrint('Recording file is empty at $path');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recording is empty — please record again')),
        );
      }
      return;
    }

    debugPrint('Playing recording: $path  ($fileSize bytes)');

    try {
      await _recordingPlayer.stop();
      setState(() => _isPlayingRecording = true);
      await _recordingPlayer.play(DeviceFileSource(path));
    } catch (e) {
      debugPrint('Could not play recording for ${_currentLetter.name}: $e');
      if (mounted) {
        setState(() => _isPlayingRecording = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not play your recording')),
        );
      }
    }
  }

  Future<void> _deleteRecording() async {
    final path = await _recordingPathFor(_currentLetter.number);
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
    if (!mounted) return;
    setState(() {
      _hasRecording = false;
      _isPlayingRecording = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Recording deleted')),
    );
  }

  Future<void> _confirmDeleteRecording() async {
    // Stop playback first so we're not deleting a file that's in use.
    await _recordingPlayer.stop();
    if (mounted) setState(() => _isPlayingRecording = false);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete recording?'),
        content: Text(
          "This will remove your recorded voice for letter \"${_currentLetter.name}\". This cannot be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red[700]),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _deleteRecording();
    }
  }


  Future<void> _goNext() async {
    if (_currentIndex < hijaiyahLetters.length - 1) {
      await _switchLetter(_currentIndex + 1);
    }
  }

  Future<void> _goBack() async {
    if (_currentIndex > 0) {
      await _switchLetter(_currentIndex - 1);
    }
  }

  Future<void> _switchLetter(int newIndex) async {
    if (_isRecording) {
      await _stopRecording();
    }
    await _letterPlayer.stop();
    await _recordingPlayer.stop();
    setState(() {
      _currentIndex = newIndex;
      _isPlayingRecording = false;
      _lastRecordingPath = null; // clear so next letter looks up its own file
    });
    await _checkRecordingExists();
  }

  void _goHome() {
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isFirst = _currentIndex == 0;
    final isLast = _currentIndex == hijaiyahLetters.length - 1;

    return Scaffold(
      body: Stack(
        children: [
          // Background
          Positioned.fill(
            child: Image.asset(
              'assets/images/forest_background.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top row: home button + progress indicator
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildHomeButton(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_currentLetter.number} / ${hijaiyahLetters.length}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Letter card + name label + recording controls
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: _playLetterSound,
                          child: Container(
                            width: 260,
                            height: 360,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.lightBlue[200]!,
                                width: 4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.15),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Image.asset(
                              _currentLetter.imageAsset,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Icon(
                          Icons.volume_up,
                          color: Colors.white.withOpacity(0.9),
                          size: 22,
                        ),
                        const SizedBox(height: 18),

                        // ---- Recording controls ----
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildMicButton(),
                            if (_hasRecording && !_isRecording) ...[
                              const SizedBox(width: 16),
                              _buildPlaybackButton(),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isRecording
                              ? 'Recording... tap to stop'
                              : _hasRecording
                              ? 'Your voice saved · hold play to delete'
                              : 'Tap mic to record your voice',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.95),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            shadows: const [
                              Shadow(
                                color: Colors.black45,
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom navigation: BACK / NEXT
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildNavButton(
                        label: 'BACK',
                        onTap: isFirst ? null : _goBack,
                      ),
                      _buildNavButton(
                        label: 'NEXT',
                        onTap: isLast ? null : _goNext,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeButton() {
    return GestureDetector(
      onTap: _goHome,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.orange[400],
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: const Icon(Icons.home, color: Colors.white, size: 24),
      ),
    );
  }

  Widget _buildMicButton() {
    return GestureDetector(
      onTap: _toggleRecording,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: _isRecording ? Colors.red[600] : Colors.teal[500],
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.25),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(
          _isRecording ? Icons.stop : Icons.mic,
          color: Colors.white,
          size: 26,
        ),
      ),
    );
  }

  Widget _buildPlaybackButton() {
    return GestureDetector(
      onTap: _playRecording,
      onLongPress: _confirmDeleteRecording,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: _isPlayingRecording ? Colors.amber[700] : Colors.blue[600],
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.25),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(
          _isPlayingRecording ? Icons.graphic_eq : Icons.play_arrow,
          color: Colors.white,
          size: 26,
        ),
      ),
    );
  }

  Widget _buildNavButton({
    required String label,
    required VoidCallback? onTap,
  }) {
    final bool enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 120,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: enabled
                ? [Colors.orange[400]!, Colors.orange[700]!]
                : [Colors.grey[400]!, Colors.grey[500]!],
          ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }
}