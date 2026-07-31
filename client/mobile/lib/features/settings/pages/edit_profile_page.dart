import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

import '../../../shared/theme/app_theme.dart';
import '../../../core/models/user.dart';
import '../../../core/state/auth_state.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/user_repository.dart';

/// 编辑资料页面
class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  late TextEditingController _nicknameController;
  late TextEditingController _bioController;
  String? _gender;
  String? _birthday;
  List<String> _interests = [];
  String? _avatarUrl;
  File? _avatarFile;
  bool _isLoading = false;
  
  final _picker = ImagePicker();
  final List<String> _genderOptions = ['男', '女', '其他'];
  final List<String> _interestOptions = [
    '阅读', '音乐', '电影', '旅行', '摄影', '美食',
    '运动', '游戏', '绘画', '写作', '编程', '投资',
  ];

  @override
  void initState() {
    super.initState();
    _nicknameController = TextEditingController();
    _bioController = TextEditingController();
    _loadUserProfile();
  }
  
  Future<void> _loadUserProfile() async {
    final repo = UserRepository(ref.read(apiClientProvider));
    final user = await repo.getCurrentUser();
    
    if (user != null && mounted) {
      setState(() {
        _nicknameController.text = user.nickname;
        _bioController.text = user.bio ?? '';
        _gender = user.gender;
        _birthday = user.birthday;
        _interests = user.interests ?? [];
        _avatarUrl = user.avatar;
      });
    }
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.ink),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          '编辑资料',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saveProfile,
            child: Text(
              '保存',
              style: TextStyle(
                color: AppColors.cinnabar,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 头像
            _buildAvatarSection(),
            const SizedBox(height: 24),
            
            // 基本信息
            _buildSection('基本信息', [
              _buildInputField('昵称', _nicknameController, maxLength: 20),
              const SizedBox(height: 16),
              _buildGenderSelector(),
              const SizedBox(height: 16),
              _buildBirthdayPicker(),
            ]),
            
            const SizedBox(height: 24),
            
            // 个人简介
            _buildSection('个人简介', [
              _buildBioInput(),
            ]),
            
            const SizedBox(height: 24),
            
            // 兴趣爱好
            _buildSection('兴趣爱好', [
              _buildInterestTags(),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarSection() {
    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: _changeAvatar,
            child: Stack(
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: AppColors.cinnabar,
                    borderRadius: BorderRadius.circular(50),
                  ),
                  child: _avatarFile != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(50),
                          child: Image.file(_avatarFile!, fit: BoxFit.cover),
                        )
                      : (_avatarUrl != null && _avatarUrl!.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(50),
                              child: Image.network(_avatarUrl!, fit: BoxFit.cover),
                            )
                          : Center(
                              child: Text(
                                _nicknameController.text.isNotEmpty 
                                    ? _nicknameController.text[0] 
                                    : 'U',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 40,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.coral,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '点击更换头像',
            style: TextStyle(fontSize: 12, color: AppColors.ink3),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'serif',
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }

  Widget _buildInputField(String label, TextEditingController controller, {int? maxLength}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: AppColors.ink2)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLength: maxLength,
          decoration: InputDecoration(
            hintText: '请输入$label',
            hintStyle: TextStyle(color: AppColors.ink3, fontSize: 14),
            filled: true,
            fillColor: AppColors.card,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.cinnabar, width: 1.5),
            ),
            counterStyle: TextStyle(fontSize: 11, color: AppColors.ink3),
          ),
          style: TextStyle(fontSize: 15, color: AppColors.ink),
          onChanged: (_) => setState(() {}),
        ),
      ],
    );
  }

  Widget _buildGenderSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('性别', style: TextStyle(fontSize: 13, color: AppColors.ink2)),
        const SizedBox(height: 8),
        Row(
          children: _genderOptions.map((gender) {
            final isSelected = _getGenderValue(gender) == _gender;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _gender = _getGenderValue(gender)),
                child: Container(
                  margin: EdgeInsets.only(right: gender != _genderOptions.last ? 12 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.cinnabar : AppColors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? AppColors.cinnabar : AppColors.line,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      gender,
                      style: TextStyle(
                        fontSize: 14,
                        color: isSelected ? Colors.white : AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  String? _getGenderValue(String label) {
    switch (label) {
      case '男': return 'male';
      case '女': return 'female';
      case '其他': return 'other';
      default: return null;
    }
  }

  String _getGenderLabel(String? value) {
    switch (value) {
      case 'male': return '男';
      case 'female': return '女';
      case 'other': return '其他';
      default: return '';
    }
  }

  Widget _buildBirthdayPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('生日', style: TextStyle(fontSize: 13, color: AppColors.ink2)),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _selectBirthday,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                Text(
                  _birthday ?? '请选择生日',
                  style: TextStyle(
                    fontSize: 15,
                    color: _birthday != null ? AppColors.ink : AppColors.ink3,
                  ),
                ),
                const Spacer(),
                Icon(Icons.calendar_today, size: 18, color: AppColors.ink3),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBioInput() {
    return TextField(
      controller: _bioController,
      maxLines: 4,
      maxLength: 200,
      decoration: InputDecoration(
        hintText: '介绍一下自己吧...',
        hintStyle: TextStyle(color: AppColors.ink3, fontSize: 14),
        filled: true,
        fillColor: AppColors.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.cinnabar, width: 1.5),
        ),
        counterStyle: TextStyle(fontSize: 11, color: AppColors.ink3),
      ),
      style: TextStyle(fontSize: 15, color: AppColors.ink),
    );
  }

  Widget _buildInterestTags() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: _interestOptions.map((interest) {
        final isSelected = _interests.contains(interest);
        return GestureDetector(
          onTap: () {
            setState(() {
              if (isSelected) {
                _interests.remove(interest);
              } else {
                _interests.add(interest);
              }
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.pineSoft : AppColors.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? AppColors.pine : AppColors.line,
              ),
            ),
            child: Text(
              interest,
              style: TextStyle(
                fontSize: 13,
                color: isSelected ? AppColors.pine : AppColors.ink,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _changeAvatar() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('从相册选择'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('拍照'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    
    if (source == null) return;
    
    final pickedFile = await _picker.pickImage(
      source: source,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    
    if (pickedFile != null) {
      setState(() {
        _avatarFile = File(pickedFile.path);
      });
    }
  }

  Future<void> _selectBirthday() async {
    final now = DateTime.now();
    final initialDate = _birthday != null 
        ? DateTime.parse(_birthday!) 
        : DateTime(now.year - 20);
    
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1950),
      lastDate: now,
      locale: const Locale('zh', 'CN'),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.cinnabar,
              onPrimary: Colors.white,
              surface: AppColors.card,
            ),
          ),
          child: child!,
        );
      },
    );
    
    if (date != null) {
      setState(() {
        _birthday = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _saveProfile() async {
    if (_isLoading) return;
    
    setState(() => _isLoading = true);
    
    try {
      final repo = UserRepository(ref.read(apiClientProvider));
      
      // 先上传头像（如果有新头像）
      String? avatarUrl;
      if (_avatarFile != null) {
        avatarUrl = await repo.uploadAvatar(_avatarFile!.path);
      }
      
      // 更新资料
      final success = await repo.updateProfile(
        nickname: _nicknameController.text.trim(),
        avatar: avatarUrl,
        gender: _gender,
        birthday: _birthday,
        bio: _bioController.text.trim(),
        interests: _interests,
      );
      
      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('资料已保存')),
          );
          Navigator.pop(context, true);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('保存失败，请重试')),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}