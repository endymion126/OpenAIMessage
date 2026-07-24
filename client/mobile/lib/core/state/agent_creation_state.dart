import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 分身创建状态
class AgentCreationState {
  final String templateId;
  final String name;
  final String tone;
  final String? description;
  final bool learnFromHistory;
  
  AgentCreationState({
    required this.templateId,
    required this.name,
    required this.tone,
    this.description,
    this.learnFromHistory = false,
  });
  
  AgentCreationState copyWith({
    String? templateId,
    String? name,
    String? tone,
    String? description,
    bool? learnFromHistory,
  }) {
    return AgentCreationState(
      templateId: templateId ?? this.templateId,
      name: name ?? this.name,
      tone: tone ?? this.tone,
      description: description ?? this.description,
      learnFromHistory: learnFromHistory ?? this.learnFromHistory,
    );
  }
}

/// Provider
final agentCreationProvider = StateProvider<AgentCreationState?>((ref) => null);