import 'package:flutter/material.dart';
import '../../core/session_manager.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../services/repair_service.dart';
import '../common/app_text_field.dart';

class RepairRequestDialog extends StatefulWidget {
  final String initialDeviceType;
  const RepairRequestDialog({super.key, this.initialDeviceType = ''});

  @override
  State<RepairRequestDialog> createState() => _RepairRequestDialogState();
}

class _RepairRequestDialogState extends State<RepairRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _model = TextEditingController();
  final _issue = TextEditingController();
  final _phone = TextEditingController();

  String? _deviceType;
  bool _loading = false;

  static const _deviceTypes = [
    'هاتف', 'حاسوب', 'جهاز لوحي', 'إكسسوار', 'أخرى'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialDeviceType.isNotEmpty &&
        _deviceTypes.contains(widget.initialDeviceType)) {
      _deviceType = widget.initialDeviceType;
    }
    _loadPhone();
  }

  Future<void> _loadPhone() async {
    final u = await SessionManager.getUser();
    if (u != null && mounted) {
      _phone.text = u['phone'] ?? '';
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_deviceType == null) {
      _snack('⚠️ اختر نوع الجهاز');
      return;
    }

    setState(() => _loading = true);

    final u = await SessionManager.getUser();
    if (u == null) {
      setState(() => _loading = false);
      return;
    }

    final res = await RepairService.submitRequest(
      userId: u['id'],
      userName: u['name'],
      userPhone: _phone.text.trim(),
      deviceType: _deviceType!,
      deviceModel: _model.text.trim(),
      issueDescription: _issue.text.trim(),
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (res['success'] == true) {
      Navigator.pop(context, true);
      _snack('✅ تم إرسال طلبك بنجاح');
    } else {
      _snack('❌ ${res['message'] ?? 'فشل الإرسال'}');
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  @override
  void dispose() {
    _model.dispose();
    _issue.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('📝 طلب تصليح جديد', style: AppTextStyles.h3),
              const SizedBox(height: 16),

              // Device Type
              DropdownButtonFormField<String>(
                value: _deviceType,
                decoration: const InputDecoration(
                  labelText: '📱 نوع الجهاز',
                  prefixIcon: Icon(Icons.phone_android),
                ),
                items: _deviceTypes
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) => setState(() => _deviceType = v),
              ),
              const SizedBox(height: 12),

              AppTextField(
                controller: _model,
                label: '📟 الموديل (اختياري)',
                icon: Icons.memory,
              ),
              const SizedBox(height: 12),

              AppTextField(
                controller: _issue,
                label: '📝 وصف المشكلة',
                icon: Icons.description_outlined,
                maxLines: 3,
                validator: (v) =>
                    (v == null || v.trim().length < 5)
                        ? 'اكتب وصفاً موجزاً'
                        : null,
              ),
              const SizedBox(height: 12),

              AppTextField(
                controller: _phone,
                label: '📞 رقم الهاتف',
                icon: Icons.phone,
                keyboardType: TextInputType.phone,
                validator: (v) =>
                    (v == null || v.trim().length < 9)
                        ? 'رقم غير صالح'
                        : null,
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _loading
                          ? null
                          : () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      child: const Text('إلغاء',
                          style: TextStyle(color: AppColors.textSecondary)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: AppColors.primary,
                      ),
                      child: _loading
                          ? const SizedBox(
                              width: 20, height: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2.4))
                          : const Text('إرسال',
                              style: TextStyle(fontWeight: FontWeight.w700)),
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