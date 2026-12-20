# تحديثات منع الـ Overflow والأمان
- بطاقة منتج الأدمن: صورة مرنة + معلومات بحجمها الطبيعي.
- post_card: أزرار/إحصائيات تتقلص تلقائياً (FittedBox/Flexible).
- widgets/common/safe_row.dart: بديل Row آمن للفيض (يعمل داخل Dialog/Intrinsic).
- شبكات بارتفاع ثابت بدل childAspectRatio (الرئيسية، الأدمن، مرفقات الدردشة).
- main.dart: حد لتكبير خط النظام 0.85–1.25.
- أمان: مقارنة أصل الخادم في api_client، تحقق https لرابط الخادم البعيد، allowBackup=false، دعم key.properties للتوقيع.
