import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../services/admin_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/payment/qr_viewer_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class AdminPaymentsScreen extends StatefulWidget {
  const AdminPaymentsScreen({super.key});

  @override
  State<AdminPaymentsScreen> createState() => _AdminPaymentsScreenState();
}

class _AdminPaymentsScreenState extends State<AdminPaymentsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  static const List<Map<String, String>> _tabKeys = [
    {'key': 'all'},
    {'key': 'pending'},
    {'key': 'confirmed'},
    {'key': 'failed'},
    {'key': 'cancelled'},
  ];

  final Map<String, List<Map<String, dynamic>>> _items = {};
  final Map<String, bool> _loading = {};

  // ============================================================
  // Theme
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _surface => _cs.surface;
  Color get _surfaceAlt => _cs.surfaceContainerHighest;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);
  Color get _border => _cs.outlineVariant.withValues(alpha: .5);

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _tabKeys.length, vsync: this);
    _tabCtrl.addListener(_onTabChanged);
    _loadTab('all');
  }

  @override
  void dispose() {
    _tabCtrl.removeListener(_onTabChanged);
    _tabCtrl.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabCtrl.indexIsChanging) return;
    final key = _tabKeys[_tabCtrl.index]['key']!;
    if (!_items.containsKey(key)) _loadTab(key);
  }

  Future<void> _loadTab(String key) async {
    setState(() => _loading[key] = true);

    final status = key == 'all' ? null : key;
    final list = await AdminService.fetchPayments(status: status);

    if (!mounted) return;
    setState(() {
      _items[key] = list;
      _loading[key] = false;
    });
  }

  // ============================================================
  // Labels
  // ============================================================
  String _tabLabel(String key) {
    switch (key) {
      case 'all':
        return AppStrings.t('الكل', 'All', 'Tous');
      case 'pending':
        return AppStrings.t('معلقة', 'Pending', 'En attente');
      case 'confirmed':
        return AppStrings.t('مؤكدة', 'Confirmed', 'Confirmées');
      case 'failed':
        return AppStrings.t('فاشلة', 'Failed', 'Échouées');
      case 'cancelled':
        return AppStrings.t('ملغاة', 'Cancelled', 'Annulées');
      default:
        return key;
    }
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'pending':
        return AppStrings.t(
          'قيد المراجعة',
          'Under review',
          'En cours d\'examen',
        );
      case 'confirmed':
        return AppStrings.t('مؤكد', 'Confirmed', 'Confirmé');
      case 'failed':
        return AppStrings.t('فشل', 'Failed', 'Échec');
      case 'cancelled':
        return AppStrings.t('ملغى', 'Cancelled', 'Annulé');
      default:
        return s;
    }
  }

  String _purposeLabel(String s) {
    switch (s) {
      case 'store':
        return AppStrings.t('شراء من متجر', 'Store purchase', 'Achat boutique');
      case 'delivery':
        return AppStrings.t(
          'مقابل توصيل',
          'Delivery payment',
          'Paiement livraison',
        );
      case 'repair':
        return AppStrings.t(
          'مقابل إصلاح',
          'Repair payment',
          'Paiement réparation',
        );
      case 'flexy':
        return AppStrings.t('فليكسي', 'Flexy', 'Flexy');
      case 'installment':
        return AppStrings.t('تقسيط', 'Installment', 'Échelonné');
      case 'wallet':
        return AppStrings.t('إيداع رصيد', 'Wallet top-up', 'Rechargement');
      case 'other':
        return AppStrings.t('أخرى', 'Other', 'Autre');
      default:
        return s;
    }
  }

  String _methodLabel(String s) {
    switch (s) {
      case 'baridimob':
        return AppStrings.t('بريدي موب', 'BaridiMob', 'BaridiMob');
      case 'ccp':
        return 'CCP';
      case 'binance':
        return 'Binance';
      default:
        return s;
    }
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'pending':
        return _isDark ? const Color(0xFFFFB74D) : AppColors.pending;
      case 'confirmed':
        return _isDark ? const Color(0xFF81C784) : AppColors.success;
      case 'failed':
        return _isDark ? const Color(0xFFEF9A9A) : AppColors.error;
      case 'cancelled':
        return _textHint;
      default:
        return _textHint;
    }
  }

  IconData _statusIcon(String s) {
    switch (s) {
      case 'pending':
        return Icons.schedule_rounded;
      case 'confirmed':
        return Icons.check_circle_rounded;
      case 'failed':
        return Icons.cancel_rounded;
      case 'cancelled':
        return Icons.block_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  int _countOf(String status) {
    if (status == 'all') return _items['all']?.length ?? 0;
    return _items[status]?.length ?? 0;
  }

  // ============================================================
  // Status Picker
  // ============================================================
  void _openPicker(int orderId, String current, String tabKey) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _PaymentStatusPicker(
        orderId: orderId,
        currentStatus: current,
        onConfirm: (status, notes) async {
          Navigator.pop(context);
          final res = await AdminService.updatePaymentStatus(
            orderId: orderId,
            status: status,
            adminNotes: notes,
          );
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(res['message']?.toString() ?? ''),
              behavior: SnackBarBehavior.floating,
            ),
          );
          _items.clear();
          await _loadTab(tabKey);
        },
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(
            AppStrings.t(
              'طلبات الدفع',
              'Payment requests',
              'Demandes de paiement',
            ),
          ),
          backgroundColor: _surface,
          foregroundColor: _textPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: _textPrimary),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(49),
            child: Column(
              children: [
                Container(
                  height: 1,
                  color: _cs.outlineVariant.withValues(alpha: .4),
                ),
                Container(
                  color: _surface,
                  child: TabBar(
                    controller: _tabCtrl,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelColor: _cs.primary,
                    unselectedLabelColor: _textSecondary,
                    indicatorColor: _cs.primary,
                    indicatorWeight: 3,
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    tabs: _tabKeys.map((t) {
                      final key = t['key']!;
                      final count = _countOf(key);
                      return Tab(
                        height: 48,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(child: Text(_tabLabel(key), maxLines: 1, overflow: TextOverflow.ellipsis,)),
                            if (count > 0) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                constraints: const BoxConstraints(minWidth: 18),
                                decoration: BoxDecoration(
                                  color: _cs.primary.withValues(alpha: .15),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '$count',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: _cs.primary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            controller: _tabCtrl,
            children: _tabKeys.map((t) => _buildTab(t['key']!)).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildTab(String key) {
    final loading = _loading[key] ?? false;
    final items = _items[key] ?? [];

    if (loading && items.isEmpty) return const AppLoader();

    if (items.isEmpty) {
      return RefreshIndicator(
        color: _cs.primary,
        onRefresh: () => _loadTab(key),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 120),
            AppEmpty(
              message: AppStrings.t(
                'لا توجد طلبات في هذه الحالة',
                'No requests with this status',
                'Aucune demande dans ce statut',
              ),
              icon: Icons.payment_rounded,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: _cs.primary,
      onRefresh: () => _loadTab(key),
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: items.length,
        itemBuilder: (_, i) => _card(items[i], key),
      ),
    );
  }

  // ============================================================
  // Card
  // ============================================================
  Widget _card(Map<String, dynamic> p, String tabKey) {
    final id = p['id'] ?? 0;
    final status = p['status']?.toString() ?? 'pending';
    final amount = _toNum(p['total_price']);
    final createdAt = p['created_at']?.toString() ?? '';
    final userName = p['user_name']?.toString() ?? '—';
    final userAvatar = p['user_avatar']?.toString() ?? '';
    final userPhone = p['user_phone']?.toString() ?? '';
    final userVerified = p['user_verified'] == 1 || p['user_verified'] == true;

    final items = _parseItems(p['items']);
    final payload = items.isNotEmpty ? items.first : <String, dynamic>{};
    final purposeKey = payload['purpose']?.toString() ?? 'other';
    final methodKey = payload['payment_method']?.toString() ?? '';
    final accountHolder = payload['payment_account_holder']?.toString() ?? '';
    final accountNumber = payload['payment_account_number']?.toString() ?? '';
    final receiptUrl = payload['receipt_url']?.toString() ?? '';
    final receiptType = payload['receipt_type']?.toString() ?? 'image';
    final notes = payload['notes']?.toString() ?? '';
    final adminNotes = payload['admin_notes']?.toString() ?? '';

    final statusColor = _statusColor(status);
    final hasReceipt = receiptUrl.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: statusColor.withValues(alpha: .35),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── User header ───
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _cs.primary.withValues(alpha: .3),
                      width: 2,
                    ),
                    image: userAvatar.isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(userAvatar),
                            fit: BoxFit.cover,
                            onError: (_, __) {},
                          )
                        : null,
                  ),
                  child: userAvatar.isEmpty ? _avatarFallback(userName) : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: _textPrimary,
                              ),
                            ),
                          ),
                          if (userVerified) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.verified_rounded,
                              color: _isDark
                                  ? const Color(0xFF64B5F6)
                                  : AppColors.info,
                              size: 13,
                            ),
                          ],
                        ],
                      ),
                      if (userPhone.isNotEmpty)
                        SafeRow(
                          children: [
                            Icon(
                              Icons.phone_rounded,
                              size: 11,
                              color: _textHint,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              userPhone,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _textSecondary,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),
            Divider(height: 1, color: _border),
            const SizedBox(height: 10),

            // ─── Status + Purpose ───
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                _statusBadge(status),
                _purposeBadge(_purposeLabel(purposeKey)),
              ],
            ),

            const SizedBox(height: 10),

            // ─── Amount + Method ───
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: (_isDark ? const Color(0xFF81C784) : AppColors.success)
                    .withValues(alpha: .06),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: (_isDark ? const Color(0xFF81C784) : AppColors.success)
                      .withValues(alpha: .2),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color:
                          (_isDark
                                  ? const Color(0xFF81C784)
                                  : AppColors.success)
                              .withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.attach_money_rounded,
                      color: _isDark
                          ? const Color(0xFF81C784)
                          : AppColors.success,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${amount.toStringAsFixed(0)} DA',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: _textPrimary,
                          ),
                        ),
                        if (methodKey.isNotEmpty)
                          Text(
                            _methodLabel(methodKey),
                            style: TextStyle(
                              fontSize: 11,
                              color: _textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _cs.primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '#$id',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ─── Account info ───
            if (accountHolder.isNotEmpty || accountNumber.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.account_balance_rounded,
                    size: 12,
                    color: _textHint,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '$accountHolder — $accountNumber',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: _textSecondary),
                    ),
                  ),
                ],
              ),
            ],

            // ─── Notes ───
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _surfaceAlt,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.notes_rounded, size: 12, color: _textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        notes,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: _textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // ─── Admin notes ───
            if (adminNotes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (_isDark ? const Color(0xFF64B5F6) : AppColors.info)
                      .withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: (_isDark ? const Color(0xFF64B5F6) : AppColors.info)
                        .withValues(alpha: .2),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.admin_panel_settings_rounded,
                      size: 12,
                      color: _isDark ? const Color(0xFF64B5F6) : AppColors.info,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        AppStrings.t(
                          'ردك: $adminNotes',
                          'Your reply: $adminNotes',
                          'Votre réponse : $adminNotes',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: _isDark
                              ? const Color(0xFF64B5F6)
                              : AppColors.info,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // ─── Receipt ───
            if (hasReceipt) ...[
              const SizedBox(height: 10),
              _receiptStrip(receiptUrl: receiptUrl, receiptType: receiptType),
            ],

            const SizedBox(height: 10),

            // ─── Footer ───
            SafeRow(
              children: [
                Icon(Icons.access_time_rounded, size: 11, color: _textHint),
                const SizedBox(width: 3),
                Text(
                  _timeAgo(createdAt),
                  style: TextStyle(fontSize: 10, color: _textHint),
                ),
                const Spacer(),
                if (hasReceipt) ...[
                  _smallAction(
                    icon: Icons.attach_file_rounded,
                    label: AppStrings.t('الدليل', 'Proof', 'Preuve'),
                    color: _isDark ? const Color(0xFF64B5F6) : AppColors.info,
                    onTap: () => _openReceipt(
                      context,
                      receiptUrl: receiptUrl,
                      receiptType: receiptType,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                _smallAction(
                  icon: Icons.edit_note_rounded,
                  label: AppStrings.t('مراجعة', 'Review', 'Réviser'),
                  color: statusColor,
                  onTap: () =>
                      _openPicker(int.parse(id.toString()), status, tabKey),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Receipt Strip
  // ============================================================
  Widget _receiptStrip({
    required String receiptUrl,
    required String receiptType,
  }) {
    final isImage = receiptType == 'image';

    return Material(
      color: _surfaceAlt,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => _openReceipt(
          context,
          receiptUrl: receiptUrl,
          receiptType: receiptType,
        ),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: _border),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  width: 60,
                  height: 60,
                  child: isImage
                      ? CachedNetworkImage(
                          imageUrl: receiptUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: _surfaceAlt,
                            child: const Center(
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            color: _surfaceAlt,
                            child: Icon(
                              Icons.broken_image_rounded,
                              color: _textHint,
                              size: 20,
                            ),
                          ),
                        )
                      : Container(
                          color: _cs.error.withValues(alpha: 0.12),
                          child: Icon(
                            Icons.picture_as_pdf_rounded,
                            color: _cs.error,
                            size: 28,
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
                    SafeRow(
                      children: [
                        Icon(
                          Icons.attach_file_rounded,
                          size: 12,
                          color: _textPrimary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          AppStrings.t(
                            'دليل التحويل',
                            'Transfer proof',
                            'Justificatif',
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: _textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isImage
                          ? AppStrings.t(
                              'اضغط لعرض الصورة',
                              'Tap to view image',
                              'Appuyez pour voir',
                            )
                          : AppStrings.t(
                              'اضغط لفتح PDF',
                              'Tap to open PDF',
                              'Appuyez pour ouvrir',
                            ),
                      style: TextStyle(fontSize: 10.5, color: _textHint),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, size: 12, color: _textHint),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openReceipt(
    BuildContext context, {
    required String receiptUrl,
    required String receiptType,
  }) async {
    if (receiptType == 'pdf') {
      try {
        final uri = Uri.parse(receiptUrl);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      } catch (_) {}
      return;
    }

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QrViewerScreen(
          imageUrl: receiptUrl,
          title: AppStrings.t('دليل التحويل', 'Transfer proof', 'Justificatif'),
        ),
      ),
    );
  }

  // ============================================================
  // Badges
  // ============================================================
  Widget _statusBadge(String s) {
    final color = _statusColor(s);
    final label = _statusLabel(s);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_statusIcon(s), size: 11, color: color),
          const SizedBox(width: 4),
          Flexible(child: Text(
            label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          )),
        ],
      ),
    );
  }

  Widget _purposeBadge(String purposeLabel) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _cs.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        purposeLabel,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: _cs.primary,
        ),
      ),
    );
  }

  Widget _smallAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 4),
              Flexible(child: Text(
                label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avatarFallback(String name) {
    return Container(
      decoration: BoxDecoration(color: _cs.primary, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    );
  }

  // ============================================================
  // Helpers
  // ============================================================
  List<Map<String, dynamic>> _parseItems(dynamic raw) {
    if (raw == null) return [];
    try {
      if (raw is List) {
        return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  double _toNum(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? 0;
  }

  String _timeAgo(String? timestamp) {
    if (timestamp == null || timestamp.isEmpty) return '—';
    try {
      final dt = DateTime.parse(timestamp.replaceFirst(' ', 'T'));
      final diff = DateTime.now().difference(dt);
      if (diff.inSeconds < 60) {
        return AppStrings.t('الآن', 'Now', 'Maintenant');
      }
      if (diff.inMinutes < 60) {
        final m = diff.inMinutes;
        return AppStrings.t('منذ $m د', '$m min ago', 'il y a $m min');
      }
      if (diff.inHours < 24) {
        final h = diff.inHours;
        return AppStrings.t('منذ $h س', '${h}h ago', 'il y a ${h}h');
      }
      if (diff.inDays < 7) {
        final d = diff.inDays;
        return AppStrings.t('منذ $d يوم', '${d}d ago', 'il y a ${d}j');
      }
      if (diff.inDays < 30) {
        final w = (diff.inDays / 7).floor();
        return AppStrings.t('منذ $w أسبوع', '$w w ago', 'il y a $w sem');
      }
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return timestamp;
    }
  }
}

// ============================================================
// Payment Status Picker
// ============================================================
class _PaymentStatusPicker extends StatefulWidget {
  final int orderId;
  final String currentStatus;
  final void Function(String status, String? adminNotes) onConfirm;

  const _PaymentStatusPicker({
    required this.orderId,
    required this.currentStatus,
    required this.onConfirm,
  });

  @override
  State<_PaymentStatusPicker> createState() => _PaymentStatusPickerState();
}

class _PaymentStatusPickerState extends State<_PaymentStatusPicker> {
  String? _selected;
  final _notesCtrl = TextEditingController();

  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _surface => _cs.surface;
  Color get _surfaceAlt => _cs.surfaceContainerHighest;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);
  Color get _border => _cs.outlineVariant.withValues(alpha: .5);

  List<Map<String, dynamic>> get _options => [
    {
      'key': 'pending',
      'label': AppStrings.t('قيد المراجعة', 'Under review', 'En cours'),
      'icon': Icons.schedule_rounded,
      'color': _isDark ? const Color(0xFFFFB74D) : AppColors.warning,
      'disabled': true,
    },
    {
      'key': 'confirmed',
      'label': AppStrings.t(
        'مؤكد (تم الاستلام)',
        'Confirmed (received)',
        'Confirmé (reçu)',
      ),
      'icon': Icons.check_circle_rounded,
      'color': _isDark ? const Color(0xFF81C784) : AppColors.success,
    },
    {
      'key': 'failed',
      'label': AppStrings.t('فشل التحقق', 'Failed verification', 'Échec'),
      'icon': Icons.cancel_rounded,
      'color': _isDark ? const Color(0xFFEF9A9A) : AppColors.error,
      'requireNotes': true,
    },
    {
      'key': 'cancelled',
      'label': AppStrings.t('ملغى', 'Cancelled', 'Annulé'),
      'icon': Icons.block_rounded,
      'color': _isDark ? const Color(0xFFB0BEC5) : AppColors.textHint,
      'requireNotes': true,
    },
  ];

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  bool get _requiresNotes => _selected == 'failed' || _selected == 'cancelled';

  bool get _canConfirm {
    if (_selected == null) return false;
    if (_requiresNotes && _notesCtrl.text.trim().length < 3) {
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _cs.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _cs.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.rate_review_rounded,
                      color: _cs.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppStrings.t(
                            'مراجعة طلب الدفع',
                            'Review payment request',
                            'Examiner le paiement',
                          ),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: _textPrimary,
                          ),
                        ),
                        Text(
                          AppStrings.t(
                            'الطلب #${widget.orderId}',
                            'Request #${widget.orderId}',
                            'Demande #${widget.orderId}',
                          ),
                          style: TextStyle(fontSize: 12, color: _textHint),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              ..._options.map((opt) {
                final key = opt['key'] as String;
                final label = opt['label'] as String;
                final icon = opt['icon'] as IconData;
                final color = opt['color'] as Color;
                final isDisabled = opt['disabled'] == true;
                final selected = _selected == key;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Opacity(
                    opacity: isDisabled ? 0.4 : 1.0,
                    child: Material(
                      color: selected
                          ? color.withValues(alpha: 0.12)
                          : _surfaceAlt,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        onTap: isDisabled
                            ? null
                            : () => setState(() => _selected = key),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(
                              color: selected ? color : _border,
                              width: selected ? 1.8 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: selected ? color : Colors.transparent,
                                  border: Border.all(
                                    color: selected ? color : _textHint,
                                    width: 2,
                                  ),
                                ),
                                child: selected
                                    ? const Icon(
                                        Icons.check_rounded,
                                        color: Colors.white,
                                        size: 14,
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 10),
                              Icon(icon, size: 18, color: color),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: selected ? color : _textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),

              const SizedBox(height: 12),
              TextField(
                controller: _notesCtrl,
                onChanged: (_) => setState(() {}),
                maxLines: 3,
                maxLength: 300,
                textDirection: AppLocaleController.instance.direction,
                style: TextStyle(color: _textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  labelText: _requiresNotes
                      ? AppStrings.t(
                          'سبب القرار (مطلوب)',
                          'Reason (required)',
                          'Raison (requis)',
                        )
                      : AppStrings.t(
                          'ملاحظاتك (اختيارية)',
                          'Your notes (optional)',
                          'Vos notes (facultatif)',
                        ),
                  hintText: _requiresNotes
                      ? AppStrings.t(
                          'اشرح للمستخدم سبب الرفض...',
                          'Explain the reason...',
                          'Expliquez la raison...',
                        )
                      : AppStrings.t(
                          'أي ملاحظة تُرسل للمستخدم...',
                          'Any note sent to the user...',
                          'Toute note envoyée à l\'utilisateur...',
                        ),
                  filled: true,
                  fillColor: _surfaceAlt,
                  counterText: '',
                  labelStyle: TextStyle(color: _textSecondary, fontSize: 12.5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide(color: _border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide(color: _border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide(color: _cs.primary, width: 1.5),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        side: BorderSide(color: _border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      child: Text(
                        AppStrings.t('تراجع', 'Cancel', 'Annuler'),
                        style: TextStyle(
                          color: _textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _canConfirm
                          ? () => widget.onConfirm(
                              _selected!,
                              _notesCtrl.text.trim().isEmpty
                                  ? null
                                  : _notesCtrl.text.trim(),
                            )
                          : null,
                      icon: const Icon(Icons.check_circle_rounded, size: 18),
                      label: Text(
                        AppStrings.t(
                          'تأكيد القرار',
                          'Confirm decision',
                          'Confirmer la décision',
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _cs.primary,
                        foregroundColor: _cs.onPrimary,
                        disabledBackgroundColor: _border,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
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
  }
}
