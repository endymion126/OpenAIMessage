import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../core/models/social_event.dart';
import '../../../core/state/social_event_state.dart';

/// 社交日历页面
/// 
/// 设计稿：19-calendar.html
class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key});

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  DateTime _currentMonth = DateTime.now();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(socialEventProvider.notifier).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final eventState = ref.watch(socialEventProvider);

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            _buildNavbar(),
            Expanded(
              child: eventState.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.cinnabar),
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref.read(socialEventProvider.notifier).refresh(),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildCalendar(eventState),
                            _buildUpcomingTitle(),
                            ...eventState.getUpcomingEvents().map((e) => _buildEventCard(e)).toList(),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavbar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: const Icon(Icons.arrow_back_ios, size: 18, color: AppColors.ink),
          ),
          const Expanded(
            child: Center(
              child: Text(
                '社交日历',
                style: TextStyle(
                  fontFamily: 'NotoSerifSC',
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.pine.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              'AI 自动记录中',
              style: TextStyle(fontSize: 10, color: Color(0xFF4A6A5A)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendar(SocialEventState eventState) {
    final monthEvents = eventState.getEventsForMonth(_currentMonth);

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _buildMonthHeader(),
          const SizedBox(height: 12),
          _buildWeekDays(),
          const SizedBox(height: 4),
          _buildDaysGrid(monthEvents),
          const SizedBox(height: 11),
          _buildLegend(),
        ],
      ),
    );
  }

  Widget _buildMonthHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          '${_currentMonth.year} 年 ${_currentMonth.month} 月',
          style: const TextStyle(
            fontFamily: 'NotoSerifSC',
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        Row(
          children: [
            _buildArrowButton(Icons.arrow_back_ios, _previousMonth),
            const SizedBox(width: 8),
            _buildArrowButton(Icons.arrow_forward_ios, _nextMonth),
          ],
        ),
      ],
    );
  }

  Widget _buildArrowButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Icon(icon, size: 16, color: AppColors.ink2),
    );
  }

  Widget _buildWeekDays() {
    const weekdays = ['一', '二', '三', '四', '五', '六', '日'];
    return Row(
      children: weekdays.map((day) {
        return Expanded(
          child: Center(
            child: Text(
              day,
              style: const TextStyle(fontSize: 10, color: AppColors.ink3),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDaysGrid(List<SocialEvent> events) {
    final daysInMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 0).day;
    final firstDayOfMonth = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final startWeekday = firstDayOfMonth.weekday; // 1=周一, 7=周日
    
    final today = DateTime.now();
    
    // 计算总格子数（6行）
    final totalCells = 42;
    
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        childAspectRatio: 1,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemCount: totalCells,
      itemBuilder: (context, index) {
        // 计算日期
        final day = index - (startWeekday - 1) + 1;
        
        if (day < 1 || day > daysInMonth) {
          String dimDay = '';
          if (day < 1) {
            // 上月日期
            final prevMonth = DateTime(_currentMonth.year, _currentMonth.month, 0);
            dimDay = '${prevMonth.day + day}';
          } else {
            // 下月日期
            dimDay = '${day - daysInMonth}';
          }
          
          return Center(
            child: Text(
              dimDay,
              style: TextStyle(
                fontSize: 13.5,
                color: AppColors.ink3.withValues(alpha: 0.3),
              ),
            ),
          );
        }
        
        final date = DateTime(_currentMonth.year, _currentMonth.month, day);
        final isToday = date.year == today.year && 
                        date.month == today.month && 
                        date.day == today.day;
        final dayEvents = events.where((e) {
          return e.eventDate.year == date.year &&
                 e.eventDate.month == date.month &&
                 e.eventDate.day == date.day;
        }).toList();
        
        return _buildDayCell(day, isToday, dayEvents);
      },
    );
  }

  Widget _buildDayCell(int day, bool isToday, List<SocialEvent> events) {
    Color? dotColor;
    if (events.isNotEmpty) {
      // 优先级：生日 > 里程碑 > 活动 > 提醒
      final sortedEvents = List<SocialEvent>.from(events);
      sortedEvents.sort((a, b) {
        final order = {
          SocialEventType.birthday: 0,
          SocialEventType.milestone: 1,
          SocialEventType.activity: 2,
          SocialEventType.reminder: 3,
        };
        return order[a.type]!.compareTo(order[b.type]!);
      });
      dotColor = sortedEvents.first.type.color;
    }
    
    return Container(
      decoration: BoxDecoration(
        color: isToday ? AppColors.ink : null,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$day',
            style: TextStyle(
              fontSize: 13.5,
              color: isToday ? AppColors.paper : AppColors.ink2,
              fontWeight: events.isNotEmpty ? FontWeight.w600 : null,
            ),
          ),
          if (dotColor != null)
            Container(
              width: 5,
              height: 5,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                color: dotColor,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildLegendItem('生日', const Color(0xFFD97B6C)),
        const SizedBox(width: 14),
        _buildLegendItem('重要事项', const Color(0xFFE8A050)),
        const SizedBox(width: 14),
        _buildLegendItem('活动', const Color(0xFF7B9B8A)),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(7),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: AppColors.ink2),
        ),
      ],
    );
  }

  Widget _buildUpcomingTitle() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(22, 18, 22, 10),
      child: Text(
        '即将到来的日子',
        style: TextStyle(
          fontFamily: 'NotoSerifSC',
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
    );
  }

  Widget _buildEventCard(SocialEvent event) {
    final isBirthday = event.type == SocialEventType.birthday;
    
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: isBirthday 
            ? const LinearGradient(
                colors: [Color(0xFFFFF8EC), Color(0xFFFDEFD9)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: isBirthday ? null : Colors.white,
        border: Border.all(
          color: isBirthday ? AppColors.gold : AppColors.line,
          width: isBirthday ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDateBadge(event),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        event.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: isBirthday ? const Color(0xFF7A5E22) : AppColors.ink,
                        ),
                      ),
                    ),
                    if (event.isAIExtracted)
                      Container(
                        margin: const EdgeInsets.only(left: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: AppColors.pine.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'AI 从对话提取',
                          style: TextStyle(fontSize: 9.5, color: Color(0xFF4A6A5A)),
                        ),
                      ),
                  ],
                ),
                if (event.description != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      event.description!,
                      style: const TextStyle(fontSize: 11.5, color: AppColors.ink2, height: 1.55),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(
                    '来源：${event.source}',
                    style: const TextStyle(fontSize: 10, color: AppColors.ink3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _buildActionButtons(event),
        ],
      ),
    );
  }

  Widget _buildDateBadge(SocialEvent event) {
    final isBirthday = event.type == SocialEventType.birthday;
    
    return Container(
      width: 46,
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
      decoration: BoxDecoration(
        color: AppColors.paper2,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            '${event.eventDate.day}',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w600,
              color: isBirthday ? AppColors.cinnabar : AppColors.ink,
              height: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            event.getRelativeDateText(),
            style: const TextStyle(fontSize: 9.5, color: AppColors.ink3),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(SocialEvent event) {
    if (event.type == SocialEventType.birthday) {
      return Column(
        children: [
          _buildButton('看草稿', isPrimary: true),
          const SizedBox(height: 7),
          _buildButton('授权代送', isPrimary: false),
        ],
      );
    } else if (event.type == SocialEventType.activity) {
      return _buildButton('详情', isPrimary: false, color: AppColors.pine);
    } else if (event.type == SocialEventType.milestone) {
      return _buildButton('预览卡片', isPrimary: false, color: AppColors.pine);
    } else {
      return _buildButton('改日期', isPrimary: false);
    }
  }

  Widget _buildButton(String text, {required bool isPrimary, Color? color}) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isPrimary ? AppColors.cinnabar : (color ?? AppColors.ink).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(999),
          border: isPrimary ? null : Border.all(color: color ?? AppColors.line),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11.5,
            color: isPrimary ? Colors.white : (color ?? AppColors.ink2),
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  void _previousMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
    });
  }
}
