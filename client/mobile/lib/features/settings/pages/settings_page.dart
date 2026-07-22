import 'package:flutter/material.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: ListView(
        children: [
          _buildProfileSection(),
          const Divider(height: 32),
          _buildMenuSection('账号与安全', [
            _MenuItem('账号安全', Icons.security, () {}),
            _MenuItem('大模型密钥管理', Icons.key, () {}),
            _MenuItem('订阅与额度', Icons.card_membership, () {}),
          ]),
          _buildMenuSection('分身与 AI', [
            _MenuItem('默认托管规则', Icons.smart_toy, () {}),
            _MenuItem('安全护栏设置', Icons.shield, () {}),
            _MenuItem('关键词守望', Icons.bookmark, () {}),
          ]),
          _buildMenuSection('隐私', [
            _MenuItem('隐私设置', Icons.lock, () {}),
            _MenuItem('相册权限', Icons.photo_library, () {}),
          ]),
          _buildMenuSection('通知', [
            _MenuItem('通知设置', Icons.notifications, () {}),
          ]),
        ],
      ),
    );
  }
  
  Widget _buildProfileSection() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFFFDF8F3), Colors.grey[50]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFD4483A),
              borderRadius: BorderRadius.circular(32),
            ),
            child: const Center(
              child: Text('澄', style: TextStyle(color: Colors.white, fontSize: 24)),
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('澄', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                SizedBox(height: 4),
                Text('Pro 会员', style: TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Colors.grey),
        ],
      ),
    );
  }
  
  Widget _buildMenuSection(String title, List<_MenuItem> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        ),
        ...items.map((item) => ListTile(
          leading: Icon(item.icon, color: const Color(0xFFD4944A)),
          title: Text(item.title),
          trailing: const Icon(Icons.chevron_right, color: Colors.grey),
          onTap: item.onTap,
        )),
      ],
    );
  }
}

class _MenuItem {
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  
  _MenuItem(this.title, this.icon, this.onTap);
}