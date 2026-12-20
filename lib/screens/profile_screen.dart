import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';

import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../core/session_manager.dart';
import '../core/tracking_manager.dart';
import '../models/user_media_model.dart';
import '../services/profile_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import 'login_screen.dart';
import 'orders_screen.dart';
import 'profile_edit_screen.dart';
import 'wishlist_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  Map<String, dynamic>? _profile;
  List<UserMediaModel> _media = [];

  bool _loading = true;
  bool _uploading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  // Theme helpers
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _textPrimary => _cs.onSurface;
  Color get _textSecondary => _cs.onSurfaceVariant;
  Color get _textHint => _cs.onSurfaceVariant.withValues(alpha: .55);

  // ============================================================
  // Load
  // ============================================================
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final results = await Future.wait([
      ProfileService.fetchProfile(),
      ProfileService.fetchMyMedia(),
    ]);

    if (!mounted) return;

    final profile = results[0] as Map<String, dynamic>?;
    final media = results[1] as List<UserMediaModel>;

    setState(() {
      _profile = profile;
      _media = media;
      _loading = false;
      if (profile == null) {
        _error = AppStrings.t(
          'تعذّر تحميل الملف الشخصي',
          'Could not load profile',
          'Impossible de charger le profil',
        );
      }
    });

    TrackingManager.trackScreen('ProfileScreen');
  }

  // ============================================================
  // Upload
  // ============================================================
  Future<void> _showUploadOptions() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: _cs.surface,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text(
              AppStrings.t('إضافة صورة', 'Add photo', 'Ajouter une photo'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: _textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _cs.primary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.camera_alt_rounded, color: _cs.primary),
              ),
              title: Text(AppStrings.t('الكاميرا', 'Camera', 'Appareil photo')),
              onTap: () {
                Navigator.pop(context);
                _pickAndUpload(fromCamera: true);
              },
            ),
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _cs.tertiary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.photo_library_rounded, color: _cs.tertiary),
              ),
              title: Text(AppStrings.t('معرض الصور', 'Gallery', 'Galerie')),
              onTap: () {
                Navigator.pop(context);
                _pickAndUpload(fromCamera: false);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndUpload({bool fromCamera = false}) async {
    final file = await ProfileService.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
    );

    if (file == null) return;
    if (!mounted) return;

    setState(() => _uploading = true);

    final res = await ProfileService.uploadMedia(
      file: file,
      mediaType: 'image',
    );

    if (!mounted) return;
    setState(() => _uploading = false);

    if (res['success'] == true) {
      _snack(
        AppStrings.t('تم رفع الصورة', 'Photo uploaded', 'Photo téléchargée'),
      );
      await _load();
    } else {
      _snack(
        res['message']?.toString() ??
            AppStrings.t(
              'فشل الرفع',
              'Upload failed',
              'Échec du téléchargement',
            ),
        isError: true,
      );
    }
  }

  // ============================================================
  // Media Actions
  // ============================================================
  Future<void> _setAsAvatar(UserMediaModel media) async {
    final confirmed = await _confirm(
      AppStrings.t(
        'تعيين كصورة شخصية',
        'Set as profile picture',
        'Définir comme photo',
      ),
      AppStrings.t(
        'هل تريد تعيين هذه الصورة كصورة ملفك الشخصي؟',
        'Set this image as your profile picture?',
        'Définir cette image comme photo de profil ?',
      ),
      confirmText: AppStrings.t('تعيين', 'Set', 'Définir'),
      confirmColor: _cs.primary,
    );

    if (!confirmed) return;

    final res = await ProfileService.setAsAvatar(media.id);

    if (!mounted) return;

    if (res['success'] == true) {
      _snack(AppStrings.t('تم تعيين الصورة', 'Photo set', 'Photo définie'));
      await _load();
    } else {
      _snack(
        res['message']?.toString() ?? AppStrings.t('فشل', 'Failed', 'Échec'),
        isError: true,
      );
    }
  }

  Future<void> _deleteMedia(UserMediaModel media) async {
    final confirmed = await _confirm(
      AppStrings.t('حذف الصورة', 'Delete photo', 'Supprimer la photo'),
      AppStrings.t(
        'هل أنت متأكد من حذف هذه الصورة؟',
        'Are you sure you want to delete this image?',
        'Voulez-vous vraiment supprimer cette image ?',
      ),
      confirmText: AppStrings.t('حذف', 'Delete', 'Supprimer'),
      confirmColor: _cs.error,
    );

    if (!confirmed) return;

    setState(() => _media.removeWhere((m) => m.id == media.id));

    final res = await ProfileService.deleteMedia(media.id);

    if (!mounted) return;

    if (res['success'] == true) {
      _snack(AppStrings.t('تم حذف الصورة', 'Photo deleted', 'Photo supprimée'));
    } else {
      _snack(
        res['message']?.toString() ?? AppStrings.t('فشل', 'Failed', 'Échec'),
        isError: true,
      );
      await _load();
    }
  }

  void _openMediaViewer(UserMediaModel media) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: CachedNetworkImage(
                imageUrl: media.fileUrl,
                fit: BoxFit.contain,
                placeholder: (_, __) => const SizedBox(
                  height: 300,
                  child: Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (_, __, ___) => const SizedBox(
                  height: 300,
                  child: Icon(Icons.broken_image_rounded, size: 64),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _dialogAction(
                  icon: Icons.account_circle_rounded,
                  label: AppStrings.t(
                    'صورة شخصية',
                    'Profile pic',
                    'Photo de profil',
                  ),
                  color: _cs.primary,
                  onTap: () {
                    Navigator.pop(context);
                    _setAsAvatar(media);
                  },
                ),
                const SizedBox(width: 12),
                _dialogAction(
                  icon: Icons.delete_outline_rounded,
                  label: AppStrings.t('حذف', 'Delete', 'Supprimer'),
                  color: _cs.error,
                  onTap: () {
                    Navigator.pop(context);
                    _deleteMedia(media);
                  },
                ),
                const SizedBox(width: 12),
                _dialogAction(
                  icon: Icons.close_rounded,
                  label: AppStrings.t('إغلاق', 'Close', 'Fermer'),
                  color: _textSecondary,
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dialogAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Flexible(child: Text(
                label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              )),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Navigation
  // ============================================================
  Future<void> _openEdit() async {
    if (_profile == null) return;

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ProfileEditScreen(profile: _profile!)),
    );

    if (result == true) {
      await ProfileService.refreshSession();
      _load();
    }
  }

  void _openOrders() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const OrdersScreen()),
    );
  }

  void _openWishlist() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const WishlistScreen()),
    );
  }

  // ============================================================
  // Logout
  // ============================================================
  Future<void> _logout() async {
    final confirmed = await _confirm(
      AppStrings.t('تسجيل الخروج', 'Sign out', 'Déconnexion'),
      AppStrings.t(
        'هل أنت متأكد من تسجيل الخروج؟',
        'Are you sure you want to sign out?',
        'Voulez-vous vraiment vous déconnecter ?',
      ),
      confirmText: AppStrings.t('خروج', 'Sign out', 'Quitter'),
      confirmColor: _cs.error,
    );

    if (!confirmed) return;

    await TrackingManager.trackLogout();
    await TrackingManager.endSession();
    TrackingManager.reset();
    await SessionManager.logout();

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  // ============================================================
  // Helpers
  // ============================================================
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
            child: Text(AppStrings.t('إلغاء', 'Cancel', 'Annuler')),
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
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? _cs.error : null,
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
        backgroundColor: _cs.surface,
        body: _loading
            ? const AppLoader()
            : _error != null
            ? Scaffold(
                appBar: AppBar(
                  title: Text(
                    AppStrings.t('الملف الشخصي', 'Profile', 'Profil'),
                  ),
                  backgroundColor: _cs.surface,
                  foregroundColor: _cs.onSurface,
                  surfaceTintColor: Colors.transparent,
                ),
                body: AppError(message: _error!, onRetry: _load),
              )
            : _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    final p = _profile!;
    final name = p['name']?.toString() ?? '';
    final isVerified = p['is_verified'] == true || p['is_verified'] == 1;
    final isAdmin = p['role'] == 'admin';

    return Column(
      children: [
        _buildHeaderSection(p, name, isVerified, isAdmin),

        // ─── TabBar ───
        Container(
          color: _cs.surface,
          child: Column(
            children: [
              Container(
                height: 1,
                color: _cs.outlineVariant.withValues(alpha: .4),
              ),
              TabBar(
                controller: _tabCtrl,
                labelColor: _cs.primary,
                unselectedLabelColor: _textSecondary,
                indicatorColor: _cs.primary,
                indicatorWeight: 2.5,
                dividerColor: Colors.transparent,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
                tabs: [
                  Tab(
                    height: 48,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.photo_library_rounded, size: 16),
                        const SizedBox(width: 6),
                        Flexible(child: Text(
                          AppStrings.t(
                            'الصور (${_media.length})',
                            'Photos (${_media.length})',
                            'Photos (${_media.length})',
                          ), maxLines: 1, overflow: TextOverflow.ellipsis,
                        )),
                      ],
                    ),
                  ),
                  Tab(
                    height: 48,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.info_outline_rounded, size: 16),
                        const SizedBox(width: 6),
                        Flexible(child: Text(AppStrings.t('معلوماتي', 'My info', 'Mes infos'), maxLines: 1, overflow: TextOverflow.ellipsis,)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // ─── Tab Content ───
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [_buildGalleryTab(), _buildInfoTab(p)],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Header Section — مع تمرير منفصل داخل العمود الرئيسي
  // ============================================================
  Widget _buildHeaderSection(
    Map<String, dynamic> p,
    String name,
    bool isVerified,
    bool isAdmin,
  ) {
    return Container(
      color: _cs.surface,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ─── Top bar ───
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back_rounded, color: _cs.onSurface),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Text(
                      AppStrings.t('الملف الشخصي', 'Profile', 'Profil'),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: _textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.edit_rounded, color: _cs.primary),
                    tooltip: AppStrings.t('تعديل', 'Edit', 'Modifier'),
                    onPressed: _openEdit,
                  ),
                  IconButton(
                    icon: Icon(Icons.logout_rounded, color: _cs.error),
                    tooltip: AppStrings.t('خروج', 'Sign out', 'Quitter'),
                    onPressed: _logout,
                  ),
                ],
              ),
            ),

            // ─── Avatar ───
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _buildAvatar(p, name, isVerified),
            ),
            const SizedBox(height: 12),

            // ─── Name + Admin Badge ───
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (isAdmin) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _cs.tertiary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        AppStrings.t('مدير', 'Admin', 'Admin'),
                        style: TextStyle(
                          color: _cs.onTertiary,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 4),

            // ─── Profession ───
            if ((p['profession'] ?? '').toString().isNotEmpty)
              Text(
                p['profession'].toString(),
                style: TextStyle(
                  color: _textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            const SizedBox(height: 16),

            // ─── Stats ───
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildStats(),
            ),
            const SizedBox(height: 14),

            // ─── Quick Actions ───
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildQuickActions(),
            ),
            const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(Map<String, dynamic> p, String name, bool isVerified) {
    final avatarUrl = p['avatar_url']?.toString() ?? '';

    return Stack(
      children: [
        Container(
          width: 110,
          height: 110,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: _cs.primary.withValues(alpha: .30),
              width: 3,
            ),
          ),
          child: ClipOval(
            child: avatarUrl.isEmpty
                ? Container(
                    color: _cs.primary.withValues(alpha: .15),
                    alignment: Alignment.center,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: TextStyle(
                        color: _cs.primary,
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  )
                : CachedNetworkImage(
                    imageUrl: avatarUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: _cs.surfaceContainerHighest,
                      child: const Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      color: _cs.primary.withValues(alpha: .15),
                      alignment: Alignment.center,
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: TextStyle(
                          color: _cs.primary,
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
        if (isVerified)
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: _cs.surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _cs.primary.withValues(alpha: .3),
                  width: 2,
                ),
              ),
              child: Icon(Icons.verified_rounded, color: _cs.primary, size: 20),
            ),
          ),
        Positioned(
          bottom: 0,
          left: 0,
          child: GestureDetector(
            onTap: _showUploadOptions,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _cs.primary,
                shape: BoxShape.circle,
                border: Border.all(color: _cs.surface, width: 2),
              ),
              child: Icon(
                Icons.camera_alt_rounded,
                color: _cs.onPrimary,
                size: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Stats
  // ============================================================
  Widget _buildStats() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _cs.surfaceContainerHighest.withValues(alpha: _isDark ? .5 : 1),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: _cs.outlineVariant.withValues(alpha: .5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _statBox(
              icon: Icons.receipt_long_rounded,
              value: '—',
              label: AppStrings.t('طلباتي', 'Orders', 'Commandes'),
            ),
          ),
          _divider(),
          Expanded(
            child: _statBox(
              icon: Icons.favorite_rounded,
              value: '—',
              label: AppStrings.t('المفضلة', 'Wishlist', 'Favoris'),
            ),
          ),
          _divider(),
          Expanded(
            child: _statBox(
              icon: Icons.photo_library_rounded,
              value: '${_media.length}',
              label: AppStrings.t('صور', 'Photos', 'Photos'),
            ),
          ),
          _divider(),
          Expanded(
            child: _statBox(
              icon: Icons.workspace_premium_rounded,
              value:
                  _profile!['is_verified'] == 1 ||
                      _profile!['is_verified'] == true
                  ? AppStrings.t('موثّق', 'Verified', 'Vérifié')
                  : AppStrings.t('عادي', 'Normal', 'Normal'),
              label: AppStrings.t('الحالة', 'Status', 'Statut'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return Container(
      width: 1,
      height: 36,
      color: _cs.outlineVariant.withValues(alpha: .5),
    );
  }

  Widget _statBox({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: _cs.primary, size: 18),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: _textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 10, color: _textSecondary),
        ),
      ],
    );
  }

  // ============================================================
  // Quick Actions
  // ============================================================
  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _quickButton(
            icon: Icons.receipt_long_rounded,
            label: AppStrings.t('طلباتي', 'Orders', 'Commandes'),
            onTap: _openOrders,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _quickButton(
            icon: Icons.favorite_rounded,
            label: AppStrings.t('المفضلة', 'Wishlist', 'Favoris'),
            onTap: _openWishlist,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _quickButton(
            icon: Icons.edit_rounded,
            label: AppStrings.t('تعديل', 'Edit', 'Modifier'),
            onTap: _openEdit,
          ),
        ),
      ],
    );
  }

  Widget _quickButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _cs.surfaceContainerHighest.withValues(alpha: _isDark ? .5 : 1),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: _cs.outlineVariant.withValues(alpha: .5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: _cs.primary, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: _textPrimary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Gallery Tab — ✅ GridView قابل للتمرير بشكل صحيح
  // ============================================================
  Widget _buildGalleryTab() {
    return Container(
      color: _cs.surface,
      child: Column(
        children: [
          // ─── زر الإضافة ───
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _uploading ? null : _showUploadOptions,
                icon: _uploading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.add_photo_alternate_rounded),
                label: Text(
                  _uploading
                      ? AppStrings.t(
                          'جاري الرفع...',
                          'Uploading...',
                          'Téléchargement...',
                        )
                      : AppStrings.t(
                          'إضافة صورة',
                          'Add photo',
                          'Ajouter une photo',
                        ),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _cs.primary,
                  foregroundColor: _cs.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
            ),
          ),

          // ─── GridView (يملأ المساحة المتبقية + قابل للتمرير) ───
          Expanded(
            child: _media.isEmpty
                ? _buildEmptyGallery()
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                    physics: const AlwaysScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 6,
                          mainAxisSpacing: 6,
                        ),
                    itemCount: _media.length,
                    itemBuilder: (_, i) => _mediaTile(_media[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyGallery() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: _cs.primary.withValues(alpha: .08),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.photo_library_outlined,
                        size: 42,
                        color: _cs.primary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      AppStrings.t(
                        'لا توجد صور بعد',
                        'No photos yet',
                        'Aucune photo',
                      ),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: _textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.t(
                        'أضف صوراً لتظهر في معرضك',
                        'Add photos to appear in your gallery',
                        'Ajoutez des photos à votre galerie',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: _textHint),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _mediaTile(UserMediaModel media) {
    return GestureDetector(
      onTap: () => _openMediaViewer(media),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: media.fileUrl,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                color: _cs.surfaceContainerHighest,
                child: const Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
              errorWidget: (_, __, ___) => Container(
                color: _cs.surfaceContainerHighest,
                child: Icon(Icons.broken_image_rounded, color: _textHint),
              ),
            ),
            if (media.isProfilePicture)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: _cs.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: _cs.surface, width: 2),
                  ),
                  child: Icon(
                    Icons.account_circle_rounded,
                    color: _cs.onPrimary,
                    size: 12,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Info Tab
  // ============================================================
  Widget _buildInfoTab(Map<String, dynamic> p) {
    final rows = <_InfoRow>[];

    if ((p['phone'] ?? '').toString().isNotEmpty) {
      rows.add(
        _InfoRow(
          Icons.phone_rounded,
          AppStrings.t('الهاتف', 'Phone', 'Téléphone'),
          p['phone'].toString(),
        ),
      );
    }
    if ((p['email'] ?? '').toString().isNotEmpty) {
      rows.add(
        _InfoRow(
          Icons.email_rounded,
          AppStrings.t('البريد', 'Email', 'Email'),
          p['email'].toString(),
        ),
      );
    }
    if ((p['company_name'] ?? '').toString().isNotEmpty) {
      rows.add(
        _InfoRow(
          Icons.business_rounded,
          AppStrings.t('الشركة', 'Company', 'Entreprise'),
          p['company_name'].toString(),
        ),
      );
    }
    if ((p['workplace'] ?? '').toString().isNotEmpty) {
      rows.add(
        _InfoRow(
          Icons.work_rounded,
          AppStrings.t('مكان العمل', 'Workplace', 'Lieu de travail'),
          p['workplace'].toString(),
        ),
      );
    }
    if ((p['address'] ?? '').toString().isNotEmpty) {
      rows.add(
        _InfoRow(
          Icons.location_on_rounded,
          AppStrings.t('العنوان', 'Address', 'Adresse'),
          p['address'].toString(),
        ),
      );
    }

    if (rows.isEmpty && (p['bio'] ?? '').toString().isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            AppStrings.t(
              'لا توجد معلومات إضافية',
              'No additional information',
              'Aucune information supplémentaire',
            ),
            style: TextStyle(color: _textHint),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _cs.surfaceContainerHighest.withValues(
            alpha: _isDark ? .5 : 1,
          ),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: _cs.outlineVariant.withValues(alpha: .5)),
        ),
        child: Column(
          children: [
            ...rows.map(_infoTile),
            if ((p['bio'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 12),
              Divider(color: _cs.outlineVariant.withValues(alpha: .5)),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  AppStrings.t('نبذة', 'Bio', 'Bio'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: _textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  p['bio'].toString(),
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.6,
                    color: _textPrimary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoTile(_InfoRow row) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _cs.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(row.icon, color: _cs.primary, size: 16),
          ),
          const SizedBox(width: 10),
          Text(
            row.label,
            style: TextStyle(fontSize: 12, color: _textSecondary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              row.value,
              textAlign: TextAlign.left,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: _textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow {
  final IconData icon;
  final String label;
  final String value;
  _InfoRow(this.icon, this.label, this.value);
}
