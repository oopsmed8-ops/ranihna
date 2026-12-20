// lib/core/app_strings.dart

import 'package:flutter/material.dart';

import 'app_locale.dart';

/// Lightweight in-app copy catalog.
class AppStrings {
  AppStrings._();

  static String t(String ar, String en, String fr) {
    switch (AppLocaleController.instance.languageCode) {
      case 'en':
        return en;
      case 'fr':
        return fr;
      default:
        return ar;
    }
  }

  // ============================================================
  // Navigation
  // ============================================================
  static String get home => t('الرئيسية', 'Home', 'Accueil');
  static String get store => t('المتجر', 'Store', 'Boutique');
  static String get orders => t('طلباتي', 'My orders', 'Mes commandes');
  static String get chats => t('الدردشات', 'Chats', 'Discussions');
  static String get profile => t('الملف الشخصي', 'Profile', 'Profil');
  static String get notifications =>
      t('الإشعارات', 'Notifications', 'Notifications');
  static String get settings => t('الإعدادات', 'Settings', 'Réglages');
  static String get wishlist => t('المفضلة', 'Wishlist', 'Favoris');
  static String get repair => t('التصليح', 'Repair', 'Réparation');
  static String get flexy => t('فليكسي', 'Flexy', 'Flexy');
  static String get delivery => t('التوصيل', 'Delivery', 'Livraison');
  static String get installment =>
      t('التقسيط', 'Installments', 'Paiement en plusieurs fois');
  static String get payments =>
      t('الدفع الإلكتروني', 'Online payment', 'Paiement en ligne');
  static String get social => t('المجتمع', 'Community', 'Communauté');
  static String get search => t('البحث', 'Search', 'Recherche');
  static String get admin =>
      t('لوحة التحكم', 'Admin dashboard', 'Tableau de bord');
  static String get menu => t('القائمة', 'Menu', 'Menu');
  static String get close => t('إغلاق', 'Close', 'Fermer');
  static String get account => t('الحساب', 'Account', 'Compte');
  static String get services => t('الخدمات', 'Services', 'Services');
  static String get other => t('أخرى', 'More', 'Autres');
  static String get logout => t('تسجيل الخروج', 'Sign out', 'Déconnexion');
  static String get logoutQuestion => t(
    'هل أنت متأكد من تسجيل الخروج؟',
    'Are you sure you want to sign out?',
    'Voulez-vous vraiment vous déconnecter ?',
  );
  static String get cancel => t('إلغاء', 'Cancel', 'Annuler');
  static String get yesLogout => t('خروج', 'Sign out', 'Quitter');

  // ============================================================
  // Common
  // ============================================================
  static String get retry => t('إعادة المحاولة', 'Retry', 'Réessayer');
  static String get clear => t('مسح', 'Clear', 'Effacer');
  static String get clearHistory =>
      t('مسح السجل', 'Clear history', 'Effacer l’historique');
  static String get searchHistoryQuestion => t(
    'هل تريد مسح كل سجل البحث؟',
    'Clear all search history?',
    'Effacer tout l’historique de recherche ?',
  );
  static String get noResults => t(
    'لا توجد نتائج مطابقة',
    'No matching results',
    'Aucun résultat correspondant',
  );
  static String get tryDifferentWords => t(
    'جرّب كلمات أخرى',
    'Try different keywords',
    'Essayez d’autres mots-clés',
  );
  static String get noNotifications => t(
    'لا توجد إشعارات بعد',
    'No notifications yet',
    'Aucune notification pour le moment',
  );
  static String get notificationHint => t(
    'ستظهر هنا التنبيهات والتفاعلات',
    'Alerts and interactions will appear here',
    'Les alertes et interactions apparaîtront ici',
  );
  static String get noConversations =>
      t('لا توجد محادثات', 'No conversations', 'Aucune conversation');
  static String get startConversationHint => t(
    'ابدأ محادثة من ملف أي مستخدم',
    'Start a conversation from any user profile',
    'Commencez une conversation depuis un profil utilisateur',
  );
  static String get allProducts =>
      t('كل المنتجات', 'All products', 'Tous les produits');
  static String get browseAllProducts => t(
    'تصفح كل ما لدينا في مكان واحد',
    'Browse everything in one place',
    'Parcourez tout au même endroit',
  );
  static String get removeFromCart =>
      t('إزالة من السلة', 'Remove from cart', 'Retirer du panier');
  static String get remove => t('إزالة', 'Remove', 'Retirer');
  static String get emptyCart =>
      t('سلتك فارغة', 'Your cart is empty', 'Votre panier est vide');
  static String get addProductsToStart => t(
    'أضف منتجات لتبدأ',
    'Add products to get started',
    'Ajoutez des produits pour commencer',
  );
  static String get clearCart =>
      t('تفريغ السلة', 'Clear cart', 'Vider le panier');
  static String get clearCartQuestion => t(
    'هل أنت متأكد من حذف كل المنتجات؟',
    'Are you sure you want to remove all products?',
    'Voulez-vous vraiment supprimer tous les produits ?',
  );
  static String get emptyOrders =>
      t('لا توجد طلبات بعد', 'No orders yet', 'Aucune commande');
  static String get startShopping =>
      t('ابدأ التسوق الآن!', 'Start shopping now!', 'Commencez vos achats !');
  static String get trackOrder =>
      t('تتبع الطلب', 'Track order', 'Suivre la commande');
  static String get orderDetails =>
      t('تفاصيل الطلب', 'Order details', 'Détails de la commande');
  static String get cancelOrder =>
      t('إلغاء الطلب', 'Cancel order', 'Annuler la commande');
  static String get deleteOrder =>
      t('حذف الطلب', 'Delete order', 'Supprimer la commande');

