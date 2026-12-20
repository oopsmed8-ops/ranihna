import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/payment_account_model.dart';
import '../../core/app_strings.dart';
import 'qr_viewer_screen.dart';
import '../../theme/app_radius.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class PaymentAccountCard extends StatelessWidget {
  final PaymentAccountModel account;
  final bool selected;
  final VoidCallback onSelect;

  const PaymentAccountCard({
    super.key,
    required this.account,
    required this.selected,
    required this.onSelect,
  });

  // ============================================================
  Color _color(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (account.type) {
      case 'baridimob':
        return isDark ? const Color(0xFF4DB6AC) : const Color(0xFF00897B);
      case 'ccp':
        return isDark ? const Color(0xFF64B5F6) : const Color(0xFF1976D2);
      case 'binance':
        return isDark ? const Color(0xFFFFD54F) : const Color(0xFFF0B90B);
      default:
        return Theme.of(context).colorScheme.primary;
    }
  }

  IconData get _typeIcon {
    switch (account.type) {
      case 'baridimob':
        return Icons.phone_android_rounded;
      case 'ccp':
        return Icons.account_balance_rounded;
      case 'binance':
        return Icons.currency_bitcoin_rounded;
      default:
        return Icons.payment_rounded;
    }
  }

  // ============================================================
  void _copyNumber(BuildContext context) {
    Clipboard.setData(ClipboardData(text: account.accountNumber));
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: SafeRow(
          children: [
            Icon(
              Icons.check_circle_rounded,
              color: isDark ? cs.onPrimary : Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              AppStrings.t(
                'تم نسخ رقم الحساب',
                'Account number copied',
                'Numéro de compte copié',
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        backgroundColor: isDark ? cs.surfaceContainerHighest : cs.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    HapticFeedback.lightImpact();
  }

  void _openQr(BuildContext context) {
    if (account.qrImageUrl == null || account.qrImageUrl!.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QrViewerScreen(
          imageUrl: account.qrImageUrl!,
          title: account.holderName,
        ),
      ),
    );
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = _color(context);

    final hasQr = account.qrImageUrl != null && account.qrImageUrl!.isNotEmpty;

    return Material(
      color: selected
          ? color.withValues(alpha: isDark ? .10 : .06)
          : cs.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onSelect,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: selected
                  ? color
                  : cs.outlineVariant.withValues(alpha: isDark ? .35 : .55),
              width: selected ? 1.8 : 1,
            ),
            boxShadow: selected && !isDark
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.18),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ═══ Header Row ═══
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(_typeIcon, color: color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          account.typeLabel.isNotEmpty
                              ? account.typeLabel
                              : account.type,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: color,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          account.holderName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: cs.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Radio
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? color : Colors.transparent,
                      border: Border.all(
                        color: selected
                            ? color
                            : cs.onSurfaceVariant.withValues(alpha: .6),
                        width: 2,
                      ),
                    ),
                    child: selected
                        ? Icon(
                            Icons.check_rounded,
                            color: isDark ? Colors.black : Colors.white,
                            size: 14,
                          )
                        : null,
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // ═══ Account Number + Actions ═══
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: .6),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          account.accountNumber,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                            letterSpacing: 0.5,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _iconBtn(
                      icon: Icons.copy_rounded,
                      color: color,
                      tooltip: AppStrings.t('نسخ', 'Copy', 'Copier'),
                      onTap: () => _copyNumber(context),
                      cs: cs,
                    ),
                    if (hasQr) ...[
                      const SizedBox(width: 4),
                      _iconBtn(
                        icon: Icons.qr_code_2_rounded,
                        color: color,
                        tooltip: AppStrings.t('عرض QR', 'View QR', 'Voir QR'),
                        onTap: () => _openQr(context),
                        cs: cs,
                      ),
                    ],
                  ],
                ),
              ),

              // ═══ Notes ═══
              if (account.notes != null && account.notes!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 13,
                      color: cs.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        account.notes!,
                        style: TextStyle(
                          fontSize: 11,
                          color: cs.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              // ═══ QR Preview ═══
              if (hasQr) ...[
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () => _openQr(context),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark ? cs.surfaceContainerHighest : Colors.white,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: CachedNetworkImage(
                            imageUrl: account.qrImageUrl!,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(
                              width: 60,
                              height: 60,
                              color: cs.surfaceContainerHighest,
                            ),
                            errorWidget: (_, __, ___) => Container(
                              width: 60,
                              height: 60,
                              color: cs.surfaceContainerHighest,
                              child: Icon(
                                Icons.qr_code_2_rounded,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                AppStrings.t(
                                  'مسح سريع',
                                  'Quick scan',
                                  'Scan rapide',
                                ),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: cs.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                AppStrings.t(
                                  'اضغط لعرض رمز QR',
                                  'Tap to view QR code',
                                  'Appuyez pour voir le QR',
                                ),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 12,
                          color: color,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  Widget _iconBtn({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
    required ColorScheme cs,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 18, color: color),
          ),
        ),
      ),
    );
  }
}
