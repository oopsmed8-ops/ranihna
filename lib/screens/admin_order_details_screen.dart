import 'dart:convert';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/admin_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../models/product_model.dart';
import '../core/app_strings.dart';
import '../core/app_locale.dart';
import 'user_profile_view_screen.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
class AdminOrderDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> order;
  const AdminOrderDetailsScreen({super.key, required this.order});

  @override
  State<AdminOrderDetailsScreen> createState() =>
      _AdminOrderDetailsScreenState();
}

class _AdminOrderDetailsScreenState extends State<AdminOrderDetailsScreen> {
  // ═══════════════════════════════════════════════════════════════
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _archiving = false;
  bool _restoring = false;
  bool _deleting = false;
  bool _loadingProducts = false;

  final _downloading = <String>{};
  final _replyCtrl = TextEditingController();
  bool _replying = false;

  final Map<int, ProductModel> _productsMap = {};

  static const double _gap = 12;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  // Theme Helpers
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _surface => _cs.surface;
  Color get _surfaceAlt => _cs.surfaceContainerHighest;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);
  Color get _border => _cs.outlineVariant.withValues(alpha: .5);

  // ============================================================
  // Load
  // ============================================================
  Future<void> _load() async {
    final id = widget.order['id'];
    if (id is! int) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    final full = _kind == 'repair'
        ? await AdminService.fetchRepairDetails(id)
        : await AdminService.fetchOrderDetails(id);

    if (!mounted) return;

    final resolved = full ?? widget.order;
    final existingReply = (resolved['admin_reply'] ?? '').toString();
    _replyCtrl.text = existingReply;

    setState(() {
      _data = resolved;
      _loading = false;
    });

    await _loadProducts();
  }

  Future<void> _loadProducts() async {
    final ids = _extractProductIds();
    if (ids.isEmpty) return;

    if (mounted) setState(() => _loadingProducts = true);

    try {
      final map = await AdminService.fetchProductsByIds(ids);
      if (!mounted) return;
      setState(() {
        _productsMap.addAll(map);
        _loadingProducts = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingProducts = false);
    }
  }

  List<int> _extractProductIds() {
    final ids = <int>{};
    for (final item in _items()) {
      final id = item['id'] ?? item['product_id'];
      final parsed = _parseId(id);
      if (parsed != null && parsed > 0) ids.add(parsed);
    }
    final detId = _parseId(_details()['product_id']);
    if (detId != null && detId > 0) ids.add(detId);
    return ids.toList();
  }

  // ============================================================
  // Helpers
  // ============================================================
  String get _kind =>
      _data?['_kind']?.toString() ??
      widget.order['_kind']?.toString() ??
      'order';

  String get _type => _kind == 'repair'
      ? 'repair'
      : (_data?['order_type']?.toString() ?? 'product');

  String get _status => _data?['status']?.toString() ?? 'pending';

  bool get _isArchived {
    final v = _data?['is_archived'] ?? widget.order['is_archived'];
    return v == true || v == 1;
  }

  bool get _isUserDeleted {
    final v = _data?['deleted_by_user'] ?? widget.order['deleted_by_user'];
    return v == true || v == 1;
  }

  bool get _isCancelled => _status == 'cancelled';

  bool get _busy => _archiving || _restoring || _deleting;

  bool get _isInstallment => _type == 'installment';

  Color get _typeColor {
    switch (_type) {
      case 'product':
        return _isDark ? const Color(0xFFFF8A8A) : AppColors.store;
      case 'flexy':
        return _isDark ? const Color(0xFF6CD3EC) : AppColors.flexy;
      case 'delivery':
        return _isDark ? const Color(0xFF4DD0C1) : const Color(0xFF26A69A);
      case 'installment':
        return _isDark ? const Color(0xFFC58AE0) : const Color(0xFF9C5AC5);
      case 'repair':
        return _isDark ? const Color(0xFF72DED4) : AppColors.repair;
      case 'payment':
        return _isDark ? const Color(0xFFB39DDB) : const Color(0xFF7E57C2);
      default:
        return _cs.primary;
    }
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'pending':
        return AppStrings.t('قيد الانتظار', 'Pending', 'En attente');
      case 'confirmed':
        return AppStrings.t('مؤكد', 'Confirmed', 'Confirmée');
      case 'processing':
        return AppStrings.t('قيد المعالجة', 'Processing', 'En traitement');
      case 'delivered':
        return AppStrings.t('تم التسليم', 'Delivered', 'Livrée');
      case 'cancelled':
        return AppStrings.t('ملغي', 'Cancelled', 'Annulée');
      case 'in_progress':
        return AppStrings.t('قيد التنفيذ', 'In progress', 'En cours');
      case 'completed':
        return AppStrings.t('مكتمل', 'Completed', 'Terminée');
      case 'rejected':
        return AppStrings.t('مرفوض', 'Rejected', 'Rejetée');
      default:
        return s;
    }
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'pending':
        return _isDark ? const Color(0xFFFFB74D) : AppColors.pending;
      case 'confirmed':
        return _isDark ? const Color(0xFF64B5F6) : AppColors.confirmed;
      case 'processing':
      case 'in_progress':
        return _isDark ? const Color(0xFFBA68C8) : AppColors.processing;
      case 'delivered':
      case 'completed':
        return _isDark ? const Color(0xFF81C784) : AppColors.delivered;
      case 'cancelled':
        return _isDark ? const Color(0xFFEF9A9A) : AppColors.cancelled;
      case 'rejected':
        return _isDark ? const Color(0xFFEF9A9A) : AppColors.error;
      default:
        return _textSecondary;
    }
  }

  String _typeLabel(String type) {
    switch (type) {
      case 'product':
        return AppStrings.t('طلب متجر', 'Store order', 'Commande boutique');
      case 'flexy':
        return AppStrings.t('طلب فليكسي', 'Flexy order', 'Commande Flexy');
      case 'delivery':
        return AppStrings.t(
          'طلب توصيل',
          'Delivery order',
          'Commande livraison',
        );
      case 'installment':
        return AppStrings.t('طلب تقسيط', 'Installment', 'Commande échelonnée');
      case 'repair':
        return AppStrings.t(
          'طلب صيانة',
          'Repair request',
          'Demande de réparation',
        );
      case 'payment':
        return AppStrings.t(
          'طلب دفع',
          'Payment request',
          'Demande de paiement',
        );
      default:
        return AppStrings.t('طلب', 'Order', 'Commande');
    }
  }

  IconData get _typeIcon {
    switch (_type) {
      case 'product':
        return Icons.shopping_bag_rounded;
      case 'flexy':
        return Icons.phone_android_rounded;
      case 'delivery':
        return Icons.local_shipping_rounded;
      case 'installment':
        return Icons.account_balance_wallet_rounded;
      case 'repair':
        return Icons.build_circle_rounded;
      case 'payment':
        return Icons.payments_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }

  int? _parseId(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  double _num(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

  List<Map<String, dynamic>> _items() {
    final raw = _data?['items'];
    if (raw is List) {
      return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    try {
      final x = jsonDecode(raw?.toString() ?? '');
      if (x is List) {
        return x.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (_) {}
    return [];
  }

  Map<String, dynamic> _details() {
    final d = _data?['details'];
    if (d is Map) return Map<String, dynamic>.from(d);
    try {
      final x = jsonDecode(_data?['details_json']?.toString() ?? '');
      if (x is Map) return Map<String, dynamic>.from(x);
    } catch (_) {}
    return {};
  }

  List<dynamic> _attachmentItems() {
    final a = _data?['attachments'];
    if (a is List) return a;
    try {
      final x = jsonDecode(_data?['attachments_json']?.toString() ?? '');
      if (x is List) return x;
    } catch (_) {}
    final m = _data?['media'];
    return m is List ? m : const [];
  }

  ProductModel? _findProduct(Map<String, dynamic> item) {
    final id = _parseId(item['id'] ?? item['product_id']);
    if (id != null && id > 0 && _productsMap.containsKey(id)) {
      return _productsMap[id];
    }
    final name = item['name']?.toString() ?? '';
    if (name.isNotEmpty) {
      for (final p in _productsMap.values) {
        if (p.name == name) return p;
      }
    }
    return null;
  }

  // ============================================================
  // Open Customer Profile
  // ============================================================
  void _openCustomerProfile() {
    final d = _data ?? widget.order;
    final uid = d['user_id'];
    if (uid is! int || uid <= 0) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => UserProfileViewScreen(userId: uid)),
    );
  }

  // ============================================================
  // Status Picker (حضاري + بدون إيموجي)
  // ============================================================
  void _showStatusPicker() {
    final isRepair = _kind == 'repair';
    final statuses = isRepair
        ? [
            {
              'key': 'pending',
              'label': AppStrings.t('قيد الانتظار', 'Pending', 'En attente'),
              'icon': Icons.schedule_rounded,
              'color': _isDark ? const Color(0xFFFFB74D) : AppColors.pending,
            },
            {
              'key': 'in_progress',
              'label': AppStrings.t('قيد التنفيذ', 'In progress', 'En cours'),
              'icon': Icons.build_rounded,
              'color': _isDark ? const Color(0xFFBA68C8) : AppColors.processing,
            },
            {
              'key': 'completed',
              'label': AppStrings.t('مكتمل', 'Completed', 'Terminée'),
              'icon': Icons.check_circle_rounded,
              'color': _isDark ? const Color(0xFF81C784) : AppColors.delivered,
            },
            {
              'key': 'cancelled',
              'label': AppStrings.t('ملغي', 'Cancelled', 'Annulée'),
              'icon': Icons.cancel_rounded,
              'color': _isDark ? const Color(0xFFEF9A9A) : AppColors.cancelled,
            },
          ]
        : [
            {
              'key': 'pending',
              'label': AppStrings.t('قيد الانتظار', 'Pending', 'En attente'),
              'icon': Icons.schedule_rounded,
              'color': _isDark ? const Color(0xFFFFB74D) : AppColors.pending,
            },
            {
              'key': 'confirmed',
              'label': AppStrings.t('مؤكد', 'Confirmed', 'Confirmée'),
              'icon': Icons.check_circle_outline_rounded,
              'color': _isDark ? const Color(0xFF64B5F6) : AppColors.confirmed,
            },
            {
              'key': 'processing',
              'label': AppStrings.t(
                'قيد المعالجة',
                'Processing',
                'En traitement',
              ),
              'icon': Icons.settings_rounded,
              'color': _isDark ? const Color(0xFFBA68C8) : AppColors.processing,
            },
            {
              'key': 'delivered',
              'label': AppStrings.t('تم التسليم', 'Delivered', 'Livrée'),
              'icon': Icons.done_all_rounded,
              'color': _isDark ? const Color(0xFF81C784) : AppColors.delivered,
            },
            {
              'key': 'cancelled',
              'label': AppStrings.t('ملغي', 'Cancelled', 'Annulée'),
              'icon': Icons.cancel_rounded,
              'color': _isDark ? const Color(0xFFEF9A9A) : AppColors.cancelled,
            },
          ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _typeColor.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.timeline_rounded,
                        color: _typeColor,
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
                              'تحديث الحالة',
                              'Update status',
                              'Mettre à jour',
                            ),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: _textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppStrings.t(
                              'اختر الحالة الجديدة',
                              'Choose the new status',
                              'Choisissez le nouveau statut',
                            ),
                            style: TextStyle(color: _textHint, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ...statuses.map((s) {
                  final key = s['key'] as String;
                  final label = s['label'] as String;
                  final icon = s['icon'] as IconData;
                  final color = s['color'] as Color;
                  final isCurrent = key == _status;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: isCurrent
                          ? color.withValues(alpha: .12)
                          : _surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: isCurrent
                            ? null
                            : () {
                                Navigator.pop(context);
                                _updateStatus(key);
                              },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isCurrent ? color : _border,
                              width: isCurrent ? 1.8 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: .15),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(icon, color: color, size: 18),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: isCurrent
                                        ? FontWeight.w900
                                        : FontWeight.w600,
                                    color: isCurrent ? color : _textPrimary,
                                  ),
                                ),
                              ),
                              if (isCurrent)
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: color,
                                  size: 22,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Actions
  // ============================================================
  Future<void> _updateStatus(String status) async {
    final id = _data?['id'];
    if (id is! int) return;
    final res = _kind == 'repair'
        ? await AdminService.updateRepairStatus(id, status)
        : await AdminService.updateOrderStatus(id, status);
    if (!mounted) return;
    _snack(
      res['message'] ?? AppStrings.t('تم', 'Done', 'Terminé'),
      isError: res['success'] != true,
    );
    if (res['success'] == true) {
      setState(() => _data = {...?_data, 'status': status});
    }
  }

  Future<void> _sendInstallmentReply() async {
    final id = _data?['id'];
    final reply = _replyCtrl.text.trim();
    if (id is! int || reply.isEmpty || _replying) return;
    setState(() => _replying = true);
    final res = await AdminService.replyToInstallmentOrder(
      orderId: id,
      reply: reply,
    );
    if (!mounted) return;
    setState(() => _replying = false);
    _snack(
      res['message'] ?? AppStrings.t('تم', 'Done', 'Terminé'),
      isError: res['success'] != true,
    );
    if (res['success'] == true) {
      setState(
        () => _data = {
          ...?_data,
          'admin_reply': reply,
          'updated_at': DateTime.now().toIso8601String(),
        },
      );
    }
  }

  Future<void> _toggleArchive() async {
    if (_busy) return;
    final id = _data?['id'];
    if (id is! int) return;

    final isCurrentlyArchived = _isArchived;

    final confirmed = await _confirm(
      isCurrentlyArchived
          ? AppStrings.t('إلغاء الأرشفة', 'Unarchive', 'Désarchiver')
          : AppStrings.t('أرشفة الطلب', 'Archive order', 'Archiver'),
      isCurrentlyArchived
          ? AppStrings.t(
              'سيعود الطلب إلى القائمة الحالية.',
              'The order will return to current list.',
              'La commande reviendra à la liste actuelle.',
            )
          : AppStrings.t(
              'سيُنقل الطلب إلى الأرشيف.',
              'The order will be moved to archive.',
              'La commande sera archivée.',
            ),
      confirmText: isCurrentlyArchived
          ? AppStrings.t('إلغاء', 'Unarchive', 'Désarchiver')
          : AppStrings.t('أرشفة', 'Archive', 'Archiver'),
      confirmColor: isCurrentlyArchived ? AppColors.info : AppColors.warning,
    );

    if (!confirmed || !mounted) return;

    setState(() {
      if (isCurrentlyArchived) {
        _restoring = true;
      } else {
        _archiving = true;
      }
    });

    final res = _kind == 'repair'
        ? (isCurrentlyArchived
              ? await AdminService.unarchiveRepairRequest(id)
              : await AdminService.archiveRepairRequest(id))
        : (isCurrentlyArchived
              ? await AdminService.unarchiveOrder(id)
              : await AdminService.archiveOrder(id));

    if (!mounted) return;

    setState(() {
      _archiving = false;
      _restoring = false;
    });

    _snack(
      res['message'] ?? AppStrings.t('تم', 'Done', 'Terminé'),
      isError: res['success'] != true,
    );

    if (res['success'] == true) {
      setState(() {
        _data = {
          ...?_data,
          'is_archived': isCurrentlyArchived ? 0 : 1,
          'archived_at': isCurrentlyArchived
              ? null
              : DateTime.now().toIso8601String(),
        };
      });
    }
  }

  Future<void> _restoreUserDeleted() async {
    if (_busy) return;
    final id = _data?['id'];
    if (id is! int) return;

    final confirmed = await _confirm(
      AppStrings.t('استعادة الطلب', 'Restore order', 'Restaurer'),
      AppStrings.t(
        'سيُستعاد الطلب ويظهر في قائمة المستخدم.',
        'The order will be restored to the user\'s list.',
        'La commande sera restaurée.',
      ),
      confirmText: AppStrings.t('استعادة', 'Restore', 'Restaurer'),
      confirmColor: AppColors.success,
    );

    if (!confirmed || !mounted) return;

    setState(() => _restoring = true);

    final res = await AdminService.restoreUserDeletedOrder(id);

    if (!mounted) return;
    setState(() => _restoring = false);

    _snack(
      res['message'] ?? AppStrings.t('تم', 'Done', 'Terminé'),
      isError: res['success'] != true,
    );

    if (res['success'] == true) {
      setState(() {
        _data = {...?_data, 'deleted_by_user': 0, 'deleted_at': null};
      });
    }
  }

  Future<void> _deletePermanently() async {
    if (_busy) return;
    final id = _data?['id'];
    if (id is! int) return;

    final confirmed = await _confirm(
      AppStrings.t('حذف نهائي', 'Delete permanently', 'Supprimer'),
      AppStrings.t(
        'سيُحذف الطلب نهائياً. لا يمكن التراجع!',
        'The order will be permanently deleted. Cannot be undone!',
        'La commande sera supprimée définitivement !',
      ),
      confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
      confirmColor: AppColors.error,
    );

    if (!confirmed || !mounted) return;

    setState(() => _deleting = true);

    final res = _kind == 'repair'
        ? await AdminService.deleteRepairRequest(id)
        : await AdminService.deleteOrder(id);

    if (!mounted) return;
    setState(() => _deleting = false);

    _snack(
      res['message'] ?? AppStrings.t('تم', 'Done', 'Terminé'),
      isError: res['success'] != true,
    );

    if (res['success'] == true) {
      Navigator.pop(context, true);
    }
  }

  // ============================================================
  // Attachments
  // ============================================================
  Future<void> _openAttachment(dynamic raw) async {
    final m = raw is Map
        ? Map<String, dynamic>.from(raw)
        : {'url': raw.toString()};
    final url = (m['url'] ?? m['file_url'] ?? m['media_url'] ?? '').toString();
    if (url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _downloadAttachment(dynamic raw) async {
    final m = raw is Map
        ? Map<String, dynamic>.from(raw)
        : {'url': raw.toString()};
    final url = (m['url'] ?? m['file_url'] ?? m['media_url'] ?? '').toString();
    if (url.isEmpty) return;
    final key = url;
    if (_downloading.contains(key)) return;
    setState(() => _downloading.add(key));
    try {
      final dir = await getApplicationDocumentsDirectory();
      final name =
          (m['name'] ?? m['filename'] ?? Uri.parse(url).pathSegments.last)
              .toString();
      final safe = name.isEmpty
          ? 'attachment_${DateTime.now().millisecondsSinceEpoch}'
          : name;
      final path = '${dir.path}/$safe';
      await Dio().download(url, path);
      if (!mounted) return;
      await Share.shareXFiles([XFile(path)]);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppStrings.t(
                'تعذّر حفظ المرفق',
                'Could not save attachment',
                'Impossible d\'enregistrer',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _downloading.remove(key));
    }
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final d = _data ?? widget.order;
    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: _cs.surface,
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(
            AppStrings.t(
              'تفاصيل الطلب',
              'Order details',
              'Détails de la commande',
            ),
          ),
          backgroundColor: _typeColor,
          foregroundColor: Colors.white,
          elevation: 0,
          actions: [
            if (_isUserDeleted)
              IconButton(
                tooltip: AppStrings.t('استعادة', 'Restore', 'Restaurer'),
                onPressed: _busy ? null : _restoreUserDeleted,
                icon: _restoring
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.restore_rounded),
              )
            else ...[
              IconButton(
                tooltip: _isArchived
                    ? AppStrings.t('إلغاء الأرشفة', 'Unarchive', 'Désarchiver')
                    : AppStrings.t('أرشفة', 'Archive', 'Archiver'),
                onPressed: _busy ? null : _toggleArchive,
                icon: (_archiving || _restoring)
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        _isArchived
                            ? Icons.unarchive_rounded
                            : Icons.archive_rounded,
                      ),
              ),
              IconButton(
                tooltip: AppStrings.t(
                  'حذف نهائي',
                  'Delete permanently',
                  'Supprimer',
                ),
                onPressed: _busy ? null : _deletePermanently,
                icon: _deleting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.delete_forever_rounded),
              ),
            ],
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
                  children: [
                    if (_isUserDeleted) _userDeletedBanner(),
                    if (_isArchived && !_isUserDeleted) _archivedBanner(),
                    if (_isCancelled && !_isUserDeleted && !_isArchived)
                      _cancelledBanner(),
                    _summary(d),
                    const SizedBox(height: _gap),

                    _customerCard(d),
                    const SizedBox(height: _gap),

                    if (_isInstallment) ...[
                      _installmentProductCard(d),
                      const SizedBox(height: _gap),
                      _installmentDetails(d),
                      const SizedBox(height: _gap),
                      _installmentReply(),
                      const SizedBox(height: _gap),
                    ] else if (_kind == 'repair') ...[
                      _repairCard(d),
                      const SizedBox(height: _gap),
                    ] else ...[
                      if (_items().isNotEmpty) ...[
                        _productsSection(d),
                        const SizedBox(height: _gap),
                      ],
                    ],

                    if (_type != 'installment' && _kind != 'repair') ...[
                      if ((d['location'] ?? '').toString().trim().isNotEmpty ||
                          (d['customer_notes'] ?? '')
                              .toString()
                              .trim()
                              .isNotEmpty) ...[
                        _deliverySection(d),
                        const SizedBox(height: _gap),
                      ],
                    ],

                    if (_type != 'installment' && _kind != 'repair') ...[
                      _summarySection(d),
                      const SizedBox(height: _gap),
                    ],

                    if (_kind != 'payment') ...[
                      _timeline(d),
                      const SizedBox(height: _gap),
                    ],

                    if (_attachmentItems().isNotEmpty) ...[
                      _attachments(),
                      const SizedBox(height: _gap),
                    ],

                    _managementActions(d),
                  ],
                ),
              ),
      ),
    );
  }

  // ============================================================
  // Banners
  // ============================================================
  Widget _userDeletedBanner() => _banner(
    icon: Icons.person_off_rounded,
    color: _cs.error,
    title: AppStrings.t(
      'حُذف بواسطة المستخدم',
      'Deleted by user',
      'Supprimée par l\'utilisateur',
    ),
    actionLabel: AppStrings.t('استعادة', 'Restore', 'Restaurer'),
    onAction: _busy ? null : _restoreUserDeleted,
  );

  Widget _archivedBanner() => _banner(
    icon: Icons.inventory_2_rounded,
    color: _cs.tertiary,
    title: AppStrings.t(
      'هذا الطلب مؤرشف',
      'This order is archived',
      'Cette commande est archivée',
    ),
    actionLabel: AppStrings.t('إلغاء', 'Unarchive', 'Désarchiver'),
    onAction: _busy ? null : _toggleArchive,
  );

  Widget _cancelledBanner() => _banner(
    icon: Icons.cancel_rounded,
    color: _cs.outline,
    title: AppStrings.t(
      'هذا الطلب ملغي',
      'This order is cancelled',
      'Cette commande est annulée',
    ),
    actionLabel: null,
    onAction: null,
  );

  Widget _banner({
    required IconData icon,
    required Color color,
    required String title,
    String? actionLabel,
    VoidCallback? onAction,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: color.withValues(alpha: 0.35)),
    ),
    child: Row(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.restore_rounded, size: 16),
            label: Text(actionLabel),
            style: TextButton.styleFrom(
              foregroundColor: color,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
      ],
    ),
  );

  // ============================================================
  // Card
  // ============================================================
  Widget _card(Widget child) => Container(
    margin: const EdgeInsets.only(bottom: _gap),
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _border),
    ),
    child: child,
  );

  Widget _sectionTitle(IconData icon, String title, {Widget? trailing}) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: _typeColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Icon(icon, size: 15, color: _typeColor),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 14.5,
              color: _textPrimary,
            ),
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  // ============================================================
  // Summary
  // ============================================================
  Widget _summary(Map<String, dynamic> d) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _typeColor.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(_typeIcon, color: _typeColor, size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _typeLabel(_type),
                    style: TextStyle(
                      color: _typeColor,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _formatDate(d['created_at']),
                    style: TextStyle(color: _textHint, fontSize: 11),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _statusColor(_status).withValues(alpha: .12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _statusLabel(_status),
                style: TextStyle(
                  color: _statusColor(_status),
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
        if (_num(d['total_price']) > 0) ...[
          const SizedBox(height: 14),
          Text(
            '${_num(d['total_price']).toStringAsFixed(0)} DA',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w900,
              color: _typeColor,
            ),
          ),
        ],
      ],
    ),
  );

  // ============================================================
  // Customer Card
  // ============================================================
  Widget _customerCard(Map<String, dynamic> d) {
    final name = (d['user_name_full'] ?? d['user_name'] ?? '').toString();
    final phone = (d['user_phone'] ?? '').toString();
    final avatar = d['user_avatar']?.toString() ?? '';
    final uid = d['user_id'] is int ? d['user_id'] as int : 0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: uid > 0 ? _openCustomerProfile : null,
        child: _card(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sectionTitle(
                Icons.person_rounded,
                AppStrings.t('العميل', 'Customer', 'Client'),
                trailing: uid > 0
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(child: Text(
                            AppStrings.t('الملف الشخصي', 'Profile', 'Profil'), maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _cs.primary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          )),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 12,
                            color: _cs.primary,
                          ),
                        ],
                      )
                    : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: _typeColor.withValues(alpha: .12),
                      shape: BoxShape.circle,
                      image: avatar.isNotEmpty
                          ? DecorationImage(
                              image: NetworkImage(avatar),
                              fit: BoxFit.cover,
                              onError: (_, __) {},
                            )
                          : null,
                    ),
                    child: avatar.isEmpty
                        ? Center(
                            child: Text(
                              name.isNotEmpty ? name[0].toUpperCase() : '?',
                              style: TextStyle(
                                color: _typeColor,
                                fontWeight: FontWeight.w900,
                                fontSize: 20,
                              ),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.isEmpty ? '—' : name,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: _textPrimary,
                          ),
                        ),
                        if (phone.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          SafeRow(
                            children: [
                              Icon(
                                Icons.phone_rounded,
                                size: 12,
                                color: _textHint,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                phone,
                                style: TextStyle(
                                  color: _textSecondary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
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

  // ============================================================
  // Products Section
  // ============================================================
  Widget _productsSection(Map<String, dynamic> d) {
    final items = _items();
    if (items.isEmpty) return const SizedBox.shrink();

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            Icons.shopping_bag_rounded,
            AppStrings.t('المنتجات', 'Products', 'Produits'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: _typeColor.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${items.length}',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: _typeColor,
                ),
              ),
            ),
          ),
          if (_loadingProducts) ...[
            const SizedBox(height: 10),
            SafeRow(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
                Text(
                  AppStrings.t(
                    'جاري تحميل صور المنتجات...',
                    'Loading product images...',
                    'Chargement des images...',
                  ),
                  style: TextStyle(
                    color: _textHint,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          ...items.asMap().entries.map((entry) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: entry.key == items.length - 1 ? 0 : 10,
              ),
              child: _productTile(entry.value),
            );
          }),
        ],
      ),
    );
  }

  Widget _productTile(Map<String, dynamic> item) {
    final product = _findProduct(item);

    final rawName = item['name']?.toString() ?? '';
    final displayName = (product != null && product.name.isNotEmpty)
        ? product.name
        : (rawName.isNotEmpty ? rawName : '—');

    final rawPrice = _num(item['price']);
    final displayPrice = (product != null && product.price > 0)
        ? product.price
        : rawPrice;

    final qtyRaw = item['qty'] ?? item['quantity'] ?? 1;
    final qty = qtyRaw is int
        ? qtyRaw
        : (qtyRaw is num ? qtyRaw.toInt() : int.tryParse('$qtyRaw') ?? 1);

    final lineTotalRaw = item['total'];
    final lineTotal = lineTotalRaw is num
        ? lineTotalRaw.toDouble()
        : (double.tryParse('$lineTotalRaw') ?? displayPrice * qty);

    String imageUrl = '';
    if (product != null) {
      if (product.mainImages.isNotEmpty) {
        imageUrl = product.mainImages.first;
      } else if (product.imageUrl.isNotEmpty) {
        imageUrl = product.imageUrl;
      }
    }
    if (imageUrl.isEmpty) {
      imageUrl =
          item['image_url']?.toString() ??
          item['main_image_url']?.toString() ??
          '';
    }

    final hasImage = imageUrl.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: SizedBox(
              width: 64,
              height: 64,
              child: hasImage
                  ? CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          _productPlaceholder(loading: true),
                      errorWidget: (_, __, ___) => _productPlaceholder(),
                    )
                  : _productPlaceholder(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    height: 1.3,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                SafeRow(
                  children: [
                    if (displayPrice > 0)
                      Text(
                        '${displayPrice.toStringAsFixed(0)} DA',
                        style: TextStyle(
                          color: _textSecondary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (displayPrice > 0) const SizedBox(width: 6),
                    Text(
                      '× $qty',
                      style: TextStyle(
                        color: _textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _typeColor.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${lineTotal.toStringAsFixed(0)} DA',
                    style: TextStyle(
                      color: _typeColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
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

  Widget _productPlaceholder({bool loading = false}) => Container(
    color: _surfaceAlt,
    alignment: Alignment.center,
    child: loading
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(Icons.image_outlined, size: 26, color: _textHint),
  );

  // ============================================================
  // Installment
  // ============================================================
  Widget _installmentProductCard(Map<String, dynamic> d) {
    final details = _details();
    final productId = _parseId(details['product_id']);
    final rawTitle =
        details['product_title']?.toString() ??
        details['product_name']?.toString() ??
        '';

    ProductModel? product;
    if (productId != null && productId > 0) {
      product = _productsMap[productId];
    }

    final displayName = (product != null && product.name.isNotEmpty)
        ? product.name
        : (rawTitle.isNotEmpty ? rawTitle : '—');

    String imageUrl = '';
    if (product != null) {
      if (product.mainImages.isNotEmpty) {
        imageUrl = product.mainImages.first;
      } else if (product.imageUrl.isNotEmpty) {
        imageUrl = product.imageUrl;
      }
    }

    final hasImage = imageUrl.isNotEmpty;

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            Icons.shopping_bag_outlined,
            AppStrings.t('المنتج', 'Product', 'Produit'),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _surfaceAlt,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: _border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: SizedBox(
                    width: 72,
                    height: 72,
                    child: hasImage
                        ? CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, __) =>
                                _productPlaceholder(loading: true),
                            errorWidget: (_, __, ___) => _productPlaceholder(),
                          )
                        : _productPlaceholder(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          height: 1.3,
                          color: _textPrimary,
                        ),
                      ),
                      if (product != null && product.price > 0) ...[
                        const SizedBox(height: 6),
                        Text(
                          '${product.price.toStringAsFixed(0)} DA',
                          style: TextStyle(
                            color: _typeColor,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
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

  Widget _installmentDetails(Map<String, dynamic> d) {
    final details = _details();
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            Icons.payments_outlined,
            AppStrings.t(
              'تفاصيل التقسيط',
              'Installment details',
              'Détails de l\'échelonnement',
            ),
          ),
          const SizedBox(height: 10),
          _line(
            AppStrings.t('السعر الأصلي', 'Original price', 'Prix initial'),
            '${_num(details['product_price']).toStringAsFixed(0)} DA',
          ),
          _line(
            AppStrings.t('الدفعة الأولى', 'Down payment', 'Premier versement'),
            '${_num(details['down_payment']).toStringAsFixed(0)} DA',
          ),
          _line(
            AppStrings.t('المدة', 'Duration', 'Durée'),
            '${details['months'] ?? '-'} ${AppStrings.t("أشهر", "months", "mois")}',
          ),
          _line(
            AppStrings.t('القسط الشهري', 'Monthly payment', 'Mensualité'),
            '${_num(details['monthly_payment']).toStringAsFixed(0)} DA',
          ),
          if ('${d['customer_notes'] ?? ''}'.trim().isNotEmpty)
            _line(
              AppStrings.t(
                'ملاحظات العميل',
                'Customer notes',
                'Notes du client',
              ),
              d['customer_notes'].toString(),
            ),
        ],
      ),
    );
  }

  Widget _installmentReply() => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFF6C3FF5).withValues(alpha: .1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.reply_rounded, color: Color(0xFF6C3FF5)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.t(
                      'رد الإدارة',
                      'Admin reply',
                      'Réponse de l\'administration',
                    ),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: _textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppStrings.t(
                      'سيصل هذا الرد للعميل كإشعار.',
                      'This reply will reach the customer as a notification.',
                      'Cette réponse parviendra au client comme notification.',
                    ),
                    style: TextStyle(color: _textHint, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _replyCtrl,
          minLines: 4,
          maxLines: 7,
          textDirection: TextDirection.rtl,
          decoration: InputDecoration(
            hintText: AppStrings.t(
              'اكتب تفاصيل الرد...',
              'Write the reply details...',
              'Écrivez les détails de la réponse...',
            ),
            filled: true,
            fillColor: _surfaceAlt,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: Color(0xFF6C3FF5),
                width: 1.5,
              ),
            ),
            contentPadding: const EdgeInsets.all(14),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _replying
                    ? null
                    : () {
                        _replyCtrl.text = AppStrings.t(
                          'تم استلام طلبك، وسنراجع البيانات ونتواصل معك لاستكمال إجراءات التقسيط.',
                          'We received your request, we will review it and contact you.',
                          'Nous avons reçu votre demande, nous vous contacterons.',
                        );
                      },
                icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                label: Text(
                  AppStrings.t('رد جاهز', 'Quick reply', 'Réponse rapide'),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: _replying ? null : _sendInstallmentReply,
                icon: _replying
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 18),
                label: Text(
                  _replying
                      ? AppStrings.t(
                          'جارٍ الإرسال...',
                          'Sending...',
                          'Envoi...',
                        )
                      : AppStrings.t('إرسال الرد', 'Send reply', 'Envoyer'),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C3FF5),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  // ============================================================
  Widget _repairCard(Map<String, dynamic> d) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(
          Icons.build_circle_rounded,
          AppStrings.t('بيانات الصيانة', 'Repair details', 'Détails'),
        ),
        const SizedBox(height: 10),
        _line(
          AppStrings.t('الجهاز', 'Device', 'Appareil'),
          '${d['device_type'] ?? ''} ${d['device_model'] ?? ''}',
        ),
        _line(
          AppStrings.t('الأولوية', 'Priority', 'Priorité'),
          d['priority']?.toString() ?? 'normal',
        ),
        _line(
          AppStrings.t('العطل', 'Issue', 'Problème'),
          d['issue_description']?.toString() ?? '',
        ),
        if ('${d['customer_notes'] ?? ''}'.isNotEmpty)
          _line(
            AppStrings.t('ملاحظات', 'Notes', 'Remarques'),
            d['customer_notes'].toString(),
          ),
      ],
    ),
  );

  // ============================================================
  Widget _deliverySection(Map<String, dynamic> d) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(
          Icons.location_on_rounded,
          AppStrings.t('معلومات التوصيل', 'Delivery info', 'Livraison'),
        ),
        const SizedBox(height: 10),
        if ('${d['location'] ?? ''}'.trim().isNotEmpty)
          _line(
            AppStrings.t('الموقع', 'Location', 'Emplacement'),
            d['location'].toString(),
          ),
        if ('${d['customer_notes'] ?? ''}'.trim().isNotEmpty)
          _line(
            AppStrings.t('ملاحظات العميل', 'Customer notes', 'Notes du client'),
            d['customer_notes'].toString(),
          ),
      ],
    ),
  );

  // ============================================================
  Widget _summarySection(Map<String, dynamic> d) {
    final total = _num(d['total_price']);
    if (total == 0) return const SizedBox.shrink();

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            Icons.receipt_rounded,
            AppStrings.t('الفاتورة', 'Invoice', 'Facture'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.t(
                    'الإجمالي النهائي',
                    'Final total',
                    'Total final',
                  ),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: _textPrimary,
                  ),
                ),
              ),
              Text(
                '${total.toStringAsFixed(0)} DA',
                style: TextStyle(
                  color: _typeColor,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  Widget _timeline(Map<String, dynamic> d) {
    const states = ['pending', 'confirmed', 'processing', 'delivered'];
    final currentIndex = states.indexOf(_status);
    final isCancelled = _status == 'cancelled';

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            Icons.timeline_rounded,
            AppStrings.t(
              'مراحل الطلب',
              'Order stages',
              'Étapes de la commande',
            ),
          ),
          const SizedBox(height: 14),
          if (isCancelled)
            SafeRow(
              children: [
                Icon(
                  Icons.cancel_rounded,
                  color: _statusColor('cancelled'),
                  size: 26,
                ),
                const SizedBox(width: 10),
                Text(
                  AppStrings.t(
                    'تم إلغاء هذا الطلب',
                    'This order was cancelled',
                    'Cette commande a été annulée',
                  ),
                  style: TextStyle(
                    color: _statusColor('cancelled'),
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ],
            )
          else
            ...List.generate(states.length, (i) {
              final stateKey = states[i];
              final isDone = currentIndex > i;
              final isActive = currentIndex == i;
              final isPending = currentIndex < i;
              final color = isDone
                  ? (_isDark ? const Color(0xFF81C784) : AppColors.success)
                  : isActive
                  ? _statusColor(stateKey)
                  : _cs.outlineVariant;

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isPending
                            ? _surfaceAlt
                            : color.withValues(alpha: .15),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: color,
                          width: isActive ? 2.5 : 1.5,
                        ),
                      ),
                      child: isDone
                          ? Icon(Icons.check_rounded, color: color, size: 16)
                          : Icon(
                              isActive
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: color,
                              size: 15,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _statusLabel(stateKey),
                        style: TextStyle(
                          fontWeight: isActive
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: isPending ? _textHint : _textPrimary,
                        ),
                      ),
                    ),
                    if (isActive)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: .15),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          AppStrings.t('الآن', 'Now', 'Maintenant'),
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            color: color,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  // ============================================================
  Widget _attachments() => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(
          Icons.attach_file_rounded,
          AppStrings.t('المرفقات', 'Attachments', 'Pièces jointes'),
          trailing: Text(
            '${_attachmentItems().length}',
            style: TextStyle(color: _textHint),
          ),
        ),
        const SizedBox(height: 10),
        ..._attachmentItems().map((raw) {
          final m = raw is Map
              ? Map<String, dynamic>.from(raw)
              : {'url': raw.toString()};
          final url = (m['url'] ?? m['file_url'] ?? m['media_url'] ?? '')
              .toString();
          final image =
              url.toLowerCase().contains('.jpg') ||
              url.toLowerCase().contains('.jpeg') ||
              url.toLowerCase().contains('.png') ||
              url.toLowerCase().contains('.webp');
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _surfaceAlt,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                if (image)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: CachedNetworkImage(
                      imageUrl: url,
                      width: 54,
                      height: 54,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: _typeColor.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.insert_drive_file_rounded,
                      color: _typeColor,
                    ),
                  ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    (m['name'] ?? m['filename'] ?? '').toString(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _openAttachment(raw),
                  icon: const Icon(Icons.open_in_new_rounded),
                ),
                IconButton(
                  onPressed: () => _downloadAttachment(raw),
                  icon: _downloading.contains(url)
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_rounded),
                ),
              ],
            ),
          );
        }),
      ],
    ),
  );

  // ============================================================
  // Management Actions
  // ============================================================
  Widget _managementActions(Map<String, dynamic> d) {
    final canStatus = !_isArchived && !_isUserDeleted && !_isCancelled;

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            Icons.settings_rounded,
            AppStrings.t('إجراءات الإدارة', 'Management actions', 'Actions'),
          ),
          const SizedBox(height: 14),

          if (canStatus) ...[
            _bigAction(
              icon: Icons.timeline_rounded,
              color: _typeColor,
              title: AppStrings.t(
                'تحديث الحالة',
                'Update status',
                'Mettre à jour',
              ),
              subtitle: AppStrings.t(
                'الحالة الحالية: ${_statusLabel(_status)}',
                'Current: ${_statusLabel(_status)}',
                'Actuel : ${_statusLabel(_status)}',
              ),
              onTap: _showStatusPicker,
            ),
            const SizedBox(height: 10),
          ],

          if (!_isUserDeleted) ...[
            _bigAction(
              icon: _isArchived
                  ? Icons.unarchive_rounded
                  : Icons.archive_rounded,
              color: _isArchived ? AppColors.info : AppColors.warning,
              title: _isArchived
                  ? AppStrings.t('إلغاء الأرشفة', 'Unarchive', 'Désarchiver')
                  : AppStrings.t('أرشفة الطلب', 'Archive order', 'Archiver'),
              subtitle: _isArchived
                  ? AppStrings.t(
                      'إرجاع الطلب للقائمة',
                      'Return to current list',
                      'Retour à la liste',
                    )
                  : AppStrings.t(
                      'نقل الطلب إلى الأرشيف',
                      'Move to archive',
                      'Déplacer vers l\'archive',
                    ),
              onTap: _busy ? null : _toggleArchive,
              loading: _archiving || _restoring,
            ),
            const SizedBox(height: 10),
          ] else ...[
            _bigAction(
              icon: Icons.restore_rounded,
              color: AppColors.success,
              title: AppStrings.t(
                'استعادة الطلب',
                'Restore order',
                'Restaurer',
              ),
              subtitle: AppStrings.t(
                'إرجاعه لقائمة المستخدم',
                'Return to user list',
                'Retour à la liste du client',
              ),
              onTap: _busy ? null : _restoreUserDeleted,
              loading: _restoring,
            ),
            const SizedBox(height: 10),
          ],

          Divider(color: _border, height: 20),

          _bigAction(
            icon: Icons.delete_forever_rounded,
            color: AppColors.error,
            title: AppStrings.t('حذف نهائي', 'Delete permanently', 'Supprimer'),
            subtitle: AppStrings.t(
              'إزالة الطلب نهائياً',
              'Remove permanently',
              'Supprimer définitivement',
            ),
            destructive: true,
            onTap: _busy ? null : _deletePermanently,
            loading: _deleting,
          ),
        ],
      ),
    );
  }

  Widget _bigAction({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    bool destructive = false,
    bool loading = false,
  }) {
    return Material(
      color: destructive
          ? AppColors.error.withValues(alpha: .06)
          : color.withValues(alpha: .06),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: loading ? null : onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: color.withValues(alpha: destructive ? .35 : .25),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: loading
                    ? Padding(
                        padding: const EdgeInsets.all(12),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: color,
                        ),
                      )
                    : Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: destructive ? AppColors.error : _textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: _textHint),
                    ),
                  ],
                ),
              ),
              if (!loading)
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: color.withValues(alpha: .6),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: TextStyle(
              color: _textHint,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
            ),
          ),
        ),
      ],
    ),
  );

  String _formatDate(dynamic raw) {
    try {
      final d = DateTime.parse('$raw'.replaceFirst(' ', 'T'));
      return '${d.day}/${d.month}/${d.year} • '
          '${d.hour.toString().padLeft(2, '0')}:'
          '${d.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '$raw';
    }
  }

  Future<bool> _confirm(
    String title,
    String message, {
    String confirmText = '',
    Color confirmColor = AppColors.primary,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        content: Text(message, style: const TextStyle(height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.t('تراجع', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: confirmColor),
            child: Text(
              confirmText.isEmpty
                  ? AppStrings.t('تأكيد', 'Confirm', 'Confirmer')
                  : confirmText,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted || msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.error : null,
      ),
    );
  }
}
