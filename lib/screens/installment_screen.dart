// lib/screens/installment_screen.dart

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_locale.dart';
import '../core/app_strings.dart';
import '../core/localized_text.dart';
import '../core/recent_products_cache.dart';
import '../core/tracking_manager.dart';
import '../models/installment_model.dart';
import '../models/product_model.dart';
import '../services/installment_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../screens/orders_screen.dart';
import '../screens/store_hub_screen.dart';

/// ============================================================
/// InstallmentScreen — طلب التقسيط
/// ============================================================
///
/// ✅ v2.3 — حفظ المنتج في RecentProductsCache عند النجاح
///           + ترجمة كاملة + Dark Mode + تباعد موحّد
class InstallmentScreen extends StatefulWidget {
  final ProductModel? product;

  const InstallmentScreen({super.key, this.product});

  @override
  State<InstallmentScreen> createState() => _InstallmentScreenState();
}

class _InstallmentScreenState extends State<InstallmentScreen> {
  static const _violet = Color(0xFF6C3FF5);
  static const _violetDark = Color(0xFF4320B8);

  final _priceCtrl = TextEditingController();
  final _downCtrl = TextEditingController(text: '0');
  final _notesCtrl = TextEditingController();

  InstallmentPlan _plan = kInstallmentPlans.first;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    if (p != null) _priceCtrl.text = p.price.toStringAsFixed(0);
    _priceCtrl.addListener(_refresh);
    _downCtrl.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    _downCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _price => double.tryParse(_priceCtrl.text.trim()) ?? 0;
  double get _down => double.tryParse(_downCtrl.text.trim()) ?? 0;

  InstallmentData? get _data => _price > 0
      ? InstallmentData.compute(
          productPrice: _price,
          plan: _plan,
          downPayment: _down,
        )
      : null;

  bool get _canSubmit {
    final result = InstallmentService.validate(
      productPrice: _price,
      plan: _plan,
      downPayment: _down,
    );
    return result['valid'] == true;
  }

