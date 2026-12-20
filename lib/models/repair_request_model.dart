// lib/models/repair_request_model.dart

import 'repair_service_model.dart';

class RepairRequestModel {
  final int id;
  final String orderCode;
  final int userId;
  final String userName;
  final String userPhone;

  final int? serviceId;
  final String? serviceName;

  final String deviceType;
  final String deviceModel;
  final String? extraDetails;

  final String issueDescription;
  final String status;
  final String priority;
  final String? assignedTo;
  final String? notes;
  final String createdAt;
  final String? updatedAt;

  final List<RepairMediaModel> media;

  RepairRequestModel({
    required this.id,
    this.orderCode = '',
    required this.userId,
    required this.userName,
    required this.userPhone,
    this.serviceId,
    this.serviceName,
    required this.deviceType,
    required this.deviceModel,
    this.extraDetails,
    required this.issueDescription,
    required this.status,
    this.priority = 'normal',
    this.assignedTo,
    this.notes,
    required this.createdAt,
    this.updatedAt,
    this.media = const [],
  });

  // ============================================================
  // From JSON
  // ============================================================
  factory RepairRequestModel.fromJson(Map<String, dynamic> j) {
    final rawMedia = (j['media'] as List?) ?? [];
    final media = rawMedia
        .map(
          (e) => RepairMediaModel.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();

    // ✅ v2.2 — order_code من مفاتيح متعددة
    final code =
        (j['order_code'] ??
                j['order_reference'] ??
                j['order_ref'] ??
                j['reference'] ??
                '')
            .toString()
            .trim();

    return RepairRequestModel(
      id: _parseInt(j['id']) ?? 0,
      orderCode: code,
      userId: _parseInt(j['user_id']) ?? 0,
      userName: j['user_name']?.toString() ?? '',
      userPhone: j['user_phone']?.toString() ?? '',
      serviceId: _parseInt(j['service_id']),
      serviceName: _nullIfEmpty(j['service_name']),
      deviceType: j['device_type']?.toString() ?? '',
      deviceModel: j['device_model']?.toString() ?? '',
      extraDetails: _nullIfEmpty(j['extra_details']),
      issueDescription: j['issue_description']?.toString() ?? '',
      status: j['status']?.toString() ?? 'pending',
      priority: j['priority']?.toString() ?? 'normal',
      assignedTo: _nullIfEmpty(j['assigned_to']),
      notes: _nullIfEmpty(j['notes']),
      createdAt: j['created_at']?.toString() ?? '',
      updatedAt: _nullIfEmpty(j['updated_at']),
      media: media,
    );
  }

  // ============================================================
  // copyWith
  // ============================================================
  RepairRequestModel copyWith({
    int? id,
    String? orderCode,
    int? userId,
    String? userName,
    String? userPhone,
    int? serviceId,
    String? serviceName,
    String? deviceType,
    String? deviceModel,
    String? extraDetails,
    String? issueDescription,
    String? status,
    String? priority,
    String? assignedTo,
    String? notes,
    String? createdAt,
    String? updatedAt,
    List<RepairMediaModel>? media,
  }) {
    return RepairRequestModel(
      id: id ?? this.id,
      orderCode: orderCode ?? this.orderCode,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userPhone: userPhone ?? this.userPhone,
      serviceId: serviceId ?? this.serviceId,
      serviceName: serviceName ?? this.serviceName,
      deviceType: deviceType ?? this.deviceType,
      deviceModel: deviceModel ?? this.deviceModel,
      extraDetails: extraDetails ?? this.extraDetails,
      issueDescription: issueDescription ?? this.issueDescription,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      assignedTo: assignedTo ?? this.assignedTo,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      media: media ?? this.media,
    );
  }

  // ============================================================
  // Helpers — parsing
  // ============================================================
  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static String? _nullIfEmpty(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  // ============================================================
  // Status
  // ============================================================

  /// ✅ v2.2 — مفتاح الحالة (للاستخدام مع الترجمة)
  String get statusKey => status;

  bool get isPending => status == 'pending';
  bool get isInProgress => status == 'in_progress';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';
  bool get canCancel => status != 'completed' && status != 'cancelled';

  /// ✅ v2.2 — نص عربي نظيف (بدون إيموجي)
  /// ⚠️ استخدم `AppStrings.orderStatus(statusKey)` للترجمة
  String get statusLabel {
    switch (status) {
      case 'pending':
        return 'قيد الانتظار';
      case 'in_progress':
        return 'قيد المعالجة';
      case 'completed':
        return 'مكتمل';
      case 'cancelled':
        return 'ملغي';
      default:
        return status;
    }
  }

  // ============================================================
  // Priority
  // ============================================================

  /// ✅ v2.2 — مفتاح الأولوية (للاستخدام مع الترجمة)
  String get priorityKey => priority;

  /// ✅ v2.2 — نص عربي نظيف (بدون إيموجي)
  /// ⚠️ استخدم `AppStrings.repairPriority(priorityKey)` للترجمة
  String get priorityLabel {
    switch (priority) {
      case 'low':
        return 'منخفضة';
      case 'normal':
        return 'عادية';
      case 'high':
        return 'عالية';
      case 'urgent':
        return 'عاجلة';
      default:
        return priority;
    }
  }

  // ============================================================
  // Order Reference
  // ============================================================

  /// ✅ v2.2 — مرجع الطلب للعرض (order_code أو #id)
  String get displayReference => orderCode.isNotEmpty ? orderCode : '#$id';

  bool get hasOrderCode => orderCode.isNotEmpty;

  // ============================================================
  // Device Icon (based on type)
  // ============================================================
  String get deviceIcon {
    final t = deviceType.toLowerCase();
    if (t.contains('هاتف') || t.contains('phone') || t.contains('mobile')) {
      return '📱';
    }
    if (t.contains('حاسوب') || t.contains('laptop') || t.contains('computer')) {
      return '💻';
    }
    if (t.contains('تابلت') || t.contains('tablet')) {
      return '📱';
    }
    if (t.contains('ساعة') || t.contains('watch')) {
      return '⌚';
    }
    if (t.contains('سماعة') || t.contains('headphone')) {
      return '🎧';
    }
    return '🔧';
  }

  // ============================================================
  // Media Counts
  // ============================================================
  int get imagesCount => media.where((m) => m.isImage).length;
  int get videosCount => media.where((m) => m.isVideo).length;
  int get audiosCount => media.where((m) => m.isAudio).length;
  int get filesCount => media.where((m) => m.isFile).length;
  bool get hasMedia => media.isNotEmpty;

  // ============================================================
  // Items JSON (legacy)
  // ============================================================
  String toItemsJson() {
    final serviceLabel = serviceName?.isNotEmpty == true
        ? serviceName!
        : 'تصليح';
    return '[{'
        '"name":"$deviceIcon $serviceLabel",'
        '"qty":1,'
        '"total":0,'
        '"device_type":"$deviceType",'
        '"device_model":"$deviceModel",'
        '"issue":"${_escape(issueDescription)}"'
        '}]';
  }

  static String _escape(String s) =>
      s.replaceAll('"', r'\"').replaceAll('\n', r'\n');

  @override
  String toString() =>
      'RepairRequestModel(id: $id, code: $orderCode, status: $status)';
}
