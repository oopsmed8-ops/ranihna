import 'package:flutter/material.dart';
import '../models/user_model_light.dart';
import '../services/social_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/app_empty.dart';
import '../widgets/common/app_error.dart';
import '../widgets/common/app_loader.dart';
import '../widgets/social/user_list_tile.dart';

class FollowingScreen extends StatefulWidget {
  final int userId;
  final String? userName;

  const FollowingScreen({
    super.key,
    required this.userId,
    this.userName,
  });

  @override
  State<FollowingScreen> createState() => _FollowingScreenState();
}

class _FollowingScreenState extends State<FollowingScreen> {
  List<UserLight> _following = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final list = await SocialService.fetchFollowing(widget.userId);

    if (!mounted) return;
    setState(() {
      _following = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          widget.userName != null
              ? 'يتابع ${widget.userName}'
              : 'يتابع',
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
            tooltip: 'تحديث',
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const AppLoader()
            : _error != null
                ? AppError(message: _error!, onRetry: _load)
                : _following.isEmpty
                    ? _buildEmpty()
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: _following.length,
                          itemBuilder: (_, i) => UserListTile(
                            user: _following[i].toMap(),
                            showFollowButton: true,
                            showChatButton: true,
                          ),
                        ),
                      ),
      ),
    );
  }

  Widget _buildEmpty() {
    return ListView(
      children: const [
        SizedBox(height: 100),
        AppEmpty(
          message: '📭 لا يتابع أحداً بعد',
          icon: Icons.person_add_alt_1_rounded,
        ),
      ],
    );
  }
}