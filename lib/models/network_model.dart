import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

// ============================================================
// الشبكات المدعومة
// ============================================================
enum NetworkType {
  djezzy,
  mobilis,
  ooredoo,
}

class NetworkInfo {
  final NetworkType type;
  final String key;
  final String name;
  final String nameAr;
  final String logo; // emoji placeholder
  final Color color;
  final Color colorDark;

  const NetworkInfo({
    required this.type,
    required this.key,
    required this.name,
    required this.nameAr,
    required this.logo,
    required this.color,
    required this.colorDark,
  });
}

// ============================================================
// القائمة الكاملة للشبكات
// ============================================================
const List<NetworkInfo> kNetworks = [
  NetworkInfo(
    type: NetworkType.djezzy,
    key: 'djezzy',
    name: 'Djezzy',
    nameAr: 'جيزي',
    logo: '🔴',
    color: Color(0xFFE53935),
    colorDark: Color(0xFFB71C1C),
  ),
  NetworkInfo(
    type: NetworkType.mobilis,
    key: 'mobilis',
    name: 'Mobilis',
    nameAr: 'موبيليس',
    logo: '🟢',
    color: Color(0xFF43A047),
    colorDark: Color(0xFF1B5E20),
  ),
  NetworkInfo(
    type: NetworkType.ooredoo,
    key: 'ooredoo',
    name: 'Ooredoo',
    nameAr: 'أوريدو',
    logo: '🔵',
    color: Color(0xFF1E88E5),
    colorDark: Color(0xFF0D47A1),
  ),
];

NetworkInfo? networkByKey(String? key) {
  if (key == null || key.isEmpty) return null;
  try {
    return kNetworks.firstWhere((n) => n.key == key);
  } catch (_) {
    return null;
  }
}

// ============================================================
// نوع العملية
// ============================================================
enum FlexyOperationType {
  recharge, // شحن رصيد
  bill,     // دفع فاتورة
}

extension FlexyOperationTypeExt on FlexyOperationType {
  String get key {
    switch (this) {
      case FlexyOperationType.recharge:
        return 'recharge';
      case FlexyOperationType.bill:
        return 'bill';
    }
  }

  String get label {
    switch (this) {
      case FlexyOperationType.recharge:
        return 'شحن رصيد';
      case FlexyOperationType.bill:
        return 'دفع فاتورة';
    }
  }

  String get icon {
    switch (this) {
      case FlexyOperationType.recharge:
        return '💰';
      case FlexyOperationType.bill:
        return '📄';
    }
  }
}

// ============================================================
// المبالغ الجاهزة
// ============================================================
const List<int> kFlexyPresetAmounts = [100, 200, 500, 1000, 2000];

// ============================================================
// العمولة
// ============================================================
const double kFlexyCommissionRate = 0.05; // 5%
const int kFlexyMinAmount = 50;
const int kFlexyMaxAmount = 10000;

// ============================================================
// نموذج طلب فليكسي (للعرض)
// ============================================================
class FlexyOrderData {
  final NetworkType network;
  final FlexyOperationType operationType;
  final String phone;
  final int amount;
  final int commission;
  final int total;
  final bool isOtherNumber;

  const FlexyOrderData({
    required this.network,
    required this.operationType,
    required this.phone,
    required this.amount,
    required this.commission,
    required this.total,
    this.isOtherNumber = false,
  });

  // ✅ إنشاء من بيانات أساسية
  factory FlexyOrderData.compute({
    required NetworkType network,
    required FlexyOperationType operationType,
    required String phone,
    required int amount,
    required bool isOtherNumber,
    bool withCommission = true,
  }) {
    final commission = withCommission
        ? (amount * kFlexyCommissionRate).round()
        : 0;
    return FlexyOrderData(
      network: network,
      operationType: operationType,
      phone: phone,
      amount: amount,
      commission: commission,
      total: amount + commission,
      isOtherNumber: isOtherNumber,
    );
  }

  NetworkInfo get networkInfo =>
      kNetworks.firstWhere((n) => n.type == network);

  // ✅ تحويل إلى items JSON (للطلب)
  String toItemsJson() {
    return '[{"name":"${networkInfo.name} ${operationType.label}","qty":1,"total":$total,"phone":"$phone","amount":$amount,"commission":$commission}]';
  }

  // ✅ العنوان للطلب
  String get title =>
      '${networkInfo.nameAr} — ${operationType.label}';
}