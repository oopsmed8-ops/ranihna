import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import '../core/session_manager.dart';
import '../core/tracking_manager.dart';
import '../models/user_media_model.dart';
import '../services/profile_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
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
      if (profile == null) _error = 'تعذّر تحميل الملف الشخصي';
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
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            const Text('📷 إضافة صورة', style: AppTextStyles.h3),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded,
                  color: AppColors.primary),
              title: const Text('📷 الكاميرا'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUpload(fromCamera: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded,
                  color: AppColors.store),
              title: const Text('🖼️ معرض الصور'),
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
      _snack('✅ تم رفع الصورة');
      await _load();
    } else {
      _snack('❌ ${res['message'] ?? 'فشل الرفع'}', isError: true);
    }
  }

  // ============================================================
  // Media Actions
  // ============================================================
  Future<void> _setAsAvatar(UserMediaModel media) async {
    final confirmed = await _confirm(
      'تعيين كصورة شخصية',
      'هل تريد تعيين هذه الصورة كصورة ملفك الشخصي؟',
      confirmText: 'تعيين',
      confirmColor: AppColors.primary,
    );

    if (!confirmed) return;

    final res = await ProfileService.setAsAvatar(media.id);

    if (!mounted) return;

    if (res['success'] == true) {
      _snack('✅ تم تعيين الصورة');
      await _load();
    } else {
      _snack('❌ ${res['message'] ?? 'فشل'}', isError: true);
    }
  }

  Future<void> _deleteMedia(UserMediaModel media) async {
    final confirmed = await _confirm(
      'حذف الصورة',
      'هل أنت متأكد من حذف هذه الصورة؟\n\nلا يمكن التراجع.',
      confirmText: 'حذف',
      confirmColor: AppColors.error,
    );

    if (!confirmed) return;

    setState(() => _media.removeWhere((m) => m.id == media.id));

    final res = await ProfileService.deleteMedia(media.id);

    if (!mounted) return;

    if (res['success'] == true) {
      _snack('✅ تم حذف الصورة');
    } else {
      _snack('❌ ${res['message'] ?? 'فشل'}', isError: true);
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
                  label: 'صورة شخصية',
                  color: AppColors.primary,
                  onTap: () {
                    Navigator.pop(context);
                    _setAsAvatar(media);
                  },
                ),
                const SizedBox(width: 12),
                _dialogAction(
                  icon: Icons.delete_outline_rounded,
                  label: 'حذف',
                  color: AppColors.error,
                  onTap: () {
                    Navigator.pop(context);
                    _deleteMedia(media);
                  },
                ),
                const SizedBox(width: 12),
                _dialogAction(
                  icon: Icons.close_rounded,
                  label: 'إغلاق',
                  color: AppColors.textSecondary,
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
              Text(label,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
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
      MaterialPageRoute(
        builder: (_) => ProfileEditScreen(profile: _profile!),
      ),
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
      'تسجيل الخروج',
      'هل أنت متأكد من تسجيل الخروج؟',
      confirmText: 'خروج',
      confirmColor: AppColors.error,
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
    String confirmText = 'تأكيد',
    Color confirmColor = AppColors.primary,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: confirmColor),
            child: Text(confirmText,
                style: const TextStyle(fontWeight: FontWeight.w700)),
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
        backgroundColor: isError ? AppColors.error : null,
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: _loading
          ? const Scaffold(body: AppLoader())
          : _error != null
              ? Scaffold(
                  appBar: AppBar(
                    title: const Text('👤 الملف الشخصي'),
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  body: AppError(message: _error!, onRetry: _load),
                )
              : _buildContent(),
    );
  }

  Widget _buildContent() {
    final p = _profile!;
    final name = p['name']?.toString() ?? 'مستخدم';
    final isVerified = p['is_verified'] == true || p['is_verified'] == 1;
    final isAdmin = p['role'] == 'admin';

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          // === Header + Tabs (ثابت) ===
          _buildHeaderSection(p, name, isVerified, isAdmin),

          // === TabBar ===
          Container(
            color: AppColors.surface,
            child: TabBar(
              controller: _tabCtrl,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primary,
              indicatorWeight: 2.5,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
              tabs: [
                Tab(text: '📸 معرض الصور (${_media.length})'),
                const Tab(text: '📋 معلوماتي'),
              ],
            ),
          ),

          // === Tab Content (Expanded) ===
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                _buildGalleryTab(),
                _buildInfoTab(p),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Header Section (Avatar + Name + Stats + Quick Actions)
  // ============================================================
  Widget _buildHeaderSection(
    Map<String, dynamic> p,
    String name,
    bool isVerified,
    bool isAdmin,
  ) {
    return Container(
      color: AppColors.primary,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // === AppBar-like Row ===
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded,
                        color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Text(
                    '👤 الملف الشخصي',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.edit_rounded,
                        color: Colors.white),
                    tooltip: 'تعديل',
                    onPressed: _openEdit,
                  ),
                  IconButton(
                    icon: const Icon(Icons.logout_rounded,
                        color: Colors.white),
                    tooltip: 'خروج',
                    onPressed: _logout,
                  ),
                ],
              ),
            ),

            // === Avatar ===
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _buildAvatar(p, name, isVerified),
            ),
            const SizedBox(height: 12),

            // === Name ===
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
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (isAdmin) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.dashboard,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        '👑 مدير',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 4),

            // === Profession ===
            if ((p['profession'] ?? '').toString().isNotEmpty)
              Text(
                p['profession'].toString(),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
            const SizedBox(height: 16),

            // === Stats ===
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildStats(),
            ),
            const SizedBox(height: 16),

            // === Quick Actions ===
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildQuickActions(),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(
    Map<String, dynamic> p,
    String name,
    bool isVerified,
  ) {
    final avatarUrl = p['avatar_url']?.toString() ?? '';

    return Stack(
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
          ),
          child: ClipOval(
            child: avatarUrl.isEmpty
                ? Container(
                    color: Colors.white.withValues(alpha: 0.2),
                    alignment: Alignment.center,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                : CachedNetworkImage(
                    imageUrl: avatarUrl,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => Container(
                      color: Colors.white.withValues(alpha: 0.2),
                      alignment: Alignment.center,
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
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
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.verified_rounded,
                color: Color(0xFF1E88E5),
                size: 20,
              ),
            ),
          ),
        Positioned(
          bottom: 0,
          left: 0,
          child: GestureDetector(
            onTap: _showUploadOptions,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                color: Color(0xFF1E88E5),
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
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          Expanded(
            child: _statBox(
              icon: Icons.receipt_long_rounded,
              value: '—',
              label: 'طلباتي',
            ),
          ),
          _divider(),
          Expanded(
            child: _statBox(
              icon: Icons.favorite_rounded,
              value: '—',
              label: 'المفضلة',
            ),
          ),
          _divider(),
          Expanded(
            child: _statBox(
              icon: Icons.photo_library_rounded,
              value: '${_media.length}',
              label: 'صور',
            ),
          ),
          _divider(),
          Expanded(
            child: _statBox(
              icon: Icons.workspace_premium_rounded,
              value: _profile!['is_verified'] == 1 ||
                      _profile!['is_verified'] == true
                  ? 'موثّق'
                  : 'عادي',
              label: 'الحالة',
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
      color: Colors.white.withValues(alpha: 0.2),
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
        Icon(icon, color: Colors.white, size: 18),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.white.withValues(alpha: 0.8),
          ),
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
            label: 'طلباتي',
            onTap: _openOrders,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _quickButton(
            icon: Icons.favorite_rounded,
            label: 'المفضلة',
            onTap: _openWishlist,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _quickButton(
            icon: Icons.edit_rounded,
            label: 'تعديل',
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
      color: Colors.white.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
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
  // Gallery Tab
  // ============================================================
  Widget _buildGalleryTab() {
    return Container(
      color: AppColors.bg,
      child: Column(
        children: [
          // Upload button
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
                label: Text(_uploading ? 'جاري الرفع...' : 'إضافة صورة'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
            ),
          ),

          // Grid
          Expanded(
            child: _media.isEmpty
                ? _buildEmptyGallery()
                : GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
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
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.photo_library_outlined,
              size: 48,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '📸 لا توجد صور بعد',
            style: AppTextStyles.h3.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(
            'أضف صوراً لتظهر في معرضك',
            style: AppTextStyles.caption,
          ),
        ],
      ),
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
                color: AppColors.surfaceAlt,
                child: const Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
              errorWidget: (_, __, ___) => Container(
                color: AppColors.surfaceAlt,
                child: const Icon(Icons.broken_image_rounded,
                    color: AppColors.textHint),
              ),
            ),
            if (media.isProfilePicture)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.account_circle_rounded,
                    color: Colors.white,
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
      rows.add(_InfoRow(Icons.phone_rounded, 'الهاتف', p['phone'].toString()));
    }
    if ((p['email'] ?? '').toString().isNotEmpty) {
      rows.add(_InfoRow(Icons.email_rounded, 'البريد', p['email'].toString()));
    }
    if ((p['company_name'] ?? '').toString().isNotEmpty) {
      rows.add(_InfoRow(Icons.business_rounded, 'الشركة',
          p['company_name'].toString()));
    }
    if ((p['workplace'] ?? '').toString().isNotEmpty) {
      rows.add(_InfoRow(Icons.work_rounded, 'مكان العمل',
          p['workplace'].toString()));
    }
    if ((p['address'] ?? '').toString().isNotEmpty) {
      rows.add(_InfoRow(Icons.location_on_rounded, 'العنوان',
          p['address'].toString()));
    }

    return Container(
      color: AppColors.bg,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: rows.isEmpty && (p['bio'] ?? '').toString().isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    '📭 لا توجد معلومات إضافية',
                    style: TextStyle(color: AppColors.textHint),
                  ),
                ),
              )
            : Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  boxShadow: AppShadows.soft,
                ),
                child: Column(
                  children: [
                    ...rows.map(_infoTile),
                    if ((p['bio'] ?? '').toString().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text('📝 نبذة',
                            style: AppTextStyles.title
                                .copyWith(fontSize: 14)),
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          p['bio'].toString(),
                          style: AppTextStyles.body,
                        ),
                      ),
                    ],
                  ],
                ),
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
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(row.icon, color: AppColors.primary, size: 16),
          ),
          const SizedBox(width: 10),
          Text(row.label,
              style: AppTextStyles.caption.copyWith(fontSize: 12)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              row.value,
              textAlign: TextAlign.left,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.body.copyWith(fontSize: 13),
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