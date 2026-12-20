// lib/widgets/repair/audio_recorder_sheet.dart

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

class AudioRecorderSheet extends StatefulWidget {
  final int maxDuration;

  const AudioRecorderSheet({super.key, this.maxDuration = 180});

  @override
  State<AudioRecorderSheet> createState() => _AudioRecorderSheetState();
}

class _AudioRecorderSheetState extends State<AudioRecorderSheet> {
  final _recorder = AudioRecorder();
  Timer? _timer;
  int _seconds = 0;
  bool _isRecording = false;
  bool _hasPermission = false;
  String? _filePath;
  bool _isPaused = false;

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  // ============================================================
  Future<void> _checkPermission() async {
    try {
      final hasPermission = await _recorder.hasPermission();
      if (mounted) setState(() => _hasPermission = hasPermission);
    } catch (_) {
      if (mounted) setState(() => _hasPermission = false);
    }
  }

  // ============================================================
  Future<void> _start() async {
    if (!_hasPermission) {
      _snack(
        AppStrings.t(
          'نحتاج إذن الميكروفون',
          'Microphone permission is required',
          'L\'autorisation du microphone est requise',
        ),
      );
      return;
    }

    try {
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/rec_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: path,
      );

      _filePath = path;
      _seconds = 0;
      _isRecording = true;
      _isPaused = false;

      HapticFeedback.mediumImpact();

      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _isPaused) return;
        setState(() => _seconds++);
        if (_seconds >= widget.maxDuration) _stop();
      });

      if (mounted) setState(() {});
    } catch (e) {
      _snack(
        AppStrings.t(
          'فشل بدء التسجيل',
          'Failed to start recording',
          'Échec du démarrage',
        ),
      );
    }
  }

  // ============================================================
  Future<void> _pause() async {
    try {
      await _recorder.pause();
      setState(() => _isPaused = true);
      HapticFeedback.lightImpact();
    } catch (_) {}
  }

  Future<void> _resume() async {
    try {
      await _recorder.resume();
      setState(() => _isPaused = false);
      HapticFeedback.lightImpact();
    } catch (_) {}
  }

  Future<void> _stop() async {
    try {
      final path = await _recorder.stop();
      _timer?.cancel();
      setState(() {
        _isRecording = false;
        _isPaused = false;
        _filePath = path ?? _filePath;
      });
      HapticFeedback.mediumImpact();
    } catch (e) {
      _snack(
        AppStrings.t(
          'فشل إيقاف التسجيل',
          'Failed to stop recording',
          'Échec de l\'arrêt',
        ),
      );
    }
  }

  Future<void> _cancel() async {
    try {
      await _recorder.stop();
      if (_filePath != null) {
        final f = File(_filePath!);
        if (await f.exists()) await f.delete();
      }
    } catch (_) {}
    if (mounted) Navigator.pop(context, null);
  }

  void _confirm() {
    if (_filePath == null) return;
    Navigator.pop(context, File(_filePath!));
  }

  // ============================================================
  String get _formattedDuration {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  double get _progress =>
      widget.maxDuration > 0 ? _seconds / widget.maxDuration : 0;

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    final hasRecording = _filePath != null && !_isRecording;
    final cs = _cs;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),

            // Title
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cs.tertiary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(Icons.mic_rounded, color: cs.tertiary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        hasRecording
                            ? AppStrings.t(
                                'تسجيل جاهز',
                                'Recording ready',
                                'Enregistrement prêt',
                              )
                            : AppStrings.t(
                                'تسجيل صوتي',
                                'Audio recording',
                                'Enregistrement audio',
                              ),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasRecording
                            ? AppStrings.t(
                                'يمكنك الاستماع ثم تأكيد أو إعادة',
                                'Listen, confirm, or retry',
                                'Écoutez, confirmez ou réessayez',
                              )
                            : AppStrings.t(
                                'اضغط للبدء — الحد ${widget.maxDuration ~/ 60} دقيقة',
                                'Tap to start — max ${widget.maxDuration ~/ 60} min',
                                'Appuyez — max ${widget.maxDuration ~/ 60} min',
                              ),
                        style: TextStyle(
                          fontSize: 11,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _cancel,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),

            const SizedBox(height: 30),

            if (!_hasPermission && !hasRecording)
              _buildNoPermission()
            else if (_isRecording)
              _buildRecordingUI()
            else if (hasRecording)
              _buildPreviewUI()
            else
              _buildStartUI(),
          ],
        ),
      ),
    );
  }

  // ============================================================
  Widget _buildNoPermission() {
    final cs = _cs;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cs.error.withValues(alpha: 0.08),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.mic_off_rounded, color: cs.error, size: 44),
        ),
        const SizedBox(height: 16),
        Text(
          AppStrings.t(
            'إذن الميكروفون مرفوض',
            'Microphone permission denied',
            'Autorisation refusée',
          ),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          AppStrings.t(
            'يرجى تفعيل الإذن من إعدادات التطبيق',
            'Please enable it in app settings',
            'Activez-le dans les paramètres',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _checkPermission,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text(AppStrings.t('إعادة المحاولة', 'Retry', 'Réessayer')),
        ),
      ],
    );
  }

  Widget _buildStartUI() {
    final cs = _cs;
    return Column(
      children: [
        GestureDetector(
          onTap: _start,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [cs.error, Color.lerp(cs.error, Colors.black, .25)!],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: cs.error.withValues(alpha: .35),
                  blurRadius: 24,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: Icon(
              Icons.mic_rounded,
              color: _isDark ? Colors.black : Colors.white,
              size: 56,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          AppStrings.t(
            'اضغط لبدء التسجيل',
            'Tap to start recording',
            'Appuyez pour enregistrer',
          ),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          AppStrings.t(
            'سيتم إيقافه تلقائياً عند ${widget.maxDuration ~/ 60} دقائق',
            'Auto-stops after ${widget.maxDuration ~/ 60} min',
            'Arrêt auto après ${widget.maxDuration ~/ 60} min',
          ),
          style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _buildRecordingUI() {
    final cs = _cs;
    return Column(
      children: [
        // موجات صوتية
        SizedBox(
          height: 80,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(20, (i) {
              final height = 20.0 + (i % 5) * 8.0 + (_seconds % 3) * 6.0;
              return Container(
                width: 4,
                height: height.clamp(10, 70),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: cs.error.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 16),

        Text(
          _formattedDuration,
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w900,
            color: cs.error,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 8),

        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: _progress.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: cs.outlineVariant,
            valueColor: AlwaysStoppedAnimation<Color>(cs.error),
          ),
        ),
        const SizedBox(height: 24),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _circleButton(
              icon: Icons.delete_outline_rounded,
              color: cs.onSurfaceVariant,
              onTap: _cancel,
            ),
            const SizedBox(width: 30),
            _circleButton(
              icon: _isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              color: cs.tertiary,
              size: 68,
              iconSize: 34,
              onTap: _isPaused ? _resume : _pause,
            ),
            const SizedBox(width: 30),
            _circleButton(
              icon: Icons.stop_rounded,
              color: cs.error,
              onTap: _stop,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPreviewUI() {
    final cs = _cs;
    return Column(
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.check_circle_rounded, color: cs.primary, size: 56),
        ),
        const SizedBox(height: 16),
        Text(
          AppStrings.t(
            'تم التسجيل بنجاح',
            'Recording completed',
            'Enregistrement terminé',
          ),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: cs.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          AppStrings.t(
            'المدة: $_formattedDuration',
            'Duration: $_formattedDuration',
            'Durée : $_formattedDuration',
          ),
          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 24),

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  try {
                    if (_filePath != null) {
                      final f = File(_filePath!);
                      if (f.existsSync()) f.deleteSync();
                    }
                  } catch (_) {}
                  setState(() {
                    _filePath = null;
                    _seconds = 0;
                  });
                },
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(AppStrings.t('إعادة', 'Retry', 'Réessayer')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: cs.tertiary,
                  side: BorderSide(color: cs.tertiary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: _confirm,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(
                  AppStrings.t(
                    'تأكيد التسجيل',
                    'Confirm recording',
                    'Confirmer',
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: cs.primary,
                  foregroundColor: _isDark ? Colors.black : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _circleButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    double size = 56,
    double iconSize = 26,
  }) {
    return Material(
      color: color.withValues(alpha: 0.15),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color.withValues(alpha: 0.4), width: 2),
          ),
          child: Icon(icon, color: color, size: iconSize),
        ),
      ),
    );
  }
}