  // ============================================================
  // Order Statuses
  // ============================================================
  static String get orderStatusPending =>
      t('قيد الانتظار', 'Pending', 'En attente');
  static String get orderStatusConfirmed => t('مؤكد', 'Confirmed', 'Confirmée');
  static String get orderStatusProcessing =>
      t('قيد المعالجة', 'Processing', 'En traitement');
  static String get orderStatusDelivered =>
      t('تم التسليم', 'Delivered', 'Livrée');
  static String get orderStatusCancelled => t('ملغي', 'Cancelled', 'Annulée');

  static String orderStatus(String status) {
    switch (status) {
      case 'pending':
        return orderStatusPending;
      case 'confirmed':
        return orderStatusConfirmed;
      case 'processing':
        return orderStatusProcessing;
      case 'delivered':
        return orderStatusDelivered;
      case 'cancelled':
        return orderStatusCancelled;
      case 'in_progress':
        return t('قيد التنفيذ', 'In progress', 'En cours');
      case 'completed':
        return t('مكتمل', 'Completed', 'Terminée');
      default:
        return status;
    }
  }

  // ============================================================
  // ✅ v2.1 — Repair Priority (ترجمة أولوية الصيانة)
  // ============================================================
  static String repairPriority(String key) {
    switch (key) {
      case 'low':
        return t('منخفضة', 'Low', 'Basse');
      case 'normal':
        return t('عادية', 'Normal', 'Normale');
      case 'high':
        return t('عالية', 'High', 'Haute');
      case 'urgent':
        return t('عاجلة', 'Urgent', 'Urgente');
      default:
        return key;
    }
  }

