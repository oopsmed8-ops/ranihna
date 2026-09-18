import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

// ============================================================
// خطة التقسيط
// ============================================================
class InstallmentPlan {
  final int months;
  final String label;
  final String labelAr;
  final double interestRate;
  final String badge;

  const InstallmentPlan({
    required this.months,
    required this.label,
    required this.labelAr,
    required this.interestRate,
    this.badge = '',
  });
}

const List<InstallmentPlan> kInstallmentPlans = [
  InstallmentPlan(
    months: 3,
    label: '3 months',
    labelAr: '3 أشهر',
    interestRate: 0.0,
    badge: 'بدون فوائد',
  ),
  InstallmentPlan(
    months: 6,
    label: '6 months',
    labelAr: '6 أشهر',
    interestRate: 0.05,
    badge: 'الأكثر شيوعاً',
  ),
  InstallmentPlan(
    months: 12,
    label: '12 months',
    labelAr: '12 شهر',
    interestRate: 0.10,
  ),
];

// ============================================================
// حسابات التقسيط
// ============================================================
class InstallmentData {
  final double productPrice;
  final InstallmentPlan plan;
  final double downPayment;
  final double totalWithInterest;
  final double remainingAmount;
  final double monthlyPayment;

  InstallmentData({
    required this.productPrice,
    required this.plan,
    required this.downPayment,
    required this.totalWithInterest,
    required this.remainingAmount,
    required this.monthlyPayment,
  });

  factory InstallmentData.compute({
    required double productPrice,
    required InstallmentPlan plan,
    double downPayment = 0,
  }) {
    final totalWithInterest = productPrice * (1 + plan.interestRate);
    final remaining = totalWithInterest - downPayment;
    final monthly = remaining > 0 ? remaining / plan.months : 0.0;

    return InstallmentData(
      productPrice: productPrice,
      plan: plan,
      downPayment: downPayment,
      totalWithInterest: totalWithInterest,
      remainingAmount: remaining,
      monthlyPayment: monthly,
    );
  }

  double get interestAmount => totalWithInterest - productPrice;

  bool get isValid => productPrice > 0 && downPayment >= 0 && downPayment < productPrice;

  String toItemsJson() {
    return '[{'
        '"name":"تقسيط - ${plan.labelAr}",'
        '"qty":1,'
        '"total":${totalWithInterest.toStringAsFixed(2)},'
        '"product_price":${productPrice.toStringAsFixed(2)},'
        '"down_payment":${downPayment.toStringAsFixed(2)},'
        '"months":${plan.months},'
        '"monthly_payment":${monthlyPayment.toStringAsFixed(2)},'
        '"interest_rate":${plan.interestRate}'
        '}]';
  }

  String get summary =>
      '${plan.labelAr} • ${monthlyPayment.toStringAsFixed(0)} DA/شهر';
}