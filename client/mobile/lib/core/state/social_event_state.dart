import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/social_event.dart';
import '../network/social_event_repository.dart';

/// 社交事件状态
class SocialEventState {
  final List<SocialEvent> events;
  final bool isLoading;
  final String? error;

  const SocialEventState({
    this.events = const [],
    this.isLoading = false,
    this.error,
  });

  SocialEventState copyWith({
    List<SocialEvent>? events,
    bool? isLoading,
    String? error,
  }) {
    return SocialEventState(
      events: events ?? this.events,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  /// 获取指定月份的事件
  List<SocialEvent> getEventsForMonth(DateTime month) {
    return events.where((e) {
      return e.eventDate.year == month.year && e.eventDate.month == month.month;
    }).toList();
  }

  /// 获取指定日期的事件
  List<SocialEvent> getEventsForDate(DateTime date) {
    return events.where((e) {
      return e.eventDate.year == date.year &&
             e.eventDate.month == date.month &&
             e.eventDate.day == date.day;
    }).toList();
  }

  /// 获取即将到来的事件（未来30天）
  List<SocialEvent> getUpcomingEvents() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final future = today.add(const Duration(days: 30));
    
    final upcoming = events.where((e) {
      final eventDay = DateTime(e.eventDate.year, e.eventDate.month, e.eventDate.day);
      return eventDay.isAfter(today) && eventDay.isBefore(future);
    }).toList();
    
    upcoming.sort((a, b) => a.eventDate.compareTo(b.eventDate));
    return upcoming;
  }
}

/// 社交事件Provider
final socialEventProvider = StateNotifierProvider<SocialEventNotifier, SocialEventState>(
  (ref) => SocialEventNotifier(ref.watch(socialEventRepositoryProvider)),
);

/// 社交事件状态管理
class SocialEventNotifier extends StateNotifier<SocialEventState> {
  final SocialEventRepository _repository;

  SocialEventNotifier(this._repository) : super(const SocialEventState());

  /// 加载事件
  Future<void> load() async {
    state = state.copyWith(isLoading: true);

    try {
      final events = await _repository.getEvents();
      state = SocialEventState(events: events, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// 刷新
  Future<void> refresh() async {
    await load();
  }

  /// 添加事件
  Future<void> addEvent(SocialEvent event) async {
    try {
      final newEvent = await _repository.createEvent(event);
      state = state.copyWith(events: [...state.events, newEvent]);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  /// 更新事件
  Future<void> updateEvent(SocialEvent event) async {
    try {
      await _repository.updateEvent(event);
      state = state.copyWith(
        events: state.events.map((e) => e.id == event.id ? event : e).toList(),
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  /// 删除事件
  Future<void> deleteEvent(String eventId) async {
    try {
      await _repository.deleteEvent(eventId);
      state = state.copyWith(
        events: state.events.where((e) => e.id != eventId).toList(),
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}