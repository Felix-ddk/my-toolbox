import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/week_utils.dart';
import '../../core/widgets/app_button.dart';
import 'diary_db.dart';

/// 周总结：每周日填写本周回顾
class WeeklySummaryPage extends StatefulWidget {
  final int year;
  final int week;

  const WeeklySummaryPage({super.key, required this.year, required this.week});

  @override
  State<WeeklySummaryPage> createState() => _WeeklySummaryPageState();
}

class _WeeklySummaryPageState extends State<WeeklySummaryPage> {
  final _q1 = TextEditingController();
  final _q2 = TextEditingController();
  final _q3 = TextEditingController();
  bool _loaded = false;
  bool _saved = false;

  static const _questions = [
    '我本周取得了哪些成就？',
    '犯了哪些错误？',
    '我需要承诺什么让下周做得更好？',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _q1.dispose();
    _q2.dispose();
    _q3.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = await DiaryDb.instance.getWeeklySummary(widget.year, widget.week);
    if (!mounted) return;
    setState(() {
      _q1.text = s?.q1 ?? '';
      _q2.text = s?.q2 ?? '';
      _q3.text = s?.q3 ?? '';
      _loaded = true;
    });
  }

  Future<void> _save() async {
    await DiaryDb.instance.saveWeeklySummary(WeeklySummary(
      year: widget.year,
      week: widget.week,
      q1: _q1.text.trim(),
      q2: _q2.text.trim(),
      q3: _q3.text.trim(),
    ));
    if (!mounted) return;
    setState(() => _saved = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('周总结已保存')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controllers = [_q1, _q2, _q3];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('${widget.year}年第${widget.week}周 · 周总结'),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  child: Text(
                    '回顾这一周：${WeekUtils.weekRangeText(widget.year, widget.week)}',
                    style: AppTextStyle.caption,
                  ),
                ),
                for (var i = 0; i < _questions.length; i++) ...[
                  _QuestionCard(index: i + 1, question: _questions[i], controller: controllers[i]),
                  const SizedBox(height: AppSpacing.md),
                ],
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  text: _saved ? '已保存 · 再改一次' : '保存周总结',
                  icon: Icons.save_outlined,
                  fullWidth: true,
                  onPressed: _save,
                ),
              ],
            ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  final int index;
  final String question;
  final TextEditingController controller;

  const _QuestionCard({
    required this.index,
    required this.question,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$index',
                  style: const TextStyle(
                    fontSize: AppTextStyle.sizeSm,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  question,
                  style: AppTextStyle.body,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: controller,
            maxLines: 4,
            style: AppTextStyle.body,
            decoration: InputDecoration(
              hintText: '写下你的回答…',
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
