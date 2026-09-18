class RepairRequestModel {
  final int id;
  final int userId;
  final String userName;
  final String userPhone;
  final String deviceType;
  final String deviceModel;
  final String issueDescription;
  final String status; // pending | in_progress | completed | cancelled
  final String priority; // low | normal | high | urgent
  final String? assignedTo;
  final String? notes;
  final String createdAt;
  final String? updatedAt;

  RepairRequestModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userPhone,
    required this.deviceType,
    required this.deviceModel,
    required this.issueDescription,
    required this.status,
    this.priority = 'normal',
    this.assignedTo,
    this.notes,
    required this.createdAt,
    this.updatedAt,
  });

  // ============================================================
  // From JSON
  // ============================================================
  factory RepairRequestModel.fromJson(Map<String, dynamic> j) {
    return RepairRequestModel(
      id: _parseInt(j['id']) ?? 0,
      userId: _parseInt(j['user_id']) ?? 0,
      userName: j['user_name']?.toString() ?? '',
      userPhone: j['user_phone']?.toString() ?? '',
      deviceType: j['device_type']?.toString() ?? '',
      deviceModel: j['device_model']?.toString() ?? '',
      issueDescription: j['issue_description']?.toString() ?? '',
      status: j['status']?.toString() ?? 'pending',
      priority: j['priority']?.toString() ?? 'normal',
      assignedTo: j['assigned_to']?.toString(),
      notes: j['notes']?.toString(),
      createdAt: j['created_at']?.toString() ?? '',
      updatedAt: j['updated_at']?.toString(),
    );
  }

  // ============================================================
  // Copy With
  // ============================================================
  RepairRequestModel copyWith({
    int? id,
    int? userId,
    String? userName,
    String? userPhone,
    String? deviceType,
    String? deviceModel,
    String? issueDescription,
    String? status,
    String? priority,
    String? assignedTo,
    String? notes,
    String? createdAt,
    String? updatedAt,
  }) {
    return RepairRequestModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userPhone: userPhone ?? this.userPhone,
      deviceType: deviceType ?? this.deviceType,
      deviceModel: deviceModel ?? this.deviceModel,
      issueDescription: issueDescription ?? this.issueDescription,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      assignedTo: assignedTo ?? this.assignedTo,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // ============================================================
  // Helpers
  // ============================================================
  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  bool get isPending => status == 'pending';
  bool get isInProgress => status == 'in_progress';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';

  bool get canCancel => status != 'completed' && status != 'cancelled';

  String get statusLabel {
    switch (status) {
      case 'pending':
        return '⏳ قيد الانتظار';
      case 'in_progress':
        return '🔧 قيد المعالجة';
      case 'completed':
        return '✅ مكتمل';
      case 'cancelled':
        return '❌ ملغي';
      default:
        return status;
    }
  }

  String get priorityLabel {
    switch (priority) {
      case 'low':
        return '🟢 عادية';
      case 'normal':
        return '🔵 عادي';
      case 'high':
        return '🟠 عالية';
      case 'urgent':
        return '🔴 عاجل';
      default:
        return priority;
    }
  }

  String get deviceIcon {
    switch (deviceType.toLowerCase()) {
      case 'phone':
      case 'mobile':
        return '📱';
      case 'laptop':
      case 'computer':
        return '💻';
      case 'tablet':
        return '📱';
      default:
        return '🔧';
    }
  }

  /// للعرض في OrdersScreen كـ items JSON
  String toItemsJson() {
    return '[{"name":"$deviceIcon تصليح $deviceType","qty":1,"total":0,"issue":"$issueDescription","device_model":"$deviceModel"}]';
  }

  @override
  String toString() =>
      'RepairRequestModel(id: $id, device: $deviceType, status: $status)';
}