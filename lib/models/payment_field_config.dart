/// إعدادات الحقول الديناميكية للدفع الإلكتروني
/// كل هدف (Purpose) له حقول خاصة يعرّفها هذا الملف

enum PaymentFieldType {
  text,
  number,
  dropdown,
  autocomplete,   // للمنتجات — مع debounce
  textarea,
  orderRef,       // ✅ قائمة منسدلة من طلبات المستخدم
}

class PaymentFieldConfig {
  final String key;
  final String label;
  final PaymentFieldType type;
  final bool required;
  final String? hint;
  final List<String>? options;         // للـ dropdown الثابت
  final String? autocompleteEndpoint;  // للمنتجات
  final String? orderTypeFilter;       // للـ orderRef — 'delivery' / 'repair'
  final int? min;
  final int? max;
  final String? initialValue;          // ✅ تعبئة تلقائية

  const PaymentFieldConfig({
    required this.key,
    required this.label,
    required this.type,
    this.required = false,
    this.hint,
    this.options,
    this.autocompleteEndpoint,
    this.orderTypeFilter,
    this.min,
    this.max,
    this.initialValue,
  });
}

class PaymentPurposeConfig {
  final String key;
  final String label;
  final String icon;
  final List<PaymentFieldConfig> fields;
  final bool autoFillAmount;  // ✅ هل يتعبأ المبلغ تلقائياً؟

  const PaymentPurposeConfig({
    required this.key,
    required this.label,
    required this.icon,
    required this.fields,
    this.autoFillAmount = false,
  });
}

// ═══════════════════════════════════════════════════════════════
// ✅ الخريطة الكاملة — إضافة هدف جديد = إضافة entry فقط
// ═══════════════════════════════════════════════════════════════

