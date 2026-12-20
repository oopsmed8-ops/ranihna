// lib/screens/checkout_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_locale.dart';
import '../core/app_strings.dart';
import '../core/localized_text.dart';
import '../core/tracking_manager.dart';
import '../models/cart_item_model.dart';
import '../services/order_service.dart';
import '../services/store_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_text_field.dart';

/// ============================================================
/// CheckoutScreen — إتمام الطلب (متجر)
/// ============================================================
///
/// ✅ v2.0 — order_code في نافذة النجاح + ترجمة كاملة
///           + Dark Mode دقيق + إصلاح overflow
class CheckoutScreen extends StatefulWidget {
  final List<CartItemModel> items;
  final double total;

  const CheckoutScreen({super.key, required this.items, required this.total});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _customLocation = TextEditingController();

  String _locationType = 'home';
  bool _submitting = false;

  // ============================================================
  // Locations (مترجمة)
  // ============================================================
  List<Map<String, String>> get _locations => [
    {
      'key': 'home',
      'label': AppStrings.t('🏠 المنزل', '🏠 Home', '🏠 Domicile'),
      'hint': AppStrings.t(
        'توصيل إلى المنزل',
        'Delivery to home',
        'Livraison à domicile',
      ),
    },
    {
      'key': 'work',
      'label': AppStrings.t('🏢 العمل', '🏢 Work', '🏢 Travail'),
      'hint': AppStrings.t(
        'توصيل إلى مقر العمل',
        'Delivery to workplace',
        'Livraison au lieu de travail',
      ),
    },
    {
      'key': 'custom',
      'label': AppStrings.t(
        '✏️ عنوان آخر',
        '✏️ Another address',
        '✏️ Une autre adresse',
      ),
      'hint': AppStrings.t(
        'اكتب عنوانك بالتفصيل',
        'Enter your full address',
        'Saisissez votre adresse complète',
      ),
    },
  ];

  String get _finalLocation {
    switch (_locationType) {
      case 'home':
        return AppStrings.t('المنزل', 'Home', 'Domicile');
      case 'work':
        return AppStrings.t('مقر العمل', 'Workplace', 'Lieu de travail');
      case 'custom':
        return _customLocation.text.trim();
      default:
        return '';
    }
  }