  static IconData repairPriorityIcon(String key) {
    switch (key) {
      case 'low':
        return Icons.arrow_downward_rounded;
      case 'normal':
        return Icons.remove_rounded;
      case 'high':
        return Icons.arrow_upward_rounded;
      case 'urgent':
        return Icons.priority_high_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  // ============================================================
  // Order Types
  // ============================================================
  static String get orderTypeProduct => t('متجر', 'Store', 'Boutique');
  static String get orderTypeFlexy => t('فليكسي', 'Flexy', 'Flexy');
  static String get orderTypeDelivery => t('توصيل', 'Delivery', 'Livraison');
  static String get orderTypeInstallment =>
      t('تقسيط', 'Installment', 'Échelonnement');
  static String get orderTypeRepair => t('صيانة', 'Repair', 'Réparation');
  static String get orderTypePayment => t('دفع', 'Payment', 'Paiement');

  static String orderType(String type) {
    switch (type) {
      case 'product':
        return orderTypeProduct;
      case 'flexy':
        return orderTypeFlexy;
      case 'delivery':
        return orderTypeDelivery;
      case 'installment':
        return orderTypeInstallment;
      case 'repair':
        return orderTypeRepair;
      case 'payment':
        return orderTypePayment;
      default:
        return t('طلب', 'Order', 'Commande');
    }
  }

  // ============================================================
  // ✅ v2.0 — Payment Status
  // ============================================================
  static String paymentStatus(String key) {
    switch (key) {
      case 'pending':
        return t('قيد المراجعة', 'Under review', 'En cours d’examen');
      case 'confirmed':
        return t('مؤكد', 'Confirmed', 'Confirmé');
      case 'failed':
        return t('فشل', 'Failed', 'Échec');
      case 'cancelled':
        return t('ملغى', 'Cancelled', 'Annulé');
      default:
        return key;
    }
  }

  // ============================================================
  // ✅ v2.0 — Payment Purpose
  // ============================================================
  static String paymentPurpose(String key) {
    switch (key) {
      case 'store':
        return t('شراء من متجر', 'Store purchase', 'Achat en boutique');
      case 'delivery':
        return t('مقابل توصيل', 'Delivery payment', 'Paiement de livraison');
      case 'repair':
        return t('مقابل إصلاح', 'Repair payment', 'Paiement de réparation');
      case 'flexy':
        return t('فليكسي', 'Flexy', 'Flexy');
      case 'installment':
        return t('تقسيط', 'Installment', 'Paiement échelonné');
      case 'wallet':
        return t('إيداع رصيد', 'Wallet top-up', 'Rechargement du portefeuille');
      case 'other':
        return t('أخرى', 'Other', 'Autre');
      default:
        return key;
    }
  }

  // ============================================================
  // ✅ v2.0 — Payment Method
  // ============================================================
  static String paymentMethod(String key) {
    switch (key) {
      case 'baridimob':
        return t('بريدي موب', 'BaridiMob', 'BaridiMob');
      case 'ccp':
        return t('CCP', 'CCP', 'CCP');
      case 'binance':
        return t('Binance', 'Binance', 'Binance');
      default:
        return key;
    }
  }

  // ============================================================
  // Order Actions
  // ============================================================
  static String get cancelSwipe => t('إلغاء', 'Cancel', 'Annuler');
  static String get deleteSwipe => t('حذف', 'Delete', 'Supprimer');
  static String get noActiveOrders =>
      t('لا توجد طلبات نشطة', 'No active orders', 'Aucune commande active');
  static String get noActiveRepairOrders => t(
    'لا توجد طلبات صيانة نشطة',
    'No active repair requests',
    'Aucune demande de réparation active',
  );
  static String get noActivePaymentOrders => t(
    'لا توجد طلبات دفع نشطة',
    'No active payment requests',
    'Aucune demande de paiement active',
  );
  static String get editOrder =>
      t('تعديل الطلب', 'Edit order', 'Modifier la commande');
  static String get hideOrder =>
      t('إخفاء الطلب', 'Hide order', 'Masquer la commande');
  static String get orderActions =>
      t('إجراءات الطلب', 'Order actions', 'Actions de la commande');
  static String get cancelOrderQuestion => t(
    'سيتم إلغاء الطلب ولن يبدأ تنفيذه. هل تريد المتابعة؟',
    'The order will be cancelled and will not be processed. Continue?',
    'La commande sera annulée et ne sera pas traitée. Continuer ?',
  );
  static String get archiveOrderQuestion => t(
    'سيُنقل الطلب إلى أرشيفك ولن يظهر في القائمة الحالية.',
    'The order will be archived and removed from the current list.',
    'La commande sera archivée et retirée de la liste actuelle.',
  );
  static String get installmentData => t(
    'بيانات التقسيط',
    'Installment details',
    'Détails du paiement échelonné',
  );
  static String get orderContent =>
      t('محتوى الطلب', 'Order contents', 'Contenu de la commande');
  static String get plan => t('الخطة', 'Plan', 'Plan');
  static String get downPayment =>
      t('الدفعة الأولى', 'Down payment', 'Premier versement');
  static String get adminReply =>
      t('رد الإدارة', 'Admin reply', 'Réponse de l’administration');
  static String get orderUpdated => t(
    'آخر تحديث على الطلب',
    'Latest update on the order',
    'Dernière mise à jour de la commande',
  );
  static String get attachments =>
      t('المرفقات', 'Attachments', 'Pièces jointes');
  static String get yourActions => t('إجراءاتك', 'Your actions', 'Vos actions');
  static String get no => t('لا', 'No', 'Non');
  static String get yesCancel => t('نعم، إلغاء', 'Yes, cancel', 'Oui, annuler');
  static String get continueAction => t('متابعة', 'Continue', 'Continuer');
  static String get undoOrder =>
      t('التراجع عن الطلب', 'Cancel order', 'Annuler la commande');

  static String get orderItems => t('المنتجات', 'Products', 'Produits');
  static String get orderDate => t('التاريخ', 'Date', 'Date');
  static String get orderAddress => t('العنوان', 'Address', 'Adresse');
  static String get orderNotes =>
      t('ملاحظات الطلب', 'Order notes', 'Notes de commande');
  static String get orderTotal => t('الإجمالي', 'Total', 'Total');
  static String get orderTimeline =>
      t('حالة الطلب', 'Order status', 'Statut de la commande');
  static String get orderReferenceInternal =>
      t('مرجع الطلب', 'Order reference', 'Référence de commande');
  static String get orderProductsCount => t('منتج', 'items', 'articles');
  static String get noOrdersForCategory => t(
    'لا توجد طلبات في هذا القسم',
    'No orders in this section',
    'Aucune commande dans cette section',
  );
  static String get orderCancelQuestion => t(
    'هل تريد إلغاء هذا الطلب؟',
    'Do you want to cancel this order?',
    'Voulez-vous annuler cette commande ?',
  );
  static String get orderDeleteQuestion => t(
    'هل تريد حذف هذا الطلب نهائياً؟\n\nلا يمكن التراجع عن هذا الإجراء.',
    'Delete this order permanently?\n\nThis action cannot be undone.',
    'Supprimer définitivement cette commande ?\n\nCette action est irréversible.',
  );
  static String get orderHidden =>
      t('تم إخفاء الطلب', 'Order hidden', 'Commande masquée');
  static String get orderCancelled =>
      t('تم إلغاء الطلب', 'Order cancelled', 'Commande annulée');
  static String get orderDeleted =>
      t('تم حذف الطلب', 'Order deleted', 'Commande supprimée');
  static String get orderActionFailed => t(
    'تعذّر تنفيذ العملية',
    'The action could not be completed',
    'Impossible de terminer l’opération',
  );
  static String get loadingOrders => t(
    'جاري تحميل الطلبات...',
    'Loading orders...',
    'Chargement des commandes...',
  );

  // ============================================================
  // Network & Feedback
  // ============================================================
  static String get noConnection =>
      t('لا يوجد اتصال', 'No connection', 'Aucune connexion');
  static String get ok => t('حسناً', 'OK', 'OK');
  static String get myOrders => t('طلباتي', 'My orders', 'Mes commandes');
  static String get confirm => t('تأكيد', 'Confirm', 'Confirmer');
  static String get confirmShipping =>
      t('تأكيد الشحن', 'Confirm recharge', 'Confirmer la recharge');
  static String get amount => t('المبلغ', 'Amount', 'Montant');
  static String get customAmount =>
      t('مبلغ مخصص', 'Custom amount', 'Montant personnalisé');
  static String get total => t('المجموع', 'Total', 'Total');
  static String get recipientName =>
      t('اسم المستلم', 'Recipient name', 'Nom du destinataire');
  static String get additionalNotesOptional => t(
    'ملاحظات إضافية (اختياري)',
    'Additional notes (optional)',
    'Notes supplémentaires (facultatif)',
  );
  static String get confirmPayment =>
      t('تأكيد الإرسال', 'Confirm submission', 'Confirmer l’envoi');
  static String get back => t('تراجع', 'Back', 'Retour');
  static String get view => t('عرض', 'View', 'Voir');
  static String get monthlyPayment =>
      t('القسط الشهري', 'Monthly payment', 'Mensualité');
  static String get flexiblePlans => t(
    'خطط مرنة تصل إلى 12 شهر',
    'Flexible plans up to 12 months',
    'Plans flexibles jusqu’à 12 mois',
  );
  static String get splitPurchases =>
      t('قسّم مشترياتك', 'Split your purchases', 'Échelonnez vos achats');
  static String get installmentConfirmation => t(
    'تأكيد التقسيط',
    'Confirm installment',
    'Confirmer le paiement échelonné',
  );
  static String get confirmRequest =>
      t('تأكيد الطلب', 'Confirm request', 'Confirmer la demande');
  static String get rechargeEasily => t(
    'شحن رصيدك بسهولة',
    'Recharge your balance easily',
    'Rechargez votre solde facilement',
  );
  static String get algerianNetworks => t(
    'دعم جميع الشبكات الجزائرية',
    'Supports all Algerian networks',
    'Prend en charge tous les réseaux algériens',
  );
  static String get enterAmount =>
      t('أدخل المبلغ', 'Enter amount', 'Saisissez le montant');
  static String get confirmDelivery => t(
    'تأكيد طلب التوصيل',
    'Confirm delivery request',
    'Confirmer la demande de livraison',
  );
  static String get deliveryReady => t(
    'طلب التوصيل جاهز',
    'Delivery request ready',
    'Demande de livraison prête',
  );
  static String get deliverSafely => t(
    'نوصّل طردك بأمان',
    'We deliver your package safely',
    'Nous livrons votre colis en toute sécurité',
  );
  static String get fromYourPlace => t(
    'من مكانك إلى أي عنوان',
    'From your location to any address',
    'De votre emplacement à toute adresse',
  );
  static String get confirmOrder =>
      t('تأكيد الإرسال', 'Confirm submission', 'Confirmer l’envoi');
  static String get repairSent =>
      t('تم إرسال الطلب', 'Request submitted', 'Demande envoyée');
  static String get repairServicesEmpty => t(
    'لا توجد خدمات تصليح متاحة حالياً',
    'No repair services are currently available',
    'Aucun service de réparation n’est disponible pour le moment',
  );
  static String get orderSuccess => t(
    'تم الطلب بنجاح',
    'Order placed successfully',
    'Commande effectuée avec succès',
  );
  static String get onlinePayment =>
      t('الدفع الإلكتروني', 'Online payment', 'Paiement en ligne');
  static String get paymentPurposeLabel => t(
    'اختر هدف الدفع',
    'Choose payment purpose',
    'Choisissez le motif du paiement',
  );
  static String get operationDetails =>
      t('تفاصيل العملية', 'Operation details', 'Détails de l’opération');
  static String get paymentMethodLabel =>
      t('طريقة الدفع', 'Payment method', 'Mode de paiement');
  static String get receivingAccount =>
      t('الحساب المستقبِل', 'Receiving account', 'Compte bénéficiaire');
  static String get transferProof =>
      t('دليل التحويل', 'Transfer proof', 'Justificatif du transfert');
  static String get notes => t('ملاحظات', 'Notes', 'Remarques');
  static String get choosePaymentPurpose => t(
    'اختر هدف الدفع',
    'Choose a payment purpose',
    'Choisissez le motif du paiement',
  );
  static String get choosePaymentMethod => t(
    'اختر طريقة الدفع',
    'Choose a payment method',
    'Choisissez le mode de paiement',
  );
  static String get submitPaymentRequest => t(
    '🚀 إرسال طلب الدفع',
    '🚀 Submit payment request',
    '🚀 Envoyer la demande de paiement',
  );
  static String get submitting =>
      t('جاري الإرسال...', 'Submitting...', 'Envoi en cours...');
  static String get pendingRequest => t(
    'لديك طلب معلّق',
    'You have a pending request',
    'Vous avez une demande en attente',
  );
  static String get sendAfterMinutes => t(
    'يمكنك الإرسال بعد ~{minutes} دقيقة',
    'You can submit again in ~{minutes} minutes',
    'Vous pourrez envoyer à nouveau dans ~{minutes} minutes',
  );
  static String get sendNow => t(
    'يمكنك الإرسال الآن',
    'You can submit now',
    'Vous pouvez envoyer maintenant',
  );
  static String get transferInstruction => t(
    'حوّل المبلغ إلى أحد الحسابات، ثم أرفق الدليل هنا',
    'Transfer the amount to one of the accounts, then attach the proof here',
    'Transférez le montant vers l’un des comptes, puis joignez le justificatif ici',
  );
  static String get flexyOperationRecharge =>
      t('شحن رصيد', 'Balance recharge', 'Recharge de solde');
  static String get flexyOperationBill =>
      t('دفع فاتورة', 'Bill payment', 'Paiement de facture');
  static String get flexyChooseNetwork =>
      t('اختر الشبكة', 'Choose network', 'Choisissez le réseau');
  static String get flexyOperationType =>
      t('نوع العملية', 'Operation type', 'Type d’opération');
  static String get phoneNumber =>
      t('رقم الهاتف', 'Phone number', 'Numéro de téléphone');
  static String get flexyCommission =>
      t('العمولة (5%)', 'Commission (5%)', 'Commission (5 %)');
  static String get confirmOperation =>
      t('تأكيد العملية', 'Confirm operation', 'Confirmer l’opération');
  static String get processInMinutes => t(
    'سنعالج طلبك خلال دقائق',
    'We will process your request within minutes',
    'Nous traiterons votre demande dans quelques minutes',
  );
  static String get request => t('طلب', 'Request', 'Demande');
  static String get requestNow => t('اطلب', 'Request', 'Demander');
  static String get requestRepair => t('اطلب', 'Request', 'Demander');
  static String get checkData => t(
    'تحقق من البيانات',
    'Check the information',
    'Vérifiez les informations',
  );
  static String get sendFailed =>
      t('فشل الإرسال', 'Failed to send', 'Échec de l’envoi');
  static String get paymentProofRequired => t(
    'مطلوب — أرفق لقطة شاشة أو PDF',
    'Required — attach a screenshot or PDF',
    'Requis — joignez une capture d’écran ou un PDF',
  );
  static String get optional => t('اختياري', 'Optional', 'Facultatif');
  static String get paymentAmountDinar =>
      t('المبلغ بالدينار', 'Amount in DZD', 'Montant en DZD');
  static String get restore => t('استعادة', 'Restore', 'Restaurer');
  static String get shippingConfirm =>
      t('🚀 تأكيد الشحن', '🚀 Confirm recharge', '🚀 Confirmer la recharge');
  static String get repairAvailable => t('متوفر', 'Available', 'Disponible');
  static String get originalPrice =>
      t('السعر الأصلي', 'Original price', 'Prix initial');
  static String get firstPayment =>
      t('الدفعة الأولى', 'Down payment', 'Premier versement');
  static String get interest => t('الفوائد', 'Interest', 'Intérêts');
  static String get installmentPlan =>
      t('خطة التقسيط', 'Installment plan', 'Plan de paiement');
  static String get noInterest =>
      t('بدون فوائد', 'No interest', 'Sans intérêts');
  static String get installmentNotes => t('ملاحظات', 'Notes', 'Remarques');
  static String get confirmInstallment => t(
    '💰 تأكيد التقسيط',
    '💰 Confirm installment',
    '💰 Confirmer le paiement échelonné',
  );
  static String get submittingRequest =>
      t('جاري الإرسال...', 'Submitting...', 'Envoi en cours...');

  // ============================================================
  // Search / Cart / Home
  // ============================================================
  static String get searchNoSuggestions =>
      t('لا توجد اقتراحات', 'No suggestions', 'Aucune suggestion');
  static String get searchSuggestions =>
      t('اقتراحات', 'Suggestions', 'Suggestions');
  static String get searchHistorySuggestions => t(
    'من سجل بحثك',
    'From your search history',
    'De votre historique de recherche',
  );
  static String get mostSearched =>
      t('الأكثر بحثاً', 'Most searched', 'Les plus recherchés');
  static String get searchProductHint => t(
    'ابحث عن منتج...',
    'Search for a product...',
    'Rechercher un produit...',
  );
  static String get clearAll => t('مسح الكل', 'Clear all', 'Tout effacer');
  static String get checkout =>
      t('إتمام الطلب', 'Checkout', 'Passer la commande');
  static String get productUnit => t('منتج', 'item', 'article');
  static String get clearCartAction => t('تفريغ', 'Clear', 'Vider');
  static String get all => t('الكل', 'All', 'Tous');
  static String get unread => t('غير المقروءة', 'Unread', 'Non lues');
  static String get markAllRead =>
      t('تعليم الكل كمقروء', 'Mark all as read', 'Tout marquer comme lu');
  static String get deleteAll => t('حذف الكل', 'Delete all', 'Tout supprimer');
  static String get noUnreadNotifications => t(
    'لا توجد إشعارات غير مقروءة',
    'No unread notifications',
    'Aucune notification non lue',
  );
  static String get offersAndAds =>
      t('عروض وإعلانات', 'Offers & Ads', 'Offres et publicités');
  static String get servicesAvailable =>
      t('6 خدمات متاحة', '6 services available', '6 services disponibles');
  static String get tapToShowServices => t(
    'اضغط لعرض الخدمات',
    'Tap to view services',
    'Appuyez pour afficher les services',
  );
  static String get goodMorning => t('صباح الخير', 'Good morning', 'Bonjour');
  static String get goodEvening => t('مساء الخير', 'Good evening', 'Bonsoir');
  static String get goodEveningWarm =>
      t('مساء النور', 'Good evening', 'Bonsoir');
  static String get goodNight => t('تصبح على خير', 'Good night', 'Bonne nuit');
  static String get friend => t('صديقي', 'friend', 'ami');
  static String get adminLabel => t('مدير', 'Admin', 'Administrateur');
  static String get whatAreYouThinking =>
      t('بمَ تفكّر', "What's on your mind", 'À quoi pensez-vous');
  static String thinkingPrompt(String name) => t(
    'بمَ تفكّر يا $name؟',
    "What's on your mind, $name?",
    'À quoi pensez-vous, $name ?',
  );
  static String welcomeUser(String name) =>
      t('أهلاً، $name', 'Hello, $name', 'Bonjour, $name');
  static String get photo => t('صورة', 'Photo', 'Photo');
  static String get video => t('فيديو', 'Video', 'Vidéo');
  static String get post => t('منشور', 'Post', 'Publication');
  static String get user => t('مستخدم', 'User', 'Utilisateur');
  static String get cartUpdateFailed =>
      t('فشل التحديث', 'Update failed', 'Échec de la mise à jour');
  static String get cartDeleteFailed =>
      t('فشل الحذف', 'Delete failed', 'Échec de la suppression');
  static String get cartLoadFailed => t(
    'تعذّر تحميل السلة',
    'Could not load the cart',
    'Impossible de charger le panier',
  );
  static String get cartRemoved =>
      t('تمت الإزالة من السلة', 'Removed from cart', 'Retiré du panier');
  static String get cartCleared =>
      t('تم تفريغ السلة', 'Cart cleared', 'Panier vidé');
  static String get genericFailure => t('فشل', 'Failed', 'Échec');
  static String get cartAdded =>
      t('تمت الإضافة للسلة', 'Added to cart', 'Ajouté au panier');
  static String get clearFilters =>
      t('مسح الفلاتر', 'Clear filters', 'Effacer les filtres');
  static String get recentSearches =>
      t('آخر عمليات البحث', 'Recent searches', 'Recherches récentes');
  static String get serverConnectionFailed => t(
    'تعذّر الاتصال بالخادم',
    'Could not connect to the server',
    'Impossible de se connecter au serveur',
  );
  static String get appSettings =>
      t('إعدادات التطبيق', 'App settings', 'Paramètres de l’application');
  static String get stores => t('المتاجر', 'Stores', 'Magasins');
  static String get socialSide =>
      t('الجانب الاجتماعي', 'Social space', 'Espace social');
  static String get comingSoon => t('قريباً', 'Coming soon', 'Bientôt');
  static String get featuredOffers =>
      t('العروض المميزة', 'Featured offers', 'Offres en vedette');
  static String get browseProducts =>
      t('تصفّح المنتجات', 'Browse products', 'Parcourir les produits');
  static String get repairDevices =>
      t('صيانة أجهزتك', 'Repair your devices', 'Réparer vos appareils');
  static String get deliverOrder =>
      t('نوصّل طلبك', 'We deliver your order', 'Nous livrons votre commande');
  static String get fast => t('سريع', 'Fast', 'Rapide');
  static String get payEasily =>
      t('ادفع بسهولة', 'Pay easily', 'Payez facilement');
  static String get rechargeBalance =>
      t('شحن رصيدك', 'Recharge your balance', 'Recharger votre solde');
  static String get homeSearchHint => t(
    'ابحث عن منتج، خدمة، أو مستخدم...',
    'Search for a product, service, or user...',
    'Rechercher un produit, un service ou un utilisateur...',
  );
  static String get adminSettings =>
      t('إعدادات التطبيق', 'App settings', 'Paramètres de l’application');
  static String get deleteAllNotificationsQuestion => t(
    'حذف جميع الإشعارات نهائياً؟',
    'Delete all notifications permanently?',
    'Supprimer définitivement toutes les notifications ?',
  );
  static String get allDeleted =>
      t('تم حذف الكل', 'All deleted', 'Tout a été supprimé');

  // ============================================================
  // Stores / Product Details
  // ============================================================
  static String get storesAvailable =>
      t('المتاجر المتاحة', 'Available stores', 'Boutiques disponibles');
  static String storeCount(int count) =>
      t('$count متجر', '$count stores', '$count boutiques');
  static String get noStoresYet =>
      t('لا توجد متاجر بعد', 'No stores yet', 'Aucune boutique pour le moment');
  static String get storeUnavailableConnection => t(
    'تعذّر الاتصال بالخادم',
    'Could not connect to the server',
    'Impossible de se connecter au serveur',
  );
  static String get checkInternetAndRetry => t(
    'تحقّق من اتصالك بالإنترنت وحاول مجدداً',
    'Check your internet connection and try again',
    'Vérifiez votre connexion Internet et réessayez',
  );
  static String get enterStore => t('ادخل', 'Enter', 'Entrer');
  static String get soon => t('قريباً', 'Coming soon', 'Bientôt');
  static String get description => t('الوصف', 'Description', 'Description');
  static String get quantity => t('الكمية', 'Quantity', 'Quantité');
  static String get requestInstallment =>
      t('طلب التقسيط', 'Request installment', 'Demander un paiement échelonné');
  static String get installmentUnavailable => t(
    'التقسيط غير متاح حالياً',
    'Installments are currently unavailable',
    'Le paiement échelonné est actuellement indisponible',
  );
  static String addToCartWithTotal(String total) => t(
    'أضف للسلة ($total DA)',
    'Add to cart ($total DA)',
    'Ajouter au panier ($total DA)',
  );
  static String get outOfStockAction =>
      t('نفد المخزون', 'Out of stock', 'Rupture de stock');
  static String addedQuantityToCart(int quantity, String name) => t(
    'تمت إضافة $quantity × "$name" للسلة',
    'Added $quantity × "$name" to the cart',
    '$quantity × "$name" ajouté au panier',
  );
  static String get viewImage => t('عرض', 'View', 'Voir');
  static String get additionalImage =>
      t('إضافية', 'Additional', 'Supplémentaire');
  static String get featuredProduct =>
      t('منتج مميز', 'Featured product', 'Produit à la une');
  static String stockAvailable(int count) =>
      t('متوفر ($count)', 'Available ($count)', 'Disponible ($count)');
  static String get deliveryTime =>
      t('خلال 1-3 أيام', 'Within 1–3 days', 'Sous 1 à 3 jours');
  static String get imageSaved => t(
    'تم حفظ الصورة في معرض الصور',
    'Image saved to your gallery',
    'Image enregistrée dans votre galerie',
  );
  static String get imageSaveFailed => t(
    'تعذّر حفظ الصورة',
    'Could not save the image',
    'Impossible d’enregistrer l’image',
  );
  static String get saveImage =>
      t('حفظ الصورة', 'Save image', 'Enregistrer l’image');
  static String get imagePermissionRequired => t(
    'يلزم السماح بالوصول إلى معرض الصور لحفظ الصورة',
    'Gallery access is required to save the image',
    'L’accès à la galerie est nécessaire pour enregistrer l’image',
  );
  static String get pinchToZoomSwipe => t(
    'قرّب بإصبعين للتكبير • اسحب للتنقل',
    'Pinch to zoom • Swipe to navigate',
    'Pincez pour zoomer • Faites glisser pour naviguer',
  );

  // ============================================================
  // Micro UI
  // ============================================================
  static String get featured => t('مميز', 'Featured', 'À la une');
  static String get outOfStock => t('نفد', 'Out of stock', 'Rupture de stock');
  static String get outOfStockFull =>
      t('نفد المخزون', 'Out of stock', 'Rupture de stock');
  static String get advertisement => t('إعلان', 'Advertisement', 'Publicité');
  static String get newLabel => t('جديد', 'New', 'Nouveau');
  static String get publish => t('انشر', 'Post', 'Publier');
  static String get react => t('تفاعل', 'React', 'Réagir');
  static String get comment => t('علّق', 'Comment', 'Commenter');
  static String get share => t('شارك', 'Share', 'Partager');
  static String get socialSpace =>
      t('الجانب الاجتماعي', 'Social space', 'Espace social');
  static String get socialPrompt =>
      t('بمَ تفكّر؟', "What's on your mind?", 'À quoi pensez-vous ?');
  static String get addToCart =>
      t('أضف للسلة', 'Add to cart', 'Ajouter au panier');
  static String get loading =>
      t('جارٍ التحميل...', 'Loading...', 'Chargement...');
  static String get imageUnavailable =>
      t('الصورة غير متاحة', 'Image unavailable', 'Image indisponible');
  static String get noDescription =>
      t('لا يوجد وصف', 'No description', 'Aucune description');
  static String get seeMore => t('عرض المزيد', 'See more', 'Voir plus');
  static String get seeAll => t('عرض الكل', 'See all', 'Voir tout');
  static String get popular => t('الأكثر شعبية', 'Popular', 'Populaire');
  static String get recommended =>
      t('مقترح لك', 'Recommended for you', 'Recommandé pour vous');
  static String get available => t('متوفر', 'Available', 'Disponible');
  static String get unavailable =>
      t('غير متوفر', 'Unavailable', 'Indisponible');

  // ============================================================
  // ✅ v2.0 — تنزيل المرفقات
  // ============================================================
  static String get downloadAttachment => t('تنزيل', 'Download', 'Télécharger');
  static String get openAttachment => t('فتح', 'Open', 'Ouvrir');
  static String get viewAttachment => t('عرض', 'View', 'Voir');
  static String get savingAttachment =>
      t('جاري التنزيل...', 'Downloading...', 'Téléchargement...');
  static String get attachmentSavedGallery => t(
    'تم حفظ المرفق في معرض الصور',
    'Attachment saved to your gallery',
    'Pièce jointe enregistrée dans votre galerie',
  );
  static String get attachmentSavedDownloads => t(
    'تم حفظ المرفق في مجلد التنزيلات',
    'Attachment saved to Downloads',
    'Pièce jointe enregistrée dans Téléchargements',
  );
  static String get attachmentSaveFailed => t(
    'تعذّر حفظ المرفق',
    'Could not save the attachment',
    'Impossible d’enregistrer la pièce jointe',
  );
  static String get attachmentPermissionRequired => t(
    'يلزم منح إذن الوصول للحفظ',
    'Storage access is required to save',
    'L’accès au stockage est requis pour enregistrer',
  );

  // ============================================================
  // ✅ v2.0 — Auto Translate Fallback
  // ============================================================
  static const Map<String, (String, String)> _autoTranslations = {
    'نسخ': ('Copy', 'Copier'),
    'حفظ': ('Save', 'Enregistrer'),
    'إلغاء': ('Cancel', 'Annuler'),
    'حذف': ('Delete', 'Supprimer'),
    'تعديل': ('Edit', 'Modifier'),
    'إضافة': ('Add', 'Ajouter'),
    'اختيار': ('Select', 'Sélectionner'),
    'تغيير': ('Change', 'Modifier'),
    'تفاصيل': ('Details', 'Détails'),
    'الحساب': ('Account', 'Compte'),
    'الملف الشخصي': ('Profile', 'Profil'),
    'طلباتي': ('My orders', 'Mes commandes'),
    'المفضلة': ('Wishlist', 'Favoris'),
    'الدردشات': ('Chats', 'Discussions'),
    'الإشعارات': ('Notifications', 'Notifications'),
    'المنشورات': ('Posts', 'Publications'),
    'الإعدادات': ('Settings', 'Réglages'),
    'تسجيل الخروج': ('Sign out', 'Déconnexion'),
    'الرئيسية': ('Home', 'Accueil'),
    'المجتمع': ('Community', 'Communauté'),
    'القائمة': ('Menu', 'Menu'),
    'أخرى': ('More', 'Autres'),
    'البحث': ('Search', 'Recherche'),
    'المتجر': ('Store', 'Boutique'),
    'الخدمات': ('Services', 'Services'),
    'توصيل': ('Delivery', 'Livraison'),
    'تصليح': ('Repair', 'Réparation'),
    'الدفع الإلكتروني': ('Online payment', 'Paiement en ligne'),
    'فليكسي': ('Flexy', 'Flexy'),
    'تقسيط': ('Installments', 'Paiement échelonné'),
    'دفع': ('Payment', 'Paiement'),
    'الآن': ('Now', 'Maintenant'),
    'مفعل': ('Enabled', 'Activé'),
    'معطل': ('Disabled', 'Désactivé'),
    'حسناً': ('OK', 'OK'),
    'مرفق': ('Attachment', 'Pièce jointe'),
    'مرفقات': ('Attachments', 'Pièces jointes'),
    'عادية': ('Normal', 'Normale'),
    'منخفضة': ('Low', 'Basse'),
    'عالية': ('High', 'Haute'),
    'عاجلة': ('Urgent', 'Urgente'),
  };

  static String auto(String ar) {
    if (ar.isEmpty) return ar;
    final code = AppLocaleController.instance.languageCode;
    if (code == 'ar') return ar;

    final exact = _autoTranslations[ar];
    if (exact != null) return code == 'fr' ? exact.$2 : exact.$1;

    final parts = ar.split(RegExp(r'(\s+)'));
    final dict = code == 'fr' ? _frWords : _enWords;
    return parts.map((part) => dict[part] ?? part).join();
  }

  static const Map<String, String> _enWords = {
    'تم': 'Done',
    'فشل': 'Failed',
    'خطأ': 'Error',
    'نجاح': 'Success',
    'إضافة': 'Add',
    'حذف': 'Delete',
    'تعديل': 'Edit',
    'حفظ': 'Save',
    'إلغاء': 'Cancel',
    'عرض': 'View',
    'بحث': 'Search',
    'المستخدم': 'user',
    'مستخدم': 'user',
    'المنتج': 'product',
    'منتج': 'product',
    'المنتجات': 'products',
    'متجر': 'store',
    'الطلب': 'order',
    'طلب': 'order',
    'الطلبات': 'orders',
    'صورة': 'image',
    'فيديو': 'video',
    'ملف': 'file',
    'رسالة': 'message',
    'رسائل': 'messages',
    'محادثة': 'chat',
    'المجموع': 'total',
    'السعر': 'price',
    'المبلغ': 'amount',
    'الاسم': 'name',
    'الهاتف': 'phone',
    'رقم': 'number',
    'المعلومات': 'information',
    'التفاصيل': 'details',
    'الحالة': 'status',
    'التاريخ': 'date',
    'متوفر': 'available',
    'غير': 'not',
    'جديد': 'new',
    'مميز': 'featured',
    'اليوم': 'today',
    'أمس': 'yesterday',
    'الكل': 'all',
    'المزيد': 'more',
    'منذ': 'ago',
    'يوم': 'day',
    'أيام': 'days',
    'دقيقة': 'minute',
    'دقائق': 'minutes',
    'ساعة': 'hour',
    'ساعات': 'hours',
  };

  static const Map<String, String> _frWords = {
    'تم': 'Terminé',
    'فشل': 'Échec',
    'خطأ': 'Erreur',
    'نجاح': 'Succès',
    'إضافة': 'Ajouter',
    'حذف': 'Supprimer',
    'تعديل': 'Modifier',
    'حفظ': 'Enregistrer',
    'إلغاء': 'Annuler',
    'عرض': 'Voir',
    'بحث': 'Recherche',
    'المستخدم': 'utilisateur',
    'المنتج': 'produit',
    'المنتجات': 'produits',
    'متجر': 'boutique',
    'الطلب': 'commande',
    'الطلبات': 'commandes',
    'صورة': 'image',
    'فيديو': 'vidéo',
    'ملف': 'fichier',
    'رسالة': 'message',
    'رسائل': 'messages',
    'محادثة': 'discussion',
    'المجموع': 'total',
    'السعر': 'prix',
    'المبلغ': 'montant',
    'الاسم': 'nom',
    'الهاتف': 'téléphone',
    'رقم': 'numéro',
    'المعلومات': 'informations',
    'التفاصيل': 'détails',
    'الحالة': 'statut',
    'التاريخ': 'date',
    'متوفر': 'disponible',
    'غير': 'non',
    'جديد': 'nouveau',
    'مميز': 'à la une',
    'اليوم': 'aujourd’hui',
    'أمس': 'hier',
    'الكل': 'tous',
    'المزيد': 'plus',
    'منذ': 'il y a',
    'يوم': 'jour',
    'أيام': 'jours',
    'دقيقة': 'minute',
    'دقائق': 'minutes',
    'ساعة': 'heure',
    'ساعات': 'heures',
  };
}
