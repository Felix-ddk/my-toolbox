import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/week_utils.dart';
import 'diary_db.dart';
import 'weekly_goals_page.dart';
import 'weekly_summary_page.dart';
import 'yearly_summary_page.dart';

/// 早起日记：每天一页，励志语句 + 自由记录 + 周目标 + 周日/年末总结入口
class DiaryPage extends StatefulWidget {
  const DiaryPage({super.key});

  @override
  State<DiaryPage> createState() => _DiaryPageState();
}

class _DiaryPageState extends State<DiaryPage> {
  static const int _baseIndex = 1000000;

  final PageController _pageController = PageController(initialPage: _baseIndex);
  late DateTime _today;

  @override
  void initState() {
    super.initState();
    _today = DateUtils.dateOnly(DateTime.now());
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  DateTime _dayOfIndex(int index) => _today.add(Duration(days: index - _baseIndex));

  String _dateOfIndex(int index) => DateFormat('yyyy-MM-dd').format(_dayOfIndex(index));

  Future<void> _pickDate() async {
    final current = _dayOfIndex(_pageController.page!.round());
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2035, 12, 31),
      helpText: '选择日期',
      cancelText: '取消',
      confirmText: '确定',
    );
    if (picked == null) return;
    final target = DateUtils.dateOnly(picked);
    final targetIndex = _baseIndex + target.difference(_today).inDays;
    _pageController.animateToPage(
      targetIndex,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemBuilder: (context, index) => _DayView(
              key: ValueKey(_dateOfIndex(index)),
              day: _dayOfIndex(index),
              date: _dateOfIndex(index),
              isFuture: _dayOfIndex(index).isAfter(_today),
              isToday: _dayOfIndex(index) == _today,
              onPickDate: _pickDate,
            ),
          ),
        ),
      ],
    );
  }
}

/// 单日视图
class _DayView extends StatefulWidget {
  final DateTime day;
  final String date;
  final bool isFuture;
  final bool isToday;
  final VoidCallback onPickDate;

  const _DayView({
    super.key,
    required this.day,
    required this.date,
    required this.isFuture,
    required this.isToday,
    required this.onPickDate,
  });

  @override
  State<_DayView> createState() => _DayViewState();
}

class _DayViewState extends State<_DayView> with AutomaticKeepAliveClientMixin {
  final _diaryController = TextEditingController();
  Timer? _saveTimer;
  String _quote = '';
  String _goalsContent = '';
  bool _loaded = false;

  static const _weekdayLabels = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

