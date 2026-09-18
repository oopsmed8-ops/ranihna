import 'package:flutter/material.dart';
import '../services/admin_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';

class AdminRepairScreen extends StatefulWidget {
  const AdminRepairScreen({super.key});

  @override
  State<AdminRepairScreen> createState() => _AdminRepairScreenState();
}

class _AdminRepairScreenState extends State<AdminRepairScreen> {
  List<Map<String, dynamic>> _requests = [];
  bool _loading = true;
  String? _error;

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
    final list = await AdminService.fetchRepairRequests();
    if (!mounted) return;
    setState(() {
      _requests = list;
      _loading = false;
    });
  }

  Future<void> _updateStatus(int id, String status) async {
    final res = await AdminService.updateRepairStatus(id, status);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res['message']?.toString() ?? 'تم')),
    );
    _load();
  }

  void _showStatusPicker(int id, String current) {
    const statuses = [
      {'key': 'pending', 'label': '⏳ قيد الانتظار'},
      {'key': 'confirmed', 'label': '✅ مؤكد'},
      {'key': 'processing', 'label': '🔧 قيد المعالجة'},
      {'key': 'completed', 'label': '🎉 مكتمل'},
      {'key': 'cancelled', 'label': '❌ ملغي'},
    ];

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
            const Text('تحديث الحالة', style: AppTextStyles.h3),
            const SizedBox(height: 8),
            ...statuses.map((s) => ListTile(
                  title: Text(s['label']!),
                  trailing: current == s['key']
                      ? const Icon(Icons.check, color: AppColors.success)
                      : null,
                  onTap: () {
                    Navigator.pop(context);
                    _updateStatus(id, s['key']!);
                  },
                )),
          ],
        ),
      ),
    );
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'pending': return AppColors.pending;
      case 'confirmed': return AppColors.confirmed;
      case 'processing': return AppColors.processing;
      case 'completed': return AppColors.delivered;
      case 'cancelled': return AppColors.cancelled;
      default: return AppColors.textHint;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('🔧 طلبات التصليح'),
        backgroundColor: AppColors.repair,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(onRefresh: _load, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) return const AppLoader();
    if (_error != null) {
      return ListView(children: [
        const SizedBox(height: 100),
        AppError(message: _error!, onRetry: _load),
      ]);
    }
    if (_requests.isEmpty) {
      return ListView(children: const [
        SizedBox(height: 100),
        AppEmpty(message: 'لا توجد طلبات تصليح'),
      ]);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _requests.length,
      itemBuilder: (_, i) {
        final r = _requests[i];
        final status = r['status'] ?? 'pending';
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('#${r['id']} — ${r['user_name'] ?? ''}',
                        style: AppTextStyles.title),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _statusColor(status).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(status,
                        style: TextStyle(
                            color: _statusColor(status),
                            fontWeight: FontWeight.w700,
                            fontSize: 11)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('📱 ${r['device_type'] ?? ''} — ${r['device_model'] ?? ''}',
                  style: AppTextStyles.caption),
              const SizedBox(height: 4),
              Text('📝 ${r['issue_description'] ?? ''}',
                  style: AppTextStyles.body),
              const SizedBox(height: 4),
              Text('📞 ${r['user_phone'] ?? ''}',
                  style: AppTextStyles.caption),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _showStatusPicker(r['id'], status),
                  icon: const Icon(Icons.edit_note),
                  label: const Text('تحديث الحالة'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.repair,
                    side: const BorderSide(color: AppColors.repair),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}