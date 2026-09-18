import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

// ============================================================
// نوع التوصيل
// ============================================================
enum DeliveryType {
  express,  // سريع (خلال ساعة)
  normal,   // عادي (خلال يوم)
  scheduled, // مجدول (تاريخ محدد)
}

extension DeliveryTypeExt on DeliveryType {
  String get key {
    switch (this) {
      case DeliveryType.express: return 'express';
      case DeliveryType.normal: return 'normal';
      case DeliveryType.scheduled: return 'scheduled';
    }
  }

  String get label {
    switch (this) {
      case DeliveryType.express: return 'توصيل سريع';
      case DeliveryType.normal: return 'توصيل عادي';
      case DeliveryType.scheduled: return 'توصيل مجدول';
    }
  }

  String get description {
    switch (this) {
      case DeliveryType.express: return 'خلال 60 دقيقة';
      case DeliveryType.normal: return 'خلال 24 ساعة';
      case DeliveryType.scheduled: return 'في وقت تحدده';
    }
  }

  String get icon {
    switch (this) {
      case DeliveryType.express: return '⚡';
      case DeliveryType.normal: return '🚚';
      case DeliveryType.scheduled: return '📅';
    }
  }

  double get price {
    switch (this) {
      case DeliveryType.express: return 300;
      case DeliveryType.normal: return 150;
      case DeliveryType.scheduled: return 200;
    }
  }

  Color get color {
    switch (this) {
      case DeliveryType.express: return const Color(0xFFE53935);
      case DeliveryType.normal: return const Color(0xFF26A69A);
      case DeliveryType.scheduled: return const Color(0xFF7E57C2);
    }
  }
}

// ============================================================
// حجم الطرد
// ============================================================
enum PackageSize {
  small,   // صغير
  medium,  // متوسط
  large,   // كبير
}

extension PackageSizeExt on PackageSize {
  String get label {
    switch (this) {
      case PackageSize.small: return 'صغير';
      case PackageSize.medium: return 'متوسط';
      case PackageSize.large: return 'كبير';
    }
  }

  String get description {
    switch (this) {
      case PackageSize.small: return 'حتى 5 كغ';
      case PackageSize.medium: return '5 - 20 كغ';
      case PackageSize.large: return 'أكثر من 20 كغ';
    }
  }

  String get icon {
    switch (this) {
      case PackageSize.small: return '📦';
      case PackageSize.medium: return '📫';
      case PackageSize.large: return '🏋️';
    }
  }

  double get extraCost {
    switch (this) {
      case PackageSize.small: return 0;
      case PackageSize.medium: return 100;
      case PackageSize.large: return 250;
    }
  }
}

// ============================================================
// نموذج طلب التوصيل
// ============================================================
class DeliveryOrderData {
  final DeliveryType type;
  final PackageSize size;
  final String fromAddress;
  final String toAddress;
  final String recipientName;
  final String recipientPhone;
  final String notes;

  DeliveryOrderData({
    required this.type,
    required this.size,
    required this.fromAddress,
    required this.toAddress,
    required this.recipientName,
    required this.recipientPhone,
    this.notes = '',
  });

  double get basePrice => type.price;
  double get sizeExtra => size.extraCost;
  double get totalPrice => basePrice + sizeExtra;

  String toItemsJson() {
    return '[{'
        '"name":"توصيل - ${type.label}",'
        '"qty":1,'
        '"total":${totalPrice.toStringAsFixed(2)},'
        '"delivery_type":"${type.key}",'
        '"package_size":"${size.name}",'
        '"from":"$fromAddress",'
        '"to":"$toAddress",'
        '"recipient":"$recipientName",'
        '"recipient_phone":"$recipientPhone"'
        '}]';
  }

  String get summary => '${type.label} • ${size.label}';
}