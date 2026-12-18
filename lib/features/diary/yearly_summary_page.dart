import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import 'diary_db.dart';

/// 年度总结：每年 12 月 31 日填写
class YearlySummaryPage extends StatefulWidget {
  final int year;

  const YearlySummaryPage({super.key, required this.year});

  @override
  State<YearlySummaryPage> createState() => _YearlySummaryPageState();
}

class _YearlySummaryPageState extends State<YearlySummaryPage> {
  final _q1 = TextEditingController();
  final _q2 = TextEditingController();
  final _q3 = TextEditingController();
  final _q4 = TextEditingController();
  bool _loaded = false;
  bool _saved = false;

  static const _questions = [
    '我取得了什么成就？',
    '我对什么感到最失望？',
    '我分别能够从中吸取什么经验教训？',
    '接下来6个月，我最重要的3条生活指导方针是什么？',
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
    _q4.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = await DiaryDb.instance.getYearlySummary(widget.year);
    if (!mounted) return;
    setState(() {
      _q1.text = s?.q1 ?? '';
      _q2.text = s?.q2 ?? '';
      _q3.text = s?.q3 ?? '';
      _q4.text = s?.q4 ?? '';
      _loaded = true;
    });
  }

  Future<void> _save() async {
    await DiaryDb.instance.saveYearlySummary(YearlySummary(
      year: widget.year,
      q1: _q1.text.trim(),
      q2: _q2.text.trim(),
      q3: _q3.text.trim(),
      q4: _q4.text.trim(),
    ));
    if (!mounted) return;
    setState(() => _saved = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('年度总结已保存')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controllers = [_q1, _q2, _q3, _q4];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('${widget.year}年度总结'),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                for (var i = 0; i < _questions.length; i++) ...[
                  _QuestionCard(index: i + 1, question: _questions[i], controller: controllers[i]),
                  const SizedBox(height: AppSpacing.md),
                ],
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  text: _saved ? '已保存 · 再改一次' : '保存年度总结',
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