  bool get _isSunday => widget.day.weekday == DateTime.sunday;
  bool get _isYearEnd => widget.day.month == 12 && widget.day.day == 31;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _diaryController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final db = DiaryDb.instance;
    final content = await db.getDiary(widget.date);
    final quote = await db.randomQuote();
    final goals = await db.getWeeklyGoals(widget.day.year, WeekUtils.weekOfYear(widget.day));
    if (!mounted) return;
    setState(() {
      _diaryController.text = content;
      _quote = quote;
      _goalsContent = goals?.content ?? '';
      _loaded = true;
    });
  }

  void _onDiaryChanged(String text) {
    if (widget.isFuture) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), () async {
      await DiaryDb.instance.saveDiary(widget.date, text);
    });
  }

  void _openWeeklySummary() {
    final (year, week) = (widget.day.year, WeekUtils.weekOfYear(widget.day));
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => WeeklySummaryPage(year: year, week: week),
    ));
  }

  void _openNextWeekGoals() {
    final (year, week) = WeekUtils.nextWeek(widget.day.year, WeekUtils.weekOfYear(widget.day));
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => WeeklyGoalsPage(year: year, week: week),
    ));
  }

  void _openYearlySummary() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => YearlySummaryPage(year: widget.day.year),
    ));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (!_loaded) {
      return const SizedBox.shrink();
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.lg),
      children: [
        _buildDateRow(),
        if (_goalsContent.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _buildGoalsCard(),
        ],
        const SizedBox(height: AppSpacing.md),
        _buildQuoteCard(),
        if (_isSunday || _isYearEnd) ...[
          const SizedBox(height: AppSpacing.md),
          _buildSummaryEntries(),
        ],
        const SizedBox(height: AppSpacing.md),
        _buildDiaryCard(),
        if (widget.isFuture)
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              '未来日期不能记录，向右滑返回今天',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppTextStyle.sizeSm,
                color: AppColors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDateRow() {
    final label = '${widget.day.month}月${widget.day.day}日';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label, style: AppTextStyle.pageTitle),
        const SizedBox(width: AppSpacing.sm),
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            _weekdayLabels[widget.day.weekday - 1],
            style: AppTextStyle.caption,
          ),
        ),
        const Spacer(),
        if (widget.isToday)
          Container(
            margin: const EdgeInsets.only(right: AppSpacing.sm, bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: AppRadius.circular(AppRadius.md),
            ),
            child: const Text(
              '今天',
              style: TextStyle(fontSize: AppTextStyle.sizeXs, color: AppColors.primary),
            ),
          ),
        Material(
          color: AppColors.card,
          borderRadius: AppRadius.circular(AppRadius.md),
          child: InkWell(
            onTap: widget.onPickDate,
            borderRadius: AppRadius.circular(AppRadius.md),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                borderRadius: AppRadius.circular(AppRadius.md),
                boxShadow: AppTextStyle.cardShadow,
              ),
              child: const Icon(Icons.calendar_month_outlined, size: 20, color: AppColors.primary),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGoalsCard() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: AppRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '【本周最高目标】',
            style: TextStyle(
              fontSize: AppTextStyle.sizeMd,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '本周我要全力实现的3～5个最高目标是：',
            style: const TextStyle(
              fontSize: AppTextStyle.sizeSm,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _goalsContent,
            style: const TextStyle(
              fontSize: AppTextStyle.sizeMd,
              height: 1.5,
              color: AppColors.textMain,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuoteCard() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppRadius.circular(AppRadius.lg),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.format_quote, color: Colors.white70, size: 28),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              '“$_quote”',
              style: const TextStyle(
                fontSize: AppTextStyle.sizeMd,
                height: 1.5,
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryEntries() {
    return Row(
      children: [
        if (_isSunday) ...[
          Expanded(
            child: _SummaryButton(
              icon: Icons.assignment_outlined,
              label: '本周总结',
              color: AppColors.primary,
              onTap: _openWeeklySummary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: _SummaryButton(
              icon: Icons.flag_outlined,
              label: '制定下周最高目标',
              color: AppColors.primaryDark,
              onTap: _openNextWeekGoals,
            ),
          ),
        ],
        if (_isYearEnd) ...[
          Expanded(
            child: _SummaryButton(
              icon: Icons.emoji_events_outlined,
              label: '${widget.day.year}年度总结',
              color: AppColors.primaryDark,
              onTap: _openYearlySummary,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDiaryCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.card,
        boxShadow: AppTextStyle.cardShadow,
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('今日记录', style: TextStyle(
            fontSize: AppTextStyle.sizeLg,
            fontWeight: FontWeight.w600,
            color: AppColors.textMain,
          )),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _diaryController,
            readOnly: widget.isFuture,
            maxLines: null,
            minLines: 8,
            style: AppTextStyle.body,
            onChanged: _onDiaryChanged,
            decoration: InputDecoration(
              hintText: widget.isFuture
                  ? '未来日期不能记录'
                  : '写下今天的想法、计划、感悟…（自动保存）',
              hintStyle: AppTextStyle.caption,
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(
                borderRadius: AppRadius.circular(AppRadius.md),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(AppSpacing.md),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _SummaryButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: AppRadius.card,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.card,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: AppRadius.card,
            boxShadow: AppTextStyle.cardShadow,
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                label,
                style: TextStyle(
                  fontSize: AppTextStyle.sizeSm,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
