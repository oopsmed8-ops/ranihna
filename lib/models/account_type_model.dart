class AccountType {
  final String key;
  final String label;
  final String icon;

  const AccountType({
    required this.key,
    required this.label,
    required this.icon,
  });
}

const List<AccountType> kAccountTypes = [
  AccountType(key: '', label: 'لا شيء', icon: '🚫'),
  AccountType(key: 'employee', label: 'موظف', icon: '💼'),
  AccountType(key: 'student', label: 'طالب', icon: '🎓'),
  AccountType(key: 'freelancer', label: 'عامل حر', icon: '💻'),
  AccountType(key: 'other', label: 'أخرى', icon: '🔷'),
];

AccountType? accountTypeByKey(String? key) {
  if (key == null) return null;
  try {
    return kAccountTypes.firstWhere((t) => t.key == key);
  } catch (_) {
    return null;
  }
}

String accountTypeLabel(String? key) {
  if (key == null || key.isEmpty) return '—';
  return accountTypeByKey(key)?.label ?? key;
}

String accountTypeIcon(String? key) {
  if (key == null || key.isEmpty) return '🚫';
  return accountTypeByKey(key)?.icon ?? '🔷';
}