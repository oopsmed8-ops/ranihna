class AppConstants {
  // GitHub config
  static const String githubConfigUrl =
      'https://raw.githubusercontent.com/Med0112/www/main/config.json';

  // Server (يُحدَّث من GitHub)
  static String serverUrl = '';

  // ============ Endpoints ============
  static const String epTest = '/healthz';
  static const String epLogin = '/api/login';
  static const String epRegister = '/api/register';
  static const String epUsers = '/api/users';
  static const String epCompanies = '/api/companies';

  // Repair
  static const String epRepairServices = '/api/repair/services';
  static const String epRepairRequest = '/api/repair/request';
  static const String epRepairRequestsByUser = '/api/repair/requests';
  static const String epRepairAll = '/api/repair/all';
  static const String epRepairStats = '/api/repair/stats';
  static const String epRepairServicesAdd = '/api/repair/services/add';
  static const String epRepairServicesUpdate = '/api/repair/services/update';
  static const String epRepairServicesDelete = '/api/repair/services/delete';

  // Orders
  static const String epOrders = '/api/orders';
  static const String epOrdersStats = '/api/orders/stats';
  static const String epInstallmentRequest = '/api/installment/request';

  // Stats
  static const String epProductsStats = '/api/products/stats';
  static const String epAnalyticsStats = '/api/analytics/stats';

  // Tracking
  static const String epTrackClick = '/api/track/click';
  static const String epTrackScreen = '/api/track/screen';
  static const String epTrackEvent = '/api/track/event';
  static const String epTrackSession = '/api/track/session';

  // Admin - Products
  static const String epProductsAdd = '/api/products/add';
  static const String epProductsUpdate = '/api/products/update';
  static const String epProductsDelete = '/api/products/delete';
  static const String epProductsToggleFeatured =
      '/api/products/toggle-featured';
  static const String epProductsReorder = '/api/products/reorder';

  // Admin - Sections
  static const String epSections = '/api/home/sections';
  static const String epSectionsActive = '/api/home/sections/active';
  static const String epSectionsAdd = '/api/home/sections/add';
  static const String epSectionsUpdate = '/api/home/sections/update';
  static const String epSectionsDelete = '/api/home/sections/delete';
  static const String epSectionsReorder = '/api/home/sections/reorder';

  // Admin - Ads
  static const String epAdsAdd = '/api/ads/add';
  static const String epAdsUpdate = '/api/ads/update';
  static const String epAdsToggle = '/api/ads/toggle';
  static const String epAdsDelete = '/api/ads/delete';

  // Upload
  static const String epUpload = '/api/upload';

  // ============ Notifications ✅ NEW ============
  static const String epNotifications = '/api/notifications';
  static const String epNotificationsUnread = '/api/notifications/unread';
  static const String epNotificationsRead = '/api/notifications/read';
  static const String epNotificationsReadAll = '/api/notifications/read-all';
  static const String epNotificationsDelete = '/api/notifications/delete';
  static const String epNotificationsClear = '/api/notifications/clear';

  // ============ Chat ✅ NEW ============
  static const String epChatConversations = '/api/chat/conversations';
  static const String epChatConversationsStart =
      '/api/chat/conversations/start';
  static const String epChatMessagesSend = '/api/chat/messages/send';
  static const String epChatMessagesRead = '/api/chat/messages/read';
  static const String epChatUnread = '/api/chat/unread';
  static const String epChatSearch = '/api/chat/search';

  // ============ Helpers ============
  static String full(String endpoint) => '$serverUrl$endpoint';

  // ============ Session Keys ============
  static const String kFirstTime = 'first_time';
  static const String kIsLoggedIn = 'is_logged_in';
  static const String kUserId = 'user_id';
  static const String kUserName = 'user_name';
  static const String kUserPhone = 'user_phone';
  static const String kUserCompany = 'user_company';
  static const String kCompanyCode = 'company_code';
  static const String kUserRole = 'user_role';
  static const String kUserVerified = 'user_verified';
  static const String kDeviceId = 'device_id';
  static const String kServerUrl = 'server_url';
  static const String kDarkMode = 'dark_mode';
  static const String kSoundEnabled = 'sound_enabled';
  static const String kLanguage = 'language';
}