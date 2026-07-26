import 'package:flutter/foundation.dart';
import 'package:flutter_sound/flutter_sound.dart';

/// 音频播放服务
class AudioPlayerService {
  static final AudioPlayerService instance = AudioPlayerService._internal();
  AudioPlayerService._internal();
  
  final FlutterSoundPlayer _player = FlutterSoundPlayer();
  bool _isInitialized = false;
  bool _isPlaying = false;
  String? _currentPlayingUrl;
  
  /// 初始化播放器
  Future<bool> initialize() async {
    if (_isInitialized) return true;
    
    try {
      await _player.openPlayer();
      _isInitialized = true;
      debugPrint('✅ 音频播放器初始化成功');
      return true;
    } catch (e) {
      debugPrint('❌ 音频播放器初始化失败: $e');
      return false;
    }
  }
  
  /// 播放音频
  Future<bool> play(String url) async {
    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) return false;
    }
    
    try {
      // 如果正在播放，先停止
      if (_isPlaying) {
        await stop();
      }
      
      _currentPlayingUrl = url;
      await _player.startPlayer(
        fromURI: url,
        codec: Codec.aacMP4,
        whenFinished: () {
          _isPlaying = false;
          debugPrint('✅ 音频播放完成');
        },
      );
      
      _isPlaying = true;
      debugPrint('▶️ 开始播放音频: $url');
      return true;
    } catch (e) {
      debugPrint('❌ 播放音频失败: $e');
      return false;
    }
  }
  
  /// 停止播放
  Future<void> stop() async {
    if (!_isPlaying) return;
    
    try {
      await _player.stopPlayer();
      _isPlaying = false;
      _currentPlayingUrl = null;
      debugPrint('⏹️ 停止播放音频');
    } catch (e) {
      debugPrint('❌ 停止播放失败: $e');
    }
  }
  
  /// 暂停播放
  Future<void> pause() async {
    if (!_isPlaying) return;
    
    try {
      await _player.pausePlayer();
      debugPrint('⏸️ 暂停播放音频');
    } catch (e) {
      debugPrint('❌ 暂停播放失败: $e');
    }
  }
  
  /// 继续播放
  Future<void> resume() async {
    try {
      await _player.resumePlayer();
      debugPrint('▶️ 继续播放音频');
    } catch (e) {
      debugPrint('❌ 继续播放失败: $e');
    }
  }
  
  /// 是否正在播放
  bool get isPlaying => _isPlaying;
  
  /// 当前播放的 URL
  String? get currentPlayingUrl => _currentPlayingUrl;
  
  /// 释放资源
  void dispose() {
    _player.closePlayer();
    _isInitialized = false;
  }
}