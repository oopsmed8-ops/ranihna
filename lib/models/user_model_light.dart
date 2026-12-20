/// نموذج مستخدم خفيف — للقوائم (followers/following/search)
class UserLight {
  final int id;
  final String name;
  final String avatarUrl;
  final bool isVerified;
  final bool isFollowing;
  final String? profession;
  final String? accountType;
  final String? locationName;

  UserLight({
    required this.id,
    required this.name,
    required this.avatarUrl,
    required this.isVerified,
    this.isFollowing = false,
    this.profession,
    this.accountType,
    this.locationName,
  });

  factory UserLight.fromJson(Map<String, dynamic> j) => UserLight(
        id: _toInt(j['id']),
        name: j['name']?.toString() ?? '',
        avatarUrl: j['avatar_url']?.toString() ?? '',
        isVerified: _toBool(j['is_verified']),
        isFollowing: _toBool(j['is_following']),
        profession: _nullIfEmpty(j['profession']),
        accountType: _nullIfEmpty(j['account_type']),
        locationName: _nullIfEmpty(j['location_name']),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'avatar_url': avatarUrl,
        'is_verified': isVerified,
        'is_following': isFollowing,
        if (profession != null) 'profession': profession,
        if (accountType != null) 'account_type': accountType,
        if (locationName != null) 'location_name': locationName,
      };

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  static bool _toBool(dynamic v) {
    if (v is bool) return v;
    if (v is int) return v == 1;
    if (v is num) return v != 0;
    final s = v?.toString().toLowerCase() ?? '';
    return s == 'true' || s == '1';
  }

  static String? _nullIfEmpty(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }
}