import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/empty_state.dart';
import 'expense_db.dart';

/// 记账助手：每天一页，左右滑切换日期，顶部本月累计
class ExpensePage extends StatefulWidget {
  const ExpensePage({super.key});

  @override
  State<ExpensePage> createState() => _ExpensePageState();
}

class _ExpensePageState extends State<ExpensePage> {
  static const int _baseIndex = 1000000;

  final PageController _pageController = PageController(initialPage: _baseIndex);
  final ExpenseDb _db = ExpenseDb.instance;

  late DateTime _today;
  late String _currentMonth; // yyyy-MM
  List<ExpenseRecord> _monthRecords = [];
  double _monthTotal = 0;

  @override
  void initState() {
    super.initState();
    _today = DateUtils.dateOnly(DateTime.now());
    _currentMonth = _monthOf(_today);
    _loadMonth();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String _monthOf(DateTime d) => DateFormat('yyyy-MM').format(d);

  String _dateOfIndex(int index) {
    final date = _today.add(Duration(days: index - _baseIndex));
    return DateFormat('yyyy-MM-dd').format(date);
  }

  DateTime _dayOfIndex(int index) =>
      _today.add(Duration(days: index - _baseIndex));

  Future<void> _loadMonth() async {
    final records = await _db.getByMonth(_currentMonth);
    if (!mounted) return;
    setState(() {
      _monthRecords = records;
      _monthTotal = records.fold(0, (sum, r) => sum + r.amount);
    });
  }

  Future<void> _refresh({required String newMonth, bool force = false}) async {
    if (newMonth != _currentMonth || force) {
      _currentMonth = newMonth;
      await _loadMonth();
    }
  }

  Future<void> _addRecord(String date, ExpenseChannel channel) async {
    final amount = await _showAmountDialog(channel);
    if (amount == null || amount <= 0) return;
    await _db.insert(date: date, channel: channel, amount: amount);
    final day = DateTime.parse(date);
    await _refresh(newMonth: _monthOf(day), force: true);
  }

  Future<double?> _showAmountDialog(ExpenseChannel channel) async {
    final controller = TextEditingController();
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(
              channel == ExpenseChannel.wechat ? Icons.wechat : Icons.account_balance,
              color: channel == ExpenseChannel.wechat ? AppColors.wechat : AppColors.bank,
              size: 22,
            ),
            const SizedBox(width: AppSpacing.sm),
            Text('${channel.label} · 记一笔', style: AppTextStyle.sectionTitle),
          ],
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: AppTextStyle.amount,
          decoration: const InputDecoration(
            prefixText: '¥ ',
            prefixStyle: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
            hintText: '输入金额',
            border: UnderlineInputBorder(),
          ),
          onSubmitted: (v) => _submit(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () => _submit(ctx, controller.text),
            child: const Text('确认'),
          ),
        ],
      ),
    );
    return result;
  }

  void _submit(BuildContext ctx, String text) {
    final amount = double.tryParse(text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        const SnackBar(content: Text('请输入有效金额')),
      );
      return;
    }
    Navigator.pop(ctx, amount);
  }

  Future<void> _removeRecord(ExpenseRecord record) async {
    final ok = await showConfirmDialog(
      context,
      title: '删除这笔记录？',
      content: '${record.channel.label} ¥${record.amount.toStringAsFixed(2)}',
      confirmText: '删除',
      danger: true,
    );
    if (!ok) return;
    await _db.delete(record.id!);
    final day = DateTime.parse(record.date);
    await _refresh(newMonth: _monthOf(day), force: true);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildMonthBanner(),
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              final month = _monthOf(_dayOfIndex(index));
              _refresh(newMonth: month);
            },
            itemBuilder: (context, index) => _DayView(
              key: ValueKey(_dateOfIndex(index)),
              date: _dateOfIndex(index),
              day: _dayOfIndex(index),
              records: _monthRecords
                  .where((r) => r.date == _dateOfIndex(index))
                  .toList(),
              isFuture: _dayOfIndex(index).isAfter(_today),
              isToday: _dayOfIndex(index) == _today,
              onAddWechat: () => _addRecord(_dateOfIndex(index), ExpenseChannel.wechat),
              onAddBank: () => _addRecord(_dateOfIndex(index), ExpenseChannel.bank),
              onRemove: _removeRecord,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMonthBanner() {
    final monthText = DateFormat('yyyy年M月').format(DateTime.parse('$_currentMonth-01'));
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
      child: Container(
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
              color: AppColors.primary.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  monthText,
                  style: const TextStyle(
                    fontSize: AppTextStyle.sizeSm,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '本月累计',
                  style: const TextStyle(
                    fontSize: AppTextStyle.sizeMd,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            Text(
              '¥ ${_monthTotal.toStringAsFixed(2)}',
              style: const TextStyle(
                fontSize: 26,
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 单日视图：渠道入口 + 当日记录列表
class _DayView extends StatelessWidget {
  final String date;
  final DateTime day;
  final List<ExpenseRecord> records;
  final bool isFuture;
  final bool isToday;
  final VoidCallback onAddWechat;
  final VoidCallback onAddBank;
  final Future<void> Function(ExpenseRecord) onRemove;

  const _DayView({
    super.key,
    required this.date,
    required this.day,
    required this.records,
    required this.isFuture,
    required this.isToday,
    required this.onAddWechat,
    required this.onAddBank,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('M月d日').format(day);
    final weekday = const ['周一', '周二', '周三', '周四', '周五', '周六', '周日'][day.weekday - 1];
    final total = records.fold<double>(0, (sum, r) => sum + r.amount);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(dateLabel, style: AppTextStyle.pageTitle),
              const SizedBox(width: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(weekday, style: AppTextStyle.caption),
              ),
              const Spacer(),
              if (isToday)
                Container(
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
              Text(
                '¥ ${total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: AppTextStyle.sizeXl,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMain,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
          child: Row(
            children: [
              Expanded(child: _ChannelButton(
                label: ExpenseChannel.wechat.label,
                icon: Icons.wechat,
                color: AppColors.wechat,
                enabled: !isFuture,
                onTap: onAddWechat,
              )),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: _ChannelButton(
                label: ExpenseChannel.bank.label,
                icon: Icons.account_balance,
                color: AppColors.bank,
                enabled: !isFuture,
                onTap: onAddBank,
              )),
            ],
          ),
        ),
        if (isFuture)
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.sm),
            child: Text('未来日期不能记账，向左滑返回今天', style: TextStyle(
              fontSize: AppTextStyle.sizeSm,
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
            )),
          ),
        Expanded(
          child: records.isEmpty
              ? const EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: '这一天还没有记录',
                  subtitle: '选择上方渠道，输入金额即可记一笔',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  itemCount: records.length,
                  itemBuilder: (context, index) => _RecordCard(
                    record: records[index],
                    onRemove: () => onRemove(records[index]),
                  ),
                ),
        ),
      ],
    );
  }
}

class _ChannelButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  const _ChannelButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: AppRadius.card,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: AppRadius.card,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: AppRadius.card,
            boxShadow: AppTextStyle.cardShadow,
            color: enabled ? Colors.white : Colors.white.withValues(alpha: 0.5),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                label,
                style: TextStyle(
                  fontSize: AppTextStyle.sizeSm,
                  fontWeight: FontWeight.w600,
                  color: enabled ? AppColors.textMain : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  final ExpenseRecord record;
  final VoidCallback onRemove;

  const _RecordCard({required this.record, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final isWechat = record.channel == ExpenseChannel.wechat;
    final color = isWechat ? AppColors.wechat : AppColors.bank;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isWechat ? Icons.wechat : Icons.account_balance,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                record.channel.label,
                style: const TextStyle(
                  fontSize: AppTextStyle.sizeMd,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMain,
                ),
              ),
            ),
            Text(
              '-¥ ${record.amount.toStringAsFixed(2)}',
              style: const TextStyle(
                fontSize: AppTextStyle.sizeMd,
                fontWeight: FontWeight.w600,
                color: AppColors.textMain,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            IconButton(
              onPressed: onRemove,
              icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.danger),
              tooltip: '删除',
            ),
          ],
        ),
      ),
    );
  }
}