  // ============================================================
  // Submit
  // ============================================================
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_locationType == 'custom' && _customLocation.text.trim().isEmpty) {
      _snack(
        AppStrings.t(
          '⚠️ الرجاء إدخال العنوان',
          '⚠️ Please enter the address',
          '⚠️ Veuillez saisir l’adresse',
        ),
        isError: true,
      );
      return;
    }
    if (widget.items.isEmpty) {
      _snack(
        AppStrings.t(
          '⚠️ السلة فارغة',
          '⚠️ The cart is empty',
          '⚠️ Le panier est vide',
        ),
        isError: true,
      );
      return;
    }

    setState(() => _submitting = true);
    TrackingManager.trackClick(
      'checkout_submit',
      AppStrings.t('إتمام الطلب', 'Checkout', 'Passer la commande'),
      'CheckoutScreen',
    );

    final res = await OrderService.createOrder(
      items: widget.items,
      totalPrice: widget.total,
      location: _finalLocation,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (res['success'] == true) {
      await StoreService.clearCart();

      if (!mounted) return;

      // ✅ v2.0 — استخراج order_code
      final orderCode =
          res['order_reference']?.toString() ?? res['order_code']?.toString();
      final orderId = res['order_id'] is int
          ? res['order_id'] as int
          : int.tryParse(res['order_id']?.toString() ?? '');

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => _successDialog(orderId, orderCode),
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } else {
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              '❌ فشل الطلب',
              '❌ Order failed',
              '❌ Échec de la commande',
            ),
        isError: true,
      );
    }
  }

  void _snack(String msg, {required bool isError}) {
    if (!mounted) return;
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError
            ? AppColors.error
            : scheme.surfaceContainerHighest,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _customLocation.dispose();
    super.dispose();
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: scheme.surface,
        appBar: AppBar(
          leading: const BackButton(),
          title: LText(
            AppStrings.t('إتمام الطلب', 'Checkout', 'Passer la commande'),
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: scheme.onSurface,
            ),
          ),
          backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: scheme.onSurface),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _summaryCard(context),
                  const SizedBox(height: 16),
                  _locationCard(context),
                  const SizedBox(height: 16),
                  _totalCard(context),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: _bottomBar(context),
      ),
    );
  }

  // ============================================================
  // Card Wrapper
  // ============================================================
  Widget _baseCard(BuildContext context, {required Widget child}) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
            : scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.55),
        ),
        boxShadow: isDark ? null : AppShadows.soft,
      ),
      child: child,
    );
  }

  // ============================================================
  // Summary Card
  // ============================================================
  Widget _summaryCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return _baseCard(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.shopping_bag_rounded, color: scheme.primary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: LText(
                  AppStrings.t(
                    'ملخّص الطلب',
                    'Order summary',
                    'Résumé de la commande',
                  ),
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${widget.items.length}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...widget.items.map((item) => _itemRow(context, item)),
        ],
      ),
    );
  }

  Widget _itemRow(BuildContext context, CartItemModel item) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: isDark ? 0.20 : 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '×${item.quantity}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? const Color(0xFF81C784) : AppColors.success,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${item.lineTotal.toStringAsFixed(0)} DA',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: isDark ? const Color(0xFF81C784) : AppColors.success,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Location Card
  // ============================================================
  Widget _locationCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return _baseCard(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: AppColors.flexy,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: LText(
                  AppStrings.t(
                    'عنوان التوصيل',
                    'Delivery address',
                    'Adresse de livraison',
                  ),
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._locations.map((loc) => _locationTile(context, loc)),
          if (_locationType == 'custom') ...[
            const SizedBox(height: 10),
            AppTextField(
              controller: _customLocation,
              label: AppStrings.t(
                'العنوان بالتفصيل',
                'Full address',
                'Adresse complète',
              ),
              icon: Icons.edit_location_alt_outlined,
              maxLines: 2,
            ),
          ],
        ],
      ),
    );
  }

  Widget _locationTile(BuildContext context, Map<String, String> loc) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selected = _locationType == loc['key'];

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected
            ? AppColors.flexy.withValues(alpha: isDark ? 0.18 : 0.08)
            : scheme.surfaceContainerHighest.withValues(
                alpha: isDark ? 0.35 : 0.55,
              ),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () => setState(() => _locationType = loc['key']!),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: selected
                    ? AppColors.flexy
                    : scheme.outlineVariant.withValues(
                        alpha: isDark ? 0.30 : 0.55,
                      ),
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Radio<String>(
                  value: loc['key']!,
                  groupValue: _locationType,
                  onChanged: (v) => setState(() => _locationType = v!),
                  activeColor: AppColors.flexy,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        loc['label']!,
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        loc['hint']!,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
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

  // ============================================================
  // Total Card
  // ============================================================
  Widget _totalCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.success.withValues(alpha: isDark ? 0.15 : 0.08),
            AppColors.success.withValues(alpha: isDark ? 0.05 : 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.success.withValues(alpha: isDark ? 0.35 : 0.20),
        ),
      ),
      child: Column(
        children: [
          _totalRow(
            context,
            AppStrings.t('عدد المنتجات', 'Items', 'Articles'),
            '${widget.items.length}',
          ),
          const SizedBox(height: 6),
          _totalRow(
            context,
            AppStrings.t('التوصيل', 'Delivery', 'Livraison'),
            AppStrings.t('مجاني', 'Free', 'Gratuit'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: LText(
                  AppStrings.t('المجموع النهائي', 'Final total', 'Total final'),
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${widget.total.toStringAsFixed(0)} DA',
                style: TextStyle(
                  color: isDark ? const Color(0xFF81C784) : AppColors.success,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _totalRow(BuildContext context, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            color: scheme.onSurface,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Bottom Bar
  // ============================================================
  Widget _bottomBar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(
            color: scheme.outlineVariant.withValues(
              alpha: isDark ? 0.30 : 0.55,
            ),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.0 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: AppButton(
          label: AppStrings.t(
            'تأكيد الطلب (${widget.total.toStringAsFixed(0)} DA)',
            'Confirm order (${widget.total.toStringAsFixed(0)} DA)',
            'Confirmer la commande (${widget.total.toStringAsFixed(0)} DA)',
          ),
          icon: Icons.check_circle_rounded,
          color: AppColors.success,
          loading: _submitting,
          onPressed: _submit,
        ),
      ),
    );
  }

  // ============================================================
  // Success Dialog — مع order_code بألوان مضبوطة
  // ============================================================
  Widget _successDialog(int? orderId, String? orderCode) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final displayCode = orderCode?.isNotEmpty == true
        ? orderCode!
        : (orderId != null ? '#$orderId' : null);

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      backgroundColor: scheme.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.success.withValues(
                  alpha: isDark ? 0.20 : 0.12,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle_rounded,
                color: isDark ? const Color(0xFF81C784) : AppColors.success,
                size: 50,
              ),
            ),
            const SizedBox(height: 16),
            LText(
              AppStrings.t(
                '🎉 تم الطلب بنجاح',
                '🎉 Order placed successfully',
                '🎉 Commande effectuée avec succès',
              ),
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (displayCode != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: isDark ? 0.15 : 0.08),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: scheme.primary.withValues(
                      alpha: isDark ? 0.35 : 0.20,
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    LText(
                      AppStrings.t(
                        'رقم الطلب',
                        'Order reference',
                        'Référence de commande',
                      ),
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          displayCode,
                          style: TextStyle(
                            color: scheme.primary,
                            fontSize: 18,
                            letterSpacing: 1.4,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            LText(
              AppStrings.t(
                'سنتواصل معك قريباً لتفاصيل التوصيل',
                'We will contact you soon with delivery details',
                'Nous vous contacterons bientôt pour les détails de livraison',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: AppButton(
                label: AppStrings.t('حسناً', 'OK', 'OK'),
                color: AppColors.success,
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
