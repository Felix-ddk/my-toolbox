import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/week_utils.dart';
import '../../core/widgets/app_button.dart';
import 'diary_db.dart';

/// 周最高目标：每周日制定下一周目标，下周每一天的日记页展示
class WeeklyGoalsPage extends StatefulWidget {
  final int year; // 目标所属周
  final int week;

  const WeeklyGoalsPage({super.key, required this.year, required this.week});

  @override
  State<WeeklyGoalsPage> createState() => _WeeklyGoalsPageState();
}

class _WeeklyGoalsPageState extends State<WeeklyGoalsPage> {
  final _controller = TextEditingController();
  bool _loaded = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final g = await DiaryDb.instance.getWeeklyGoals(widget.year, widget.week);
    if (!mounted) return;
    setState(() {
      _controller.text = g?.content ?? '';
      _loaded = true;
    });
  }

  Future<void> _save() async {
    await DiaryDb.instance.saveWeeklyGoals(widget.year, widget.week, _controller.text.trim());
    if (!mounted) return;
    setState(() => _saved = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('下周最高目标已保存，下周一将展示在日记页')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('${widget.year}年第${widget.week}周 · 最高目标'),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: AppRadius.circular(AppRadius.lg),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '【下周最高目标】',
                        style: TextStyle(
                          fontSize: AppTextStyle.sizeMd,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '下周我要全力实现的3～5个最高目标是：',
                        style: const TextStyle(
                          fontSize: AppTextStyle.sizeSm,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '（${WeekUtils.weekRangeText(widget.year, widget.week)}）',
                        style: const TextStyle(
                          fontSize: AppTextStyle.sizeXs,
                          color: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: AppRadius.card,
                    boxShadow: AppTextStyle.cardShadow,
                  ),
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: TextField(
                    controller: _controller,
                    maxLines: 8,
                    style: AppTextStyle.body,
                    decoration: InputDecoration(
                      hintText: '例如：\n1. 完成阅读计划\n2. 坚持早起7天\n3. 完成一个重要项目…',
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
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  text: _saved ? '已保存 · 再改一次' : '保存下周最高目标',
                  icon: Icons.flag_outlined,
                  fullWidth: true,
                  onPressed: _save,
                ),
              ],
            ),
    );
  }
}
