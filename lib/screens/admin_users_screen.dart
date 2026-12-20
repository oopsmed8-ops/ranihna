import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import '../core/app_locale.dart';
import '../models/user_admin_model.dart';
import '../services/admin_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../widgets/admin/user_card.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import 'admin_user_details_screen.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  List<UserAdminModel> _all = [];
  List<UserAdminModel> _filtered = [];
  bool _loading = true;
  String? _error;

  final _searchCtrl = TextEditingController();
  String _search = '';
  String _filter = 'all';
  String _accountFilter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  // ============================================================
  // Load
  // ============================================================
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final raw = await AdminService.fetchUsers();
    if (!mounted) return;

    final list = raw.map((e) => UserAdminModel.fromJson(e)).toList();
    setState(() {
      _all = list;
      _loading = false;
      _applyFilters();
    });
  }

  void _applyFilters() {
    var list = _all;

    // نص البحث
    if (_search.isNotEmpty) {
      final q = _search.toLowerCase();
      list = list.where((u) {
        return u.name.toLowerCase().contains(q) ||
            u.phone.contains(q) ||
            (u.email ?? '').toLowerCase().contains(q) ||
            u.companyName.toLowerCase().contains(q);
      }).toList();
    }

    // فلتر الحالة
    switch (_filter) {
      case 'admin':
        list = list.where((u) => u.isAdmin).toList();
        break;
      case 'user':
        list = list.where((u) => !u.isAdmin).toList();
        break;
      case 'verified':
        list = list.where((u) => u.isVerified).toList();
        break;
      case 'disabled':
        list = list.where((u) => !u.isActive).toList();
        break;
      case 'active':
        list = list.where((u) => u.isActive).toList();
        break;
    }

    // فلتر نوع الحساب
    if (_accountFilter != 'all') {
      list = list
          .where((u) => (u.accountType ?? '') == _accountFilter)
          .toList();
    }

    setState(() => _filtered = list);
  }

  // ============================================================
  // Actions
  // ============================================================
  Future<void> _toggle(UserAdminModel u) async {
    final res = await AdminService.toggleUser(u.id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    _load();
  }

  Future<void> _verify(UserAdminModel u) async {
    final res = await AdminService.verifyUser(u.id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    _load();
  }

  Future<void> _delete(UserAdminModel u) async {
    final cs = _cs;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(
          AppStrings.t('حذف المستخدم', 'Delete user', 'Supprimer'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          AppStrings.t(
            'هل تريد حذف "${u.name}" نهائياً؟',
            'Delete "${u.name}" permanently?',
            'Supprimer "${u.name}" définitivement ?',
          ),
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.t('تراجع', 'Cancel', 'Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: cs.error),
            child: Text(
              AppStrings.t('حذف', 'Delete', 'Supprimer'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final res = await AdminService.deleteUser(u.id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? '');
    _load();
  }

  Future<void> _openDetails(UserAdminModel u) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AdminUserDetailsScreen(user: u)),
    );
    if (changed == true) _load();
  }

  void _snack(String msg) {
    if (!mounted || msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  // ============================================================
  // Stats
  // ============================================================
  int get _adminCount => _all.where((u) => u.isAdmin).length;
  int get _verifiedCount => _all.where((u) => u.isVerified).length;
  int get _disabledCount => _all.where((u) => !u.isActive).length;

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cs = _cs;

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: cs.surface,
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(AppStrings.t('المستخدمون', 'Users', 'Utilisateurs')),
          backgroundColor: cs.surface,
          foregroundColor: cs.onSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: cs.onSurface),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: cs.outlineVariant.withValues(alpha: .4),
            ),
          ),
          actions: [
            IconButton(
              tooltip: AppStrings.t('تحديث', 'Refresh', 'Actualiser'),
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              _buildStatsHeader(),
              _buildSearchBar(),
              _buildFilterChips(),
              _buildAccountTypeChips(),
              Expanded(child: _buildList()),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Stats Header
  // ============================================================
  Widget _buildStatsHeader() {
    final cs = _cs;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      color: cs.surface,
      child: Row(
        children: [
          _statBox(
            label: AppStrings.t('الكل', 'Total', 'Total'),
            value: '${_all.length}',
            icon: Icons.people_rounded,
            color: cs.primary,
          ),
          const SizedBox(width: 8),
          _statBox(
            label: AppStrings.t('مدراء', 'Admins', 'Admins'),
            value: '$_adminCount',
            icon: Icons.shield_rounded,
            color: _isDark ? const Color(0xFFFFB74D) : const Color(0xFFF57C00),
          ),
          const SizedBox(width: 8),
          _statBox(
            label: AppStrings.t('موثّقون', 'Verified', 'Vérifiés'),
            value: '$_verifiedCount',
            icon: Icons.verified_rounded,
            color: cs.primary,
          ),
          const SizedBox(width: 8),
          _statBox(
            label: AppStrings.t('معطّلون', 'Disabled', 'Désactivés'),
            value: '$_disabledCount',
            icon: Icons.block_rounded,
            color: cs.error,
          ),
        ],
      ),
    );
  }

  Widget _statBox({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    final cs = _cs;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: .2)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Search Bar
  // ============================================================
  Widget _buildSearchBar() {
    final cs = _cs;
    return Container(
      color: cs.surface,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) {
          _search = v.trim();
          _applyFilters();
        },
        decoration: InputDecoration(
          hintText: AppStrings.t(
            'ابحث بالاسم، الهاتف، البريد، الشركة',
            'Search by name, phone, email, company',
            'Rechercher par nom, tél, email, entreprise',
          ),
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _searchCtrl.text.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    _searchCtrl.clear();
                    _search = '';
                    _applyFilters();
                  },
                  icon: const Icon(Icons.clear_rounded),
                )
              : null,
          filled: true,
          fillColor: cs.surfaceContainerHighest,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Filter Chips
  // ============================================================
  Widget _buildFilterChips() {
    final cs = _cs;
    final filters = [
      {
        'key': 'all',
        'label': AppStrings.t('الكل', 'All', 'Tous'),
        'count': _all.length,
      },
      {
        'key': 'admin',
        'label': AppStrings.t('مدراء', 'Admins', 'Admins'),
        'count': _adminCount,
      },
      {
        'key': 'verified',
        'label': AppStrings.t('موثّقون', 'Verified', 'Vérifiés'),
        'count': _verifiedCount,
      },
      {
        'key': 'disabled',
        'label': AppStrings.t('معطّلون', 'Disabled', 'Désactivés'),
        'count': _disabledCount,
      },
    ];

    return Container(
      color: cs.surface,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: filters.map((f) {
            final key = f['key'] as String;
            final selected = _filter == key;
            return Padding(
              padding: const EdgeInsets.only(left: 6),
              child: ChoiceChip(
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: Text(
                      f['label'] as String, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected ? cs.primary : cs.onSurface,
                      ),
                    )),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? cs.primary.withValues(alpha: .20)
                            : cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${f['count']}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: selected ? cs.primary : cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                selected: selected,
                onSelected: (_) {
                  _filter = key;
                  _applyFilters();
                },
                selectedColor: cs.primary.withValues(alpha: .12),
                backgroundColor: cs.surfaceContainerHighest,
                showCheckmark: false,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                side: BorderSide(
                  color: selected
                      ? cs.primary.withValues(alpha: .4)
                      : cs.outlineVariant,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ============================================================
  // Account Type Chips
  // ============================================================
  Widget _buildAccountTypeChips() {
    final cs = _cs;
    final types = [
      {'key': 'all', 'label': AppStrings.t('كل الأنواع', 'All types', 'Tous')},
      {'key': 'employee', 'label': AppStrings.t('موظف', 'Employee', 'Employé')},
      {'key': 'student', 'label': AppStrings.t('طالب', 'Student', 'Étudiant')},
      {
        'key': 'freelancer',
        'label': AppStrings.t('عامل حر', 'Freelancer', 'Indép.'),
      },
      {'key': 'other', 'label': AppStrings.t('أخرى', 'Other', 'Autre')},
    ];

    return Container(
      color: cs.surface,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: types.map((t) {
            final key = t['key'] as String;
            final selected = _accountFilter == key;
            return Padding(
              padding: const EdgeInsets.only(left: 6),
              child: FilterChip(
                label: Text(
                  t['label'] as String,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: selected ? cs.tertiary : cs.onSurfaceVariant,
                  ),
                ),
                selected: selected,
                onSelected: (_) {
                  _accountFilter = key;
                  _applyFilters();
                },
                selectedColor: cs.tertiary.withValues(alpha: .12),
                backgroundColor: cs.surfaceContainerHighest,
                showCheckmark: false,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                side: BorderSide(
                  color: selected
                      ? cs.tertiary.withValues(alpha: .4)
                      : cs.outlineVariant,
                ),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ============================================================
  // List
  // ============================================================
  Widget _buildList() {
    final cs = _cs;

    if (_loading) return const AppLoader();

    if (_error != null) {
      return AppError(message: _error!, onRetry: _load);
    }

    if (_filtered.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: [
            const SizedBox(height: 100),
            AppEmpty(
              message: _search.isNotEmpty
                  ? AppStrings.t(
                      'لا توجد نتائج مطابقة',
                      'No matching results',
                      'Aucun résultat',
                    )
                  : AppStrings.t(
                      'لا يوجد مستخدمون',
                      'No users',
                      'Aucun utilisateur',
                    ),
              icon: Icons.people_outline_rounded,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        itemCount: _filtered.length,
        itemBuilder: (_, i) {
          final u = _filtered[i];
          return UserCard(
            user: u,
            onTap: () => _openDetails(u),
            onToggle: () => _toggle(u),
            onVerify: () => _verify(u),
            onDelete: u.id == 1 ? () {} : () => _delete(u),
          );
        },
      ),
    );
  }
}
