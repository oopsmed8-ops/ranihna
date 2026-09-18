import 'package:flutter/material.dart';

class OnboardingModel {
  final String image;
  final String title;
  final String description;
  final Color accentColor;
  final IconData icon;

  const OnboardingModel({
    required this.image,
    required this.title,
    required this.description,
    required this.accentColor,
    required this.icon,
  });
}

final List<OnboardingModel> onboardingData = [
  const OnboardingModel(
    image: 'assets/images/bg_shopping.jpg',
    title: 'تسوّق أدواتك الإلكترونية',
    description:
        'كل ما تحتاجه من شواحن، هواتف، سماعات وإكسسوارات أصلية بأسعار منافسة، مع توصيل سريع إلى باب منزلك.',
    accentColor: Color(0xFF1E88E5),
    icon: Icons.shopping_bag_rounded,
  ),
  const OnboardingModel(
    image: 'assets/images/bg_repair.jpg',
    title: 'إصلاح أجهزتك باحترافية',
    description:
        'فريق صيانة متخصص يعيد الحياة إلى هاتفك أو حاسوبك بأحدث المعدات وقطع غيار موثوقة.',
    accentColor: Color(0xFF43A047),
    icon: Icons.build_circle_rounded,
  ),
  const OnboardingModel(
    image: 'assets/images/bg_recharge.jpg',
    title: 'اشحن رصيد هاتفك فوراً',
    description:
        'عبّئ رصيد جميع الشبكات في ثوانٍ، بأسعار واضحة وبدون رسوم خفية، في أي وقت ومن أي مكان.',
    accentColor: Color(0xFFF57C00),
    icon: Icons.phone_android_rounded,
  ),
  const OnboardingModel(
    image: 'assets/images/bg_delivery.jpg',
    title: 'توصيل سريع وموثوق',
    description:
        'اطلب أي شيء ونوصله إليك بأسرع وقت، مع تتبع مباشر للطلب حتى يصل إلى يديك بأمان.',
    accentColor: Color(0xFF8E24AA),
    icon: Icons.delivery_dining_rounded,
  ),
  const OnboardingModel(
    image: 'assets/images/bg_payment.jpg',
    title: 'دفع إلكتروني آمن',
    description:
        'ادفع فواتيرك وحوّل أموالك بكل سهولة وأمان عبر وسائل دفع متعددة ومشفّرة بالكامل.',
    accentColor: Color(0xFFD81B60),
    icon: Icons.account_balance_wallet_rounded,
  ),
];