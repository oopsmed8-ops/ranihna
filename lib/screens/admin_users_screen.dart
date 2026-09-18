import 'package:flutter/material.dart';
import '../models/user_admin_model.dart';
import '../services/admin_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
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
  String _search = '';
  String _filter = 'all'; // all, admin, user, verified, disabled

  @override
  void initState() {
    super.initState();
    _load();
  }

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
    if (_search.isNotEmpty) {
      final q = _search.toLowerCase();
      list = list.where((u) =>
          u.name.toLowerCase().contains(q) ||
          u.phone.contains(q) ||
          u.companyName.toLowerCase().contains(q)).toList();
    }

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
    }

    _filtered = list;
  }

  Future<void> _toggle(UserAdminModel u) async {
    final res = await AdminService.toggleUser(u.id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? 'تم');
    _load();
  }

  Future<void> _verify(UserAdminModel u) async {
    final res = await AdminService.verifyUser(u.id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? 'تم');
    _load();
  }

  Future<void> _delete(UserAdminModel u) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: const Text('تأكيد الحذف'),
        content: Text('حذف "${u.name}" نهائياً؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final res = await AdminService.deleteUser(u.id);
    if (!mounted) return;
    _snack(res['message']?.toString() ?? 'تم');
    _load();
  }

  void _snack(String msg) {
    if (msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  Future<void> _openDetails(UserAdminModel u) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminUserDetailsScreen(user: u),
      ),
    );
    if (changed == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('👥 المستخدمون'),
        backgroundColor: AppColors.flexy,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Search + Filter
          Container(
            padding: const EdgeInsets.all(12),
            color: AppColors.surface,
            child: Column(
              children: [
                TextField(
                  onChanged: (v) => setState(() {
                    _search = v.trim();
                    _applyFilters();
                  }),
                  decoration: InputDecoration(
                    hintText: 'ابحث بالاسم، الهاتف، الشركة...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: AppColors.surfaceAlt,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChip('all', '📋 الكل', _all.length),
                      _filterChip('admin', '👑 مدراء',
                          _all.where((u) => u.isAdmin).length),
                      _filterChip('user', '👤 مستخدمون',
                          _all.where((u) => !u.isAdmin).length),
                      _filterChip('verified', '✓ موثّقون',
                          _all.where((u) => u.isVerified).length),
                      _filterChip('disabled', '🔴 معطّلون',
                          _all.where((u) => !u.isActive).length),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // List
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  Widget _filterChip(String key, String label, int count) {
    final selected = _filter == key;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: FilterChip(
        selected: selected,
        label: Text('$label ($count)'),
        onSelected: (_) => setState(() {
          _filter = key;
          _applyFilters();
        }),
        selectedColor: AppColors.flexy.withValues(alpha: 0.2),
        checkmarkColor: AppColors.flexy,
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: selected ? AppColors.flexy : AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _buildList() {
    if (_loading) return const AppLoader();
    if (_error != null) {
      return AppError(message: _error!, onRetry: _load);
    }
    if (_filtered.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(children: const [
          SizedBox(height: 100),
          AppEmpty(message: 'لا يوجد مستخدمون', icon: Icons.people_outline),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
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