  // ============================================================
  // Choose Product
  // ============================================================
  Future<void> _chooseProduct() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StoreHubScreen()),
    );
  }

  // ============================================================
  // Submit
  // ============================================================
  Future<void> _submit() async {
    if (_submitting) return;

    if (widget.product == null) {
      await _chooseProduct();
      return;
    }

    final check = InstallmentService.validate(
      productPrice: _price,
      plan: _plan,
      downPayment: _down,
    );
    if (check['valid'] != true) {
      _snack(check['message'] ?? AppStrings.checkData, error: true);
      return;
    }

    if (!await _confirm()) return;

    setState(() => _submitting = true);

    TrackingManager.trackClick(
      'installment_submit',
      '${_plan.months} months',
      'InstallmentScreen',
    );

    final res = await InstallmentService.createInstallmentOrder(
      title:
          widget.product?.name ??
          AppStrings.t(
            'طلب تقسيط',
            'Installment request',
            'Demande de paiement échelonné',
          ),
      productPrice: _price,
      plan: _plan,
      downPayment: _down,
      notes: _notesCtrl.text.trim(),
      productId: widget.product?.id,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (res['success'] == true) {
      // ✅ v2.3 — حفظ المنتج في Cache محلياً
      final p = widget.product;
      if (p != null) {
        try {
          await RecentProductsCache.save(
            id: p.id,
            name: p.name,
            price: p.price,
            imageUrl: p.imageUrl,
          );
        } catch (_) {}
      }

      await _success(res);
      if (mounted) Navigator.pop(context, true);
    } else {
      _snack(res['message'] ?? AppStrings.sendFailed, error: true);
    }
  }

  // ============================================================
  // Confirm
  // ============================================================
  Future<bool> _confirm() async {
    final d = _data!;
    final scheme = Theme.of(context).colorScheme;

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xxl),
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 18),
              LText(
                AppStrings.t(
                  'مراجعة طلب التقسيط',
                  'Review installment request',
                  'Vérifier la demande de paiement échelonné',
                ),
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 18),
              _confirmRow(
                AppStrings.t('السعر', 'Price', 'Prix'),
                '${_money(d.productPrice)} DA',
              ),
              _confirmRow(
                AppStrings.t(
                  'الدفعة الأولى',
                  'Down payment',
                  'Premier versement',
                ),
                '${_money(d.downPayment)} DA',
              ),
              _confirmRow(
                AppStrings.t(
                  'الخطة المطلوبة',
                  'Requested plan',
                  'Plan demandé',
                ),
                AppStrings.auto(d.plan.labelAr),
              ),
              _confirmRow(
                AppStrings.t(
                  'القسط التقديري',
                  'Estimated installment',
                  'Mensualité estimée',
                ),
                '${_money(d.monthlyPayment)} DA / ${AppStrings.t("شهر", "month", "mois")}',
                strong: true,
              ),
              Divider(
                color: scheme.outlineVariant.withValues(alpha: .30),
                height: 26,
              ),
              LText(
                AppStrings.t(
                  'الحسابات تقديرية، والشروط النهائية يحددها شريك التقسيط بعد دراسة الطلب.',
                  'Calculations are estimates; final terms are determined by the installment partner after reviewing the request.',
                  'Les calculs sont estimatifs ; les conditions finales sont déterminées par le partenaire après examen de la demande.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 11,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: LText(AppStrings.t('تعديل', 'Edit', 'Modifier')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context, true),
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: LText(
                        AppStrings.t('إرسال الطلب', 'Send request', 'Envoyer'),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _violet,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return result == true;
  }

  Widget _confirmRow(String label, String value, {bool strong = false}) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.start,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: strong ? _violet : scheme.onSurface,
                fontSize: strong ? 17 : 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Success Dialog
  // ============================================================
  Future<void> _success(Map<String, dynamic> res) async {
    final data = res['data'] as Map?;
    final orderCode =
        res['order_reference']?.toString() ?? res['order_code']?.toString();
    final scheme = Theme.of(context).colorScheme;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                color: _violet.withValues(alpha: .15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Color(0xFFB99BFF),
                size: 48,
              ),
            ),
            const SizedBox(height: 16),
            LText(
              AppStrings.t(
                'تم إرسال طلبك بنجاح',
                'Your request was submitted successfully',
                'Votre demande a été envoyée avec succès',
              ),
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            if (orderCode != null && orderCode.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _violet.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: _violet.withValues(alpha: .25)),
                ),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    orderCode,
                    style: const TextStyle(
                      color: _violet,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            LText(
              data == null
                  ? AppStrings.t(
                      'سيقوم الشريك بمراجعة طلبك والتواصل معك.',
                      'The partner will review your request and contact you.',
                      'Le partenaire examinera votre demande et vous contactera.',
                    )
                  : '${AppStrings.auto(data['plan']?.toString() ?? '')} • ${_money(data['monthly'])} DA / ${AppStrings.t("شهر", "month", "mois")}',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.45),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.check_circle_rounded, size: 18),
                label: LText(AppStrings.t('حسناً', 'OK', 'OK')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _violet,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const OrdersScreen()),
                );
              },
              child: LText(
                AppStrings.t(
                  'عرض طلباتي',
                  'View my orders',
                  'Voir mes commandes',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Money Format
  // ============================================================
  String _money(dynamic value) {
    final n = value is num
        ? value.round()
        : (double.tryParse('$value') ?? 0).round();
    final raw = n.toString();
    final b = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) b.write(',');
      b.write(raw[i]);
    }
    return b.toString();
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.auto(message)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? AppColors.error : _violet,
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final data = _data;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final pageBg = scheme.surface;
    final cardBg = isDark
        ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
        : scheme.surfaceContainerHighest.withValues(alpha: 0.45);
    final primaryText = scheme.onSurface;
    final mutedText = scheme.onSurfaceVariant;

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: pageBg,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: pageBg,
          foregroundColor: primaryText,
          centerTitle: true,
          iconTheme: IconThemeData(color: primaryText),
          title: LText(
            AppStrings.t('التقسيط', 'Installments', 'Paiement échelonné'),
            style: TextStyle(color: primaryText, fontWeight: FontWeight.w900),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
            children: [
              _hero(context, isDark),
              const SizedBox(height: 14),
              _featureStrip(context, isDark),
              const SizedBox(height: 24),
              _heading(
                context,
                AppStrings.t(
                  'كيف يعمل؟',
                  'How does it work?',
                  'Comment ça marche ?',
                ),
              ),
              const SizedBox(height: 12),
              _steps(context, isDark),
              const SizedBox(height: 22),
              _heading(
                context,
                AppStrings.t(
                  'جهّز طلبك',
                  'Prepare your request',
                  'Préparez votre demande',
                ),
              ),
              const SizedBox(height: 12),
              _fieldCard(
                context,
                icon: Icons.payments_rounded,
                title: AppStrings.t(
                  'سعر المنتج',
                  'Product price',
                  'Prix du produit',
                ),
                child: TextField(
                  controller: _priceCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(7),
                  ],
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    color: primaryText,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                  decoration: InputDecoration(
                    hintText: AppStrings.t(
                      'مثال: 50,000',
                      'Example: 50,000',
                      'Exemple : 50 000',
                    ),
                    hintStyle: TextStyle(color: mutedText),
                    border: InputBorder.none,
                    suffixText: 'DA',
                    suffixStyle: const TextStyle(
                      color: Color(0xFFB99BFF),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _fieldCard(
                context,
                icon: Icons.account_balance_wallet_rounded,
                title: AppStrings.t(
                  'الدفعة الأولى',
                  'Down payment',
                  'Premier versement',
                ),
                child: TextField(
                  controller: _downCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(7),
                  ],
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    color: primaryText,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                  decoration: InputDecoration(
                    hintText: '0',
                    hintStyle: TextStyle(color: mutedText),
                    border: InputBorder.none,
                    suffixText: 'DA',
                    suffixStyle: const TextStyle(
                      color: Color(0xFFB99BFF),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppStrings.t(
                  'اختر المدة المطلوبة',
                  'Choose the desired duration',
                  'Choisissez la durée souhaitée',
                ),
                style: TextStyle(
                  color: primaryText,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              ...kInstallmentPlans.map((p) => _planCard(context, p, isDark)),
              const SizedBox(height: 8),
              _fieldCard(
                context,
                icon: Icons.chat_bubble_outline_rounded,
                title: AppStrings.t(
                  'ملاحظتك للشريك (اختياري)',
                  'Note to the partner (optional)',
                  'Note au partenaire (facultatif)',
                ),
                child: TextField(
                  controller: _notesCtrl,
                  maxLines: 3,
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    color: primaryText,
                    fontSize: 13,
                    height: 1.45,
                  ),
                  decoration: InputDecoration(
                    hintText: AppStrings.t(
                      'مثلاً: أريد معرفة الوثائق المطلوبة أو موعد التواصل...',
                      'For example: I would like to know the required documents or when you will be contacted...',
                      'Exemple : je souhaite connaître les documents requis ou la date de contact...',
                    ),
                    hintStyle: TextStyle(color: mutedText),
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (data != null && data.isValid) _summary(context, data, isDark),
              const SizedBox(height: 12),
              _notice(context, isDark),
              const SizedBox(height: 14),
              SizedBox(
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(
                    _submitting
                        ? AppStrings.t(
                            'جارٍ إرسال الطلب...',
                            'Sending request...',
                            'Envoi de la demande...',
                          )
                        : AppStrings.t(
                            widget.product == null
                                ? 'اختيار منتج للتقسيط'
                                : 'إرسال طلب التقسيط',
                            widget.product == null
                                ? 'Choose a product to finance'
                                : 'Submit installment request',
                            widget.product == null
                                ? 'Choisir un produit à financer'
                                : 'Envoyer la demande de paiement échelonné',
                          ),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _violet,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: scheme.surfaceContainerHighest,
                    disabledForegroundColor: scheme.onSurfaceVariant,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Hero
  // ============================================================
  Widget _hero(BuildContext context, bool isDark) {
    final p = widget.product;
    final scheme = Theme.of(context).colorScheme;

    final heroTitle = isDark ? Colors.white : const Color(0xFF17203A);
    final heroBody = isDark ? scheme.onSurfaceVariant : const Color(0xFF33394C);

    return Container(
      height: 210,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: isDark
              ? const [Color(0xFF241B4D), Color(0xFF171A2D)]
              : const [Color(0xFFEDE9FF), Color(0xFFD9D0FF)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xxl),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            bottom: -35,
            child: Container(
              width: 190,
              height: 130,
              decoration: BoxDecoration(
                color: _violet.withValues(alpha: .18),
                borderRadius: BorderRadius.circular(90),
              ),
            ),
          ),
          if (p?.primaryImage.isNotEmpty == true)
            PositionedDirectional(
              start: -4,
              bottom: 0,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: CachedNetworkImage(
                  imageUrl: p!.primaryImage,
                  width: 165,
                  height: 145,
                  fit: BoxFit.contain,
                  errorWidget: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            )
          else
            const PositionedDirectional(
              start: 18,
              bottom: 24,
              child: Icon(
                Icons.devices_other_rounded,
                color: Color(0xFF5A46B9),
                size: 92,
              ),
            ),
          PositionedDirectional(
            start: 150,
            end: 12,
            top: 8,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LText(
                  AppStrings.t(
                    'كل ما تحتاجه',
                    'Everything you need',
                    'Tout ce dont vous avez besoin',
                  ),
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    color: heroTitle,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                LText(
                  AppStrings.t(
                    'بالتقسيط',
                    'In installments',
                    'En plusieurs fois',
                  ),
                  textAlign: TextAlign.start,
                  style: const TextStyle(
                    color: _violetDark,
                    fontSize: 27,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  p?.name.isNotEmpty == true
                      ? p!.name
                      : AppStrings.t(
                          'هواتف، إكسسوارات، أدوات منزلية وأكثر...',
                          'Phones, accessories, home appliances and more...',
                          'Téléphones, accessoires, appareils ménagers et plus...',
                        ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.start,
                  style: TextStyle(color: heroBody, fontSize: 12, height: 1.35),
                ),
                const SizedBox(height: 13),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: _violet,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.handshake_rounded,
                          color: Colors.white,
                          size: 19,
                        ),
                        const SizedBox(width: 7),
                        LText(
                          AppStrings.t(
                            'التقسيط عبر شريكنا',
                            'Installments through our partner',
                            'Paiement échelonné via notre partenaire',
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Feature Strip
  // ============================================================
  Widget _featureStrip(BuildContext context, bool isDark) {
    final items = [
      (
        Icons.handshake_rounded,
        AppStrings.t('تعامل مباشر', 'Direct contact', 'Contact direct'),
      ),
      (
        Icons.description_rounded,
        AppStrings.t('شروط واضحة', 'Clear terms', 'Conditions claires'),
      ),
      (
        Icons.bolt_rounded,
        AppStrings.t('إجراءات سريعة', 'Fast process', 'Procédure rapide'),
      ),
      (
        Icons.verified_user_rounded,
        AppStrings.t('عملية آمنة', 'Secure process', 'Processus sécurisé'),
      ),
    ];
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 3),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
            : scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .15)),
      ),
      child: Row(
        children: items
            .map(
              (e) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: Column(
                    children: [
                      Icon(e.$1, color: const Color(0xFFA98CFF), size: 24),
                      const SizedBox(height: 7),
                      SizedBox(
                        height: 28,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            e.$2,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: TextStyle(
                              color: isDark
                                  ? scheme.onSurfaceVariant
                                  : scheme.onSurfaceVariant,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  // ============================================================
  // Heading
  // ============================================================
  Widget _heading(BuildContext context, String title) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.start,
            style: TextStyle(
              color: scheme.onSurface,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Container(
          width: 58,
          height: 4,
          decoration: BoxDecoration(
            color: _violet,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Steps
  // ============================================================
  Widget _steps(BuildContext context, bool isDark) {
    final scheme = Theme.of(context).colorScheme;
    final steps = [
      (
        Icons.shopping_cart_rounded,
        AppStrings.t(
          'اختر المنتج',
          'Choose the product',
          'Choisissez le produit',
        ),
      ),
      (
        Icons.receipt_long_rounded,
        AppStrings.t(
          'اضغط على طلب التقسيط',
          'Tap installment request',
          'Appuyez sur la demande',
        ),
      ),
      (
        Icons.send_rounded,
        AppStrings.t(
          'نرسل طلبك لشريك التقسيط',
          'We send your request to the partner',
          'Nous envoyons votre demande au partenaire',
        ),
      ),
      (
        Icons.phone_in_talk_rounded,
        AppStrings.t(
          'يتواصل معك الشريك',
          'The partner contacts you',
          'Le partenaire vous contacte',
        ),
      ),
      (
        Icons.check_circle_rounded,
        AppStrings.t(
          'يتم اعتماد الطلب',
          'The request is approved',
          'La demande est approuvée',
        ),
      ),
    ];

    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: steps.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final e = steps[i];
          return Container(
            width: 142,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark
                  ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
                  : scheme.surfaceContainerHighest.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: .15),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: _violet,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Icon(e.$1, color: const Color(0xFFA98CFF), size: 23),
                  ],
                ),
                const Spacer(),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    e.$2,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.start,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 11,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // Field Card
  // ============================================================
  Widget _fieldCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 8),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
            : scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFFA98CFF), size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.start,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          child,
        ],
      ),
    );
  }

  // ============================================================
  // Plan Card
  // ============================================================
  Widget _planCard(BuildContext context, InstallmentPlan plan, bool isDark) {
    final scheme = Theme.of(context).colorScheme;
    final selected = _plan.months == plan.months;

    return GestureDetector(
      onTap: () => setState(() => _plan = plan),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: selected
              ? _violet.withValues(alpha: .13)
              : (isDark
                    ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
                    : scheme.surfaceContainerHighest.withValues(alpha: 0.55)),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: selected
                ? _violet
                : scheme.outlineVariant.withValues(alpha: .20),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? _violet : _violet.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Text(
                '${plan.months}',
                style: TextStyle(
                  color: selected ? Colors.white : const Color(0xFFB99BFF),
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.auto(plan.labelAr),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    plan.interestRate == 0
                        ? AppStrings.t(
                            'بدون فوائد حسب الخطة التقديرية',
                            'No interest under the estimated plan',
                            'Sans intérêts selon le plan estimé',
                          )
                        : '${AppStrings.t("نسبة تقديرية", "Estimated rate", "Taux estimé")} ${(plan.interestRate * 100).round()}%',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            if (plan.badge.isNotEmpty) ...[
              const SizedBox(width: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 72),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _violet.withValues(alpha: .13),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      AppStrings.auto(plan.badge),
                      style: const TextStyle(
                        color: Color(0xFFB99BFF),
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (selected)
              const Padding(
                padding: EdgeInsets.only(left: 6),
                child: Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFFB99BFF),
                  size: 21,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Summary
  // ============================================================
  Widget _summary(BuildContext context, InstallmentData d, bool isDark) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF211A45), Color(0xFF17152B)]
              : [
                  scheme.primaryContainer.withValues(alpha: .75),
                  scheme.surfaceContainerHighest,
                ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _violet.withValues(alpha: .25)),
      ),
      child: Column(
        children: [
          _summaryRow(
            context,
            AppStrings.t('السعر الأصلي', 'Original price', 'Prix initial'),
            '${_money(d.productPrice)} DA',
          ),
          _summaryRow(
            context,
            AppStrings.t('الدفعة الأولى', 'Down payment', 'Premier versement'),
            '${_money(d.downPayment)} DA',
          ),
          if (d.interestAmount > 0)
            _summaryRow(
              context,
              AppStrings.t(
                'الزيادة التقديرية',
                'Estimated increase',
                'Augmentation estimée',
              ),
              '+${_money(d.interestAmount)} DA',
              color: const Color(0xFFFFC857),
            ),
          const Divider(height: 22),
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.t(
                    'القسط التقديري',
                    'Estimated installment',
                    'Mensualité estimée',
                  ),
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${_money(d.monthlyPayment)} DA',
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    color: Color(0xFF8D68FF),
                    fontWeight: FontWeight.w900,
                    fontSize: 21,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '× ${d.plan.months} ${AppStrings.t("أشهر", "months", "mois")} = ${_money(d.totalWithInterest)} DA ${AppStrings.t("إجمالي تقديري", "estimated total", "total estimé")}',
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(BuildContext context, String a, String b, {Color? color}) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              a,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              b,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color ?? scheme.onSurface,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Notice
  // ============================================================
  Widget _notice(BuildContext context, bool isDark) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF18213A)
            : scheme.primaryContainer.withValues(alpha: .55),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .20)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF2C3552)
                  : scheme.surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lightbulb_rounded,
              color: Color(0xFFFFD54F),
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: LText(
              AppStrings.t(
                'ملاحظة: إرسال الطلب لا يعني الموافقة النهائية. شروط ومدة التقسيط يحددها شريك التقسيط بعد مراجعة طلبك، وسيصلك الرد كإشعار داخل التطبيق.',
                'Note: submitting the request does not mean final approval. The installment partner determines the terms and duration after reviewing your request, and you will receive the response as an in-app notification.',
                'Remarque : l’envoi de la demande ne signifie pas une approbation finale. Le partenaire détermine les conditions et la durée après examen, et vous recevrez la réponse sous forme de notification.',
              ),
              textAlign: TextAlign.start,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 11,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
