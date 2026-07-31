import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../core/state/auth_state.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/user_repository.dart';

/// 设置页面
/// 设计稿：26-settings.html
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  Map<String, dynamic>? _userData;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final repo = UserRepository(ref.read(apiClientProvider));
    final response = await repo.getCurrentUser();
    
    if (response != null && mounted) {
      setState(() {
        _userData = {
          'id': response.id,
          'nickname': response.nickname,
          'avatar': response.avatar,
          'phone': response.phone,
          'gender': response.gender,
          'birthday': response.birthday,
          'bio': response.bio,
          'interests': response.interests,
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  children: [
                    _buildProfileCard(context),
                    const SizedBox(height: 20),
                    _buildSection('账号与安全', [
                      _buildMenuItem(
                        icon: '🔑',
                        iconBg: AppColors.coral,
                        title: '大模型密钥管理',
                        subtitle: '管理你的 AI API Key',
                        onTap: () => context.push('/byok-config'),
                      ),
                    ]),
                    const SizedBox(height: 20),
                    _buildSection('其他', [
                      _buildMenuItem(
                        icon: '📋',
                        iconBg: AppColors.ink3,
                        title: '用户协议与隐私政策',
                        onTap: () => _showComingSoon(context),
                      ),
                      _buildMenuItem(
                        icon: '❓',
                        iconBg: AppColors.ink3,
                        title: '帮助与反馈',
                        onTap: () => _showComingSoon(context),
                      ),
                    ]),
                    const SizedBox(height: 24),
                    _buildLogoutButton(context),
                    const SizedBox(height: 20),
                    _buildVersion(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
      child: const Row(
        children: [
          Text(
            '我的',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context) {
    final nickname = _userData?['nickname'] ?? '用户';
    final avatar = _userData?['avatar'] as String?;
    final phone = _userData?['phone'] as String? ?? '';
    final initial = nickname.isNotEmpty ? nickname[0] : 'U';

    return GestureDetector(
      onTap: () async {
        await context.push('/profile/edit');
        _loadUserProfile();
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.card, AppColors.cream],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.cinnabar,
                borderRadius: BorderRadius.circular(32),
              ),
              child: avatar != null && avatar.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: Image.network(
                        avatar,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(
                            initial,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    )
                  : Center(
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nickname,
                    style: const TextStyle(
                      fontFamily: 'serif',
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (phone.isNotEmpty)
                    Text(
                      phone,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.ink2,
                      ),
                    ),
                ],
              ),
            ),
            const Text(
              '编辑 →',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.ink3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.ink3,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildMenuItem({
    required String icon,
    required Color iconBg,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: iconBg.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(child: Text(icon, style: const TextStyle(fontSize: 16))),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.ink,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.ink3,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.ink3, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context) {
    return GestureDetector(
      onTap: () => _showLogoutDialog(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: const Color(0xFFF0C8B8)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Center(
          child: Text(
            '退出登录',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: AppColors.cinnabar,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVersion() {
    return const Center(
      child: Text(
        'AIMessage v1.0.0',
        style: TextStyle(
          fontSize: 12,
          color: AppColors.ink3,
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('功能开发中，敬请期待')),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text('退出登录'),
        content: const Text('确定要退出当前账号吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('取消', style: TextStyle(color: AppColors.ink2)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(authStateProvider.notifier).logout();
              context.go('/welcome');
            },
            child: Text('确定', style: TextStyle(color: AppColors.cinnabar)),
          ),
        ],
      ),
    );
  }
}