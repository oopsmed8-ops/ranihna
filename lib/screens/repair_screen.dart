import 'package:flutter/material.dart';
import '../core/tracking_manager.dart';
import '../models/repair_service_model.dart';
import '../services/repair_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/repair/repair_service_card.dart';
import '../widgets/repair/request_dialog.dart';
import '../widgets/repair/service_details_sheet.dart';

class RepairScreen extends StatefulWidget {
  const RepairScreen({super.key});

  @override
  State<RepairScreen> createState() => _RepairScreenState();
}

class _RepairScreenState extends State<RepairScreen> {
  List<RepairServiceModel> _services = [];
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

    final services = await RepairService.fetchServices();

    if (!mounted) return;
    setState(() {
      _services = services;
      _loading = false;
      if (services.isEmpty) _error = null;
    });

    TrackingManager.trackScreen('RepairScreen');
  }

  void _openDetails(RepairServiceModel service) {
    TrackingManager.trackClick(
        'repair_service_${service.id}', service.name, 'RepairScreen');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ServiceDetailsSheet(
        service: service,
        onRequest: () {
          Navigator.pop(context);
          _openRequestDialog(service.category);
        },
      ),
    );
  }

  Future<void> _openRequestDialog([String? deviceType]) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RepairRequestDialog(
        initialDeviceType: deviceType ?? '',
      ),
    );

    if (result == true) {
      // يمكن تحديث الشاشة لاحقاً
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('🔧 التصليح'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _buildBody(),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          TrackingManager.trackClick(
              'fab_request_repair', 'طلب تصليح', 'RepairScreen');
          _openRequestDialog();
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('طلب جديد',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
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

    if (_services.isEmpty) {
      return ListView(children: const [
        SizedBox(height: 100),
        AppEmpty(
          message: 'لا توجد خدمات تصليح متاحة حالياً',
          icon: Icons.build_outlined,
        ),
      ]);
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemCount: _services.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4ECDC4), Color(0xFF2AA89F)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.build_circle,
                      color: Colors.white, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('تصليح احترافي',
                            style: AppTextStyles.h3
                                .copyWith(color: Colors.white)),
                        Text(
                          'اختر الخدمة التي تحتاجها وسنتواصل معك',
                          style: AppTextStyles.caption
                              .copyWith(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final service = _services[i - 1];
        return RepairServiceCard(
          service: service,
          onTap: () => _openDetails(service),
        );
      },
    );
  }
}