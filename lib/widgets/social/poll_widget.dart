import 'package:flutter/material.dart';
import '../../services/social_service.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class PollWidget extends StatefulWidget {
  final int pollId;
  final String question;
  final List<Map<String, dynamic>> options;
  final int? userVote;
  final int totalVotes;
  final bool isEnded;
  final String? endsAt;
  final VoidCallback? onVoted;

  const PollWidget({
    super.key,
    required this.pollId,
    required this.question,
    required this.options,
    this.userVote,
    required this.totalVotes,
    this.isEnded = false,
    this.endsAt,
    this.onVoted,
  });

  @override
  State<PollWidget> createState() => _PollWidgetState();
}

class _PollWidgetState extends State<PollWidget> {
  int? _selectedOption;
  bool _voting = false;

  ColorScheme get _cs => Theme.of(context).colorScheme;

  @override
  void initState() {
    super.initState();
    _selectedOption = widget.userVote;
  }

  bool get _hasVoted => _selectedOption != null;

  Future<void> _vote(int optionId) async {
    if (_voting || widget.isEnded) return;

    setState(() => _voting = true);

    final res = await SocialService.votePoll(
      pollId: widget.pollId,
      optionId: optionId,
    );

    if (!mounted) return;

    setState(() {
      _voting = false;
      if (res['success'] == true) {
        _selectedOption = optionId;
      }
    });

    if (res['success'] == true) {
      widget.onVoted?.call();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res['message']?.toString() ??
                AppStrings.t('فشل', 'Failed', 'Échec'),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _cs.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = _cs;

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Question
          if (widget.question.isNotEmpty) ...[
            Row(
              children: [
                Icon(Icons.poll_rounded, color: cs.primary, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.question,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: cs.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],

          // Options
          ...widget.options.map(_optionTile),

          const SizedBox(height: 8),

          // Footer
          SafeRow(
            children: [
              Text(
                AppStrings.t(
                  '${widget.totalVotes} صوت',
                  '${widget.totalVotes} votes',
                  '${widget.totalVotes} voix',
                ),
                style: TextStyle(
                  fontSize: 11.5,
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (widget.isEnded)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: cs.error.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.schedule_rounded, size: 11, color: cs.error),
                      const SizedBox(width: 3),
                      Flexible(child: Text(
                        AppStrings.t('انتهى', 'Ended', 'Terminé'), maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: cs.error,
                        ),
                      )),
                    ],
                  ),
                )
              else if (widget.endsAt != null)
                SafeRow(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 12,
                      color: cs.onSurfaceVariant,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      _timeLeft(widget.endsAt!),
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _optionTile(Map<String, dynamic> option) {
    final cs = _cs;
    final optId = _toInt(option['id']);
    final optText = option['option_text']?.toString() ?? '';
    final votes = _toInt(option['vote_count']);
    final isSelected = _selectedOption == optId;
    final percentage = widget.totalVotes > 0
        ? (votes / widget.totalVotes)
        : 0.0;

    final canVote = !_hasVoted && !widget.isEnded && !_voting;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isSelected ? cs.primary.withValues(alpha: .1) : cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: canVote ? () => _vote(optId) : null,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: isSelected ? cs.primary : cs.outlineVariant,
                width: isSelected ? 1.8 : 1,
              ),
            ),
            child: Stack(
              children: [
                if (_hasVoted || widget.isEnded)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerRight,
                        widthFactor: percentage,
                        child: Container(
                          color: isSelected
                              ? cs.primary.withValues(alpha: .15)
                              : cs.primary.withValues(alpha: .06),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      if (!_hasVoted && !widget.isEnded)
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: cs.primary, width: 2),
                          ),
                          child: _voting
                              ? Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.5,
                                    color: cs.primary,
                                  ),
                                )
                              : null,
                        )
                      else
                        Icon(
                          isSelected
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: isSelected
                              ? cs.primary
                              : cs.onSurfaceVariant.withValues(alpha: .5),
                          size: 20,
                        ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          optText,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                      if (_hasVoted || widget.isEnded) ...[
                        const SizedBox(width: 8),
                        Text(
                          '${(percentage * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: isSelected
                                ? cs.primary
                                : cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _timeLeft(String iso) {
    try {
      final dt = DateTime.parse(iso.replaceFirst(' ', 'T'));
      final diff = dt.difference(DateTime.now());
      if (diff.isNegative) {
        return AppStrings.t('انتهى', 'Ended', 'Terminé');
      }
      if (diff.inHours < 24) {
        return AppStrings.t(
          '${diff.inHours} س',
          '${diff.inHours}h',
          '${diff.inHours}h',
        );
      }
      return AppStrings.t(
        '${diff.inDays} ي',
        '${diff.inDays}d',
        '${diff.inDays}j',
      );
    } catch (_) {
      return '';
    }
  }

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }
}
