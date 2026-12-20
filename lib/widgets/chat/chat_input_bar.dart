// lib/widgets/chat/chat_input_bar.dart

import 'dart:async';
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../core/app_strings.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class ChatInputBar extends StatefulWidget {
  final TextEditingController controller;
  final bool sending;
  final bool uploading;
  final ValueChanged<String> onTextChanged;
  final VoidCallback onSend;
  final VoidCallback onPickImage;
  final VoidCallback onTakePhoto;
  final VoidCallback onPickVideo;
  final VoidCallback onPickFile;
  final VoidCallback onPickLocation;

  final Future<void> Function()? onVoiceRecordingStart;
  final ValueChanged<Duration>? onVoiceRecordingUpdate;
  final void Function(bool cancelled)? onVoiceRecordingEnd;

  const ChatInputBar({
    super.key,
    required this.controller,
    required this.sending,
    required this.uploading,
    required this.onTextChanged,
    required this.onSend,
    required this.onPickImage,
    required this.onTakePhoto,
    required this.onPickVideo,
    required this.onPickFile,
    required this.onPickLocation,
    this.onVoiceRecordingStart,
    this.onVoiceRecordingUpdate,
    this.onVoiceRecordingEnd,
  });

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar>
    with SingleTickerProviderStateMixin {
  // ═══════════════════════════════════════════════════════════════
  // Animation
  // ═══════════════════════════════════════════════════════════════
  late AnimationController _toggleAnim;
  late Animation<double> _rotation;
  late Animation<double> _scale;

  // ═══════════════════════════════════════════════════════════════
  // Recording state
  // ═══════════════════════════════════════════════════════════════
  bool _isRecording = false;
  bool _cancelZone = false;
  Duration _recordingDuration = Duration.zero;
  Timer? _recordTimer;
  Offset _touchStart = Offset.zero;
  double _dragDistance = 0;

  bool get _hasText => widget.controller.text.trim().isNotEmpty;

  // ═══════════════════════════════════════════════════════════════
  // Theme helpers
  // ═══════════════════════════════════════════════════════════════
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  // ═══════════════════════════════════════════════════════════════
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onCtrlChanged);
    _toggleAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _rotation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _toggleAnim, curve: Curves.easeOutBack));
    _scale = Tween<double>(
      begin: 0.7,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _toggleAnim, curve: Curves.easeOutBack));
    if (_hasText) _toggleAnim.value = 1.0;
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onCtrlChanged);
    _toggleAnim.dispose();
    _recordTimer?.cancel();
    super.dispose();
  }

  void _onCtrlChanged() {
    if (!mounted) return;
    final hasText = _hasText;
    if (hasText && _toggleAnim.value < 1) {
      _toggleAnim.forward();
    } else if (!hasText && _toggleAnim.value > 0) {
      _toggleAnim.reverse();
    }
    setState(() {});
  }

  // ═══════════════════════════════════════════════════════════════
  // Recording
  // ═══════════════════════════════════════════════════════════════
  Future<void> _startRecording() async {
    if (widget.onVoiceRecordingStart == null) return;
    HapticFeedback.mediumImpact();
    await widget.onVoiceRecordingStart!();
    if (!mounted) return;

    setState(() {
      _isRecording = true;
      _recordingDuration = Duration.zero;
      _cancelZone = false;
      _dragDistance = 0;
    });

    _recordTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) return;
      setState(() {
        _recordingDuration += const Duration(milliseconds: 100);
      });
      widget.onVoiceRecordingUpdate?.call(_recordingDuration);
    });
  }

  void _endRecording({bool cancelled = false}) {
    if (!_isRecording) return;
    _recordTimer?.cancel();
    _recordTimer = null;

    HapticFeedback.lightImpact();

    setState(() {
      _isRecording = false;
      _cancelZone = false;
    });

    widget.onVoiceRecordingEnd?.call(cancelled);
  }

  void _onPanStart(DragStartDetails d) {
    _touchStart = d.globalPosition;
    _startRecording();
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (!_isRecording) return;
    _dragDistance = d.globalPosition.dx - _touchStart.dx;
    final shouldCancel = _dragDistance < -80;
    if (shouldCancel != _cancelZone) {
      HapticFeedback.selectionClick();
      setState(() => _cancelZone = shouldCancel);
    }
  }

  void _onPanEnd(DragEndDetails d) {
    _endRecording(cancelled: _cancelZone);
  }

  // ═══════════════════════════════════════════════════════════════
  // Build
  // ═══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      decoration: BoxDecoration(
        color: _cs.surface,
        border: Border(
          top: BorderSide(color: _cs.outlineVariant.withValues(alpha: .5)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: _isRecording ? _buildRecordingPanel() : _buildInputRow(),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Normal input row
  // ═══════════════════════════════════════════════════════════════
  Widget _buildInputRow() {
    return Row(
      textDirection: Directionality.of(context),
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _attachButton(),
        const SizedBox(width: 6),
        Expanded(child: _textField()),
        const SizedBox(width: 6),
        _actionButton(),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Attachment button
  // ═══════════════════════════════════════════════════════════════
  Widget _attachButton() {
    return Tooltip(
      message: AppStrings.t('إرفاق', 'Attach', 'Joindre'),
      waitDuration: const Duration(milliseconds: 400),
      child: Material(
        color: _cs.surfaceContainerHighest,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: widget.uploading ? null : _showAttachSheet,
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _cs.outlineVariant),
            ),
            child: widget.uploading
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _cs.primary,
                    ),
                  )
                : Icon(Icons.add_rounded, color: _cs.primary, size: 22),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Text field
  // ═══════════════════════════════════════════════════════════════
  Widget _textField() {
    return Container(
      constraints: const BoxConstraints(minHeight: 44, maxHeight: 130),
      decoration: BoxDecoration(
        color: _cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _cs.outlineVariant),
      ),
      child: TextField(
        controller: widget.controller,
        minLines: 1,
        maxLines: 6,
        textInputAction: TextInputAction.newline,
        onChanged: widget.onTextChanged,
        textDirection: Directionality.of(context),
        keyboardType: TextInputType.multiline,
        style: TextStyle(fontSize: 14.5, height: 1.4, color: _cs.onSurface),
        decoration: InputDecoration(
          hintText: AppStrings.t(
            'اكتب رسالة...',
            'Type a message...',
            'Écrivez un message...',
          ),
          hintStyle: TextStyle(
            fontSize: 14,
            color: _cs.onSurfaceVariant.withValues(alpha: .7),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 12,
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Action button (mic ↔ send)
  // ═══════════════════════════════════════════════════════════════
  Widget _actionButton() {
    final canSend = _hasText && !widget.sending;
    final showVoice = !_hasText && widget.onVoiceRecordingStart != null;

    return GestureDetector(
      onPanStart: showVoice ? _onPanStart : null,
      onPanUpdate: showVoice ? _onPanUpdate : null,
      onPanEnd: showVoice ? _onPanEnd : null,
      child: AnimatedBuilder(
        animation: _toggleAnim,
        builder: (_, __) {
          final isSendPhase = _toggleAnim.value > 0.5;

          return Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isSendPhase
                    ? (canSend
                          ? [_cs.primary, _darken(_cs.primary, .25)]
                          : [_cs.outlineVariant, _cs.outlineVariant])
                    : [_cs.primary, _darken(_cs.primary, .25)],
              ),
              shape: BoxShape.circle,
              boxShadow: (canSend || showVoice)
                  ? [
                      BoxShadow(
                        color: _cs.primary.withValues(alpha: 0.30),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: canSend
                    ? () {
                        HapticFeedback.lightImpact();
                        widget.onSend();
                      }
                    : null,
                child: Center(
                  child: widget.sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Transform.rotate(
                          angle: _rotation.value * 0.5,
                          child: ScaleTransition(
                            scale: _scale,
                            child: Icon(
                              isSendPhase
                                  ? Icons.send_rounded
                                  : Icons.mic_rounded,
                              color: isSendPhase && !canSend
                                  ? _cs.onSurfaceVariant
                                  : Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Recording panel
  // ═══════════════════════════════════════════════════════════════
  Widget _buildRecordingPanel() {
    final canceled = _cancelZone;
    final seconds = _recordingDuration.inSeconds;
    final millis = (_recordingDuration.inMilliseconds % 1000) ~/ 100;
    final timeLabel =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}.$millis';

    return Row(
      textDirection: Directionality.of(context),
      children: [
        // Cancel button (appears on drag)
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: canceled ? 44 : 0,
          height: 44,
          margin: EdgeInsets.only(left: canceled ? 6 : 0),
          decoration: BoxDecoration(
            color: _cs.error.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: canceled
              ? Icon(Icons.close_rounded, color: _cs.error, size: 20)
              : null,
        ),

        // Recording area
        Expanded(
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: canceled
                  ? _cs.error.withValues(alpha: 0.10)
                  : _cs.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: canceled
                    ? _cs.error.withValues(alpha: 0.4)
                    : _cs.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                _PulsingDot(color: canceled ? _cs.error : _cs.error),
                const SizedBox(width: 10),
                Expanded(
                  child: _Waveform(color: canceled ? _cs.error : _cs.primary),
                ),
                const SizedBox(width: 10),
                Text(
                  timeLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: canceled ? _cs.error : _cs.primary,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(width: 6),

        // Active recording button
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: canceled ? _cs.error : _cs.primary,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: (canceled ? _cs.error : _cs.primary).withValues(
                  alpha: 0.35,
                ),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            canceled ? Icons.delete_rounded : Icons.mic_rounded,
            color: Colors.white,
            size: 20,
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Attach sheet
  // ═══════════════════════════════════════════════════════════════
  void _showAttachSheet() {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: _cs.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: _cs.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SafeRow(
                children: [
                  Icon(Icons.attach_file_rounded, color: _cs.primary, size: 22),
                  const SizedBox(width: 10),
                  Text(
                    AppStrings.t('إرفاق', 'Attach', 'Joindre'),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: _cs.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 100,
                ),
                children: [
                  _quickAction(
                    icon: Icons.photo_library_rounded,
                    label: AppStrings.t('معرض الصور', 'Gallery', 'Galerie'),
                    color: _cs.primary,
                    onTap: () {
                      Navigator.pop(context);
                      widget.onPickImage();
                    },
                  ),
                  _quickAction(
                    icon: Icons.camera_alt_rounded,
                    label: AppStrings.t('الكاميرا', 'Camera', 'Caméra'),
                    color: AppColors.store,
                    onTap: () {
                      Navigator.pop(context);
                      widget.onTakePhoto();
                    },
                  ),
                  _quickAction(
                    icon: Icons.videocam_rounded,
                    label: AppStrings.t('فيديو', 'Video', 'Vidéo'),
                    color: _cs.error,
                    onTap: () {
                      Navigator.pop(context);
                      widget.onPickVideo();
                    },
                  ),
                  _quickAction(
                    icon: Icons.description_rounded,
                    label: AppStrings.t('ملف', 'File', 'Fichier'),
                    color: _cs.tertiary,
                    onTap: () {
                      Navigator.pop(context);
                      widget.onPickFile();
                    },
                  ),
                  _quickAction(
                    icon: Icons.location_on_rounded,
                    label: AppStrings.t('الموقع', 'Location', 'Position'),
                    color: _cs.primary,
                    onTap: () {
                      Navigator.pop(context);
                      widget.onPickLocation();
                    },
                  ),
                  _quickAction(
                    icon: Icons.emoji_emotions_rounded,
                    label: AppStrings.t('إيموجي', 'Emoji', 'Émoji'),
                    color: const Color(0xFFBA68C8),
                    onTap: () {
                      Navigator.pop(context);
                      _snack(
                        AppStrings.t(
                          'سيُضاف قريباً',
                          'Coming soon',
                          'Bientôt disponible',
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: color.withValues(alpha: 0.22)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  static Color _darken(Color c, double amount) {
    return Color.lerp(c, Colors.black, amount) ?? c;
  }
}

// ═══════════════════════════════════════════════════════════════
// Pulsing dot
// ═══════════════════════════════════════════════════════════════
class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: widget.color.withValues(alpha: 0.5 + _ctrl.value * 0.5),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: widget.color.withValues(alpha: 0.4 * _ctrl.value),
              blurRadius: 8 * _ctrl.value,
              spreadRadius: 2 * _ctrl.value,
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Waveform
// ═══════════════════════════════════════════════════════════════
class _Waveform extends StatefulWidget {
  final Color color;
  const _Waveform({required this.color});

  @override
  State<_Waveform> createState() => _WaveformState();
}

class _WaveformState extends State<_Waveform>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  final _random = List.generate(24, (i) => 0.2 + (i % 5) * 0.15);

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => SizedBox(
        height: 26,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(_random.length, (i) {
            final phase = (_ctrl.value + i * 0.07) % 1.0;
            final h =
                (0.3 + _random[i] * 0.7) *
                (0.5 + (1 - (phase - 0.5).abs() * 2) * 0.5);
            return Container(
              width: 2.5,
              height: 26 * h,
              decoration: BoxDecoration(
                color: widget.color.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        ),
      ),
    );
  }
}