const Map<String, PaymentPurposeConfig> kPaymentPurposes = {
  // ─────────── ① شراء من متجر ───────────
  'store': PaymentPurposeConfig(
    key: 'store',
    label: 'شراء من متجر',
    icon: '🛒',
    autoFillAmount: true,
    fields: [
      PaymentFieldConfig(
        key: 'product_name',
        label: 'المنتج',
        type: PaymentFieldType.autocomplete,
        required: true,
        hint: 'اكتب اسم المنتج...',
        autocompleteEndpoint: '/api/products?search=',
      ),
      PaymentFieldConfig(
        key: 'product_id',
        label: 'product_id',
        type: PaymentFieldType.text, // مخفي — نحفظه داخلياً
      ),
      PaymentFieldConfig(
        key: 'unit_price',
        label: 'unit_price',
        type: PaymentFieldType.text, // مخفي
      ),
      PaymentFieldConfig(
        key: 'quantity',
        label: 'الكمية',
        type: PaymentFieldType.number,
        min: 1,
        max: 999,
        initialValue: '1',
      ),
      PaymentFieldConfig(
        key: 'store_name',
        label: 'اسم المتجر (اختياري)',
        type: PaymentFieldType.text,
        hint: 'مثال: متجر الإلكترونيات',
      ),
    ],
  ),

  // ─────────── ② مقابل توصيل ───────────
  'delivery': PaymentPurposeConfig(
    key: 'delivery',
    label: 'مقابل توصيل',
    icon: '🚚',
    autoFillAmount: true,
    fields: [
      PaymentFieldConfig(
        key: 'order_ref',
        label: 'طلب التوصيل',
        type: PaymentFieldType.orderRef,
        orderTypeFilter: 'delivery',
        required: true,
        hint: 'اختر الطلب...',
      ),
      PaymentFieldConfig(
        key: 'recipient_name',
        label: 'اسم المستلم (اختياري)',
        type: PaymentFieldType.text,
      ),
    ],
  ),

  // ─────────── ③ مقابل إصلاح ───────────
  'repair': PaymentPurposeConfig(
    key: 'repair',
    label: 'مقابل إصلاح',
    icon: '🔧',
    autoFillAmount: false,  // الإصلاح لا سعر ثابت
    fields: [
      PaymentFieldConfig(
        key: 'order_ref',
        label: 'طلب الصيانة',
        type: PaymentFieldType.orderRef,
        orderTypeFilter: 'repair',
        required: true,
        hint: 'اختر طلب الصيانة...',
      ),
      PaymentFieldConfig(
        key: 'device_type',
        label: 'نوع الجهاز',
        type: PaymentFieldType.text,
        hint: 'مثال: هاتف، حاسوب',
      ),
    ],
  ),

  // ─────────── ④ فليكسي ───────────
  'flexy': PaymentPurposeConfig(
    key: 'flexy',
    label: 'فليكسي',
    icon: '📱',
    autoFillAmount: true,
    fields: [
      PaymentFieldConfig(
        key: 'network',
        label: 'الشبكة',
        type: PaymentFieldType.dropdown,
        required: true,
        options: ['Djezzy', 'Mobilis', 'Ooredoo'],
      ),
      PaymentFieldConfig(
        key: 'phone_number',
        label: 'رقم الهاتف',
        type: PaymentFieldType.text,
        required: true,
        hint: '0XXXXXXXXX',
      ),
      PaymentFieldConfig(
        key: 'operation_type',
        label: 'نوع العملية',
        type: PaymentFieldType.dropdown,
        required: true,
        options: ['شحن رصيد', 'دفع فاتورة'],
        initialValue: 'شحن رصيد',
      ),
    ],
  ),

  // ─────────── ⑤ تقسيط ───────────
  'installment': PaymentPurposeConfig(
    key: 'installment',
    label: 'تقسيط',
    icon: '💰',
    autoFillAmount: false,
    fields: [
      PaymentFieldConfig(
        key: 'product_name',
        label: 'اسم المنتج / الخدمة',
        type: PaymentFieldType.text,
        required: true,
        hint: 'ما الذي تريد تقسيطه؟',
      ),
      PaymentFieldConfig(
        key: 'months',
        label: 'عدد الأشهر',
        type: PaymentFieldType.dropdown,
        required: true,
        options: ['3', '6', '12'],
        initialValue: '3',
      ),
      PaymentFieldConfig(
        key: 'installment_reason',
        label: 'سبب الطلب (اختياري)',
        type: PaymentFieldType.textarea,
      ),
    ],
  ),

  // ─────────── ⑥ إيداع رصيد ───────────
  'wallet': PaymentPurposeConfig(
    key: 'wallet',
    label: 'إيداع رصيد',
    icon: '💳',
    autoFillAmount: false,
    fields: [
      PaymentFieldConfig(
        key: 'wallet_note',
        label: 'ملاحظات (اختياري)',
        type: PaymentFieldType.text,
        hint: 'مثال: للاستخدام في الطلبات القادمة',
      ),
    ],
  ),

  // ─────────── ⑦ أخرى ───────────
  'other': PaymentPurposeConfig(
    key: 'other',
    label: 'أخرى',
    icon: '📦',
    autoFillAmount: false,
    fields: [
      PaymentFieldConfig(
        key: 'description',
        label: 'وصف العملية',
        type: PaymentFieldType.textarea,
        required: true,
        hint: 'اشرح سبب التحويل...',
      ),
    ],
  ),
};

// ═══════════════════════════════════════════════════════════════
// Helpers
// ═══════════════════════════════════════════════════════════════

PaymentPurposeConfig? purposeByKey(String? key) {
  if (key == null || key.isEmpty) return null;
  return kPaymentPurposes[key];
}

List<PaymentPurposeConfig> get allPurposes => kPaymentPurposes.values.toList();

/// الحقول الظاهرة فقط (نستثني الحقول المخفية مثل product_id)
List<PaymentFieldConfig> getVisibleFields(PaymentPurposeConfig config) {
  return config.fields.where((f) {
    // نحذف الحقول المخفية (التي لها label يبدأ بـ _ أو التي نستخدمها داخلياً)
    if (f.key == 'product_id' || f.key == 'unit_price') return false;
    return true;
  }).toList();
}