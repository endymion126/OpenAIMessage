import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// 录音服务
class AudioRecorderService {
  static final AudioRecorderService instance = AudioRecorderService._internal();
  AudioRecorderService._internal();
  
  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  bool _isInitialized = false;
  bool _isRecording = false;
  String? _currentRecordingPath;
  
  /// 初始化录音器
  Future<bool> initialize() async {
    if (_isInitialized) return true;
    
    try {
      // 申请录音权限
      final permission = await Permission.microphone.request();
      if (!permission.isGranted) {
        debugPrint('❌ 录音权限被拒绝');
        return false;
      }
      
      // 打开录音器
      await _recorder.openRecorder();
      _isInitialized = true;
      debugPrint('✅ 录音器初始化成功');
      return true;
    } catch (e) {
      debugPrint('❌ 录音器初始化失败: $e');
      return false;
    }
  }
  
  /// 开始录音
  Future<String?> startRecording() async {
    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) return null;
    }
    
    if (_isRecording) {
      debugPrint('⚠️ 已在录音中');
      return null;
    }
    
    try {
      // 生成文件路径
      final directory = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      _currentRecordingPath = '${directory.path}/audio_$timestamp.m4a';
      
      // 开始录音（AAC 格式，128kbps）
      await _recorder.startRecorder(
        toFile: _currentRecordingPath,
        codec: Codec.aacMP4,
        bitRate: 128000,
        sampleRate: 44100,
        numChannels: 1,
      );
      
      _isRecording = true;
      debugPrint('🎤 开始录音: $_currentRecordingPath');
      return _currentRecordingPath;
    } catch (e) {
      debugPrint('❌ 开始录音失败: $e');
      return null;
    }
  }
  
  /// 停止录音并返回文件路径
  Future<String?> stopRecording() async {
    if (!_isRecording) return null;
    
    try {
      await _recorder.stopRecorder();
      _isRecording = false;
      debugPrint('✅ 录音完成: $_currentRecordingPath');
      return _currentRecordingPath;
    } catch (e) {
      debugPrint('❌ 停止录音失败: $e');
      return null;
    }
  }
  
  /// 取消录音
  Future<void> cancelRecording() async {
    if (!_isRecording) return;
    
    try {
      await _recorder.stopRecorder();
      _isRecording = false;
      
      // 删除临时文件
      if (_currentRecordingPath != null) {
        final file = File(_currentRecordingPath!);
        if (await file.exists()) {
          await file.delete();
          debugPrint('🗑️ 已删除录音文件');
        }
      }
      
      _currentRecordingPath = null;
    } catch (e) {
      debugPrint('❌ 取消录音失败: $e');
    }
  }
  
  /// 是否正在录音
  bool get isRecording => _isRecording;
  
  /// 释放资源
  void dispose() {
    _recorder.closeRecorder();
    _isInitialized = false;
  }
}