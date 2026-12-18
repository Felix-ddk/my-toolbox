import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import 'radar_chart.dart';
import 'vision_db.dart';

/// 愿景板：半年自我评价（每维度 10 分制）
class VisionEvaluatePage extends StatefulWidget {
  const VisionEvaluatePage({super.key});

  @override
  State<VisionEvaluatePage> createState() => _VisionEvaluatePageState();
}

class _VisionEvaluatePageState extends State<VisionEvaluatePage> {
  final VisionDb _db = VisionDb.instance;

  List<VisionDimension> _dimensions = [];
  final Map<int, double> _scores = {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final dims = await _db.getDimensions();
    if (!mounted) return;
    setState(() {
      _dimensions = dims;
      for (final d in dims) {
        _scores[d.id!] = 5;
      }
      _loaded = true;
    });
  }

  Future<void> _submit() async {
    final scores = <String, int>{};
    for (final d in _dimensions) {
      scores[d.name] = _scores[d.id!]!.round();
    }
    await _db.createEvaluation(scores);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('半年自我评价')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: AppRadius.card,
                    boxShadow: AppTextStyle.cardShadow,
                  ),
                  child: const Text(
                    '回顾这段时间，为每个维度打分（1-10 分），完成后生成多维度评价图。',
                    style: TextStyle(
                      fontSize: AppTextStyle.sizeMd,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                for (final d in _dimensions) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: AppRadius.card,
                      boxShadow: AppTextStyle.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(d.name, style: AppTextStyle.body),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: AppRadius.circular(AppRadius.md),
                              ),
                              child: Text(
                                '${_scores[d.id!]!.round()} 分',
                                style: const TextStyle(
                                  fontSize: AppTextStyle.sizeSm,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _scores[d.id!]!,
                          min: 1,
                          max: 10,
                          divisions: 9,
                          activeColor: AppColors.primary,
                          inactiveColor: AppColors.primaryLight,
                          onChanged: (v) => setState(() => _scores[d.id!] = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                AppButton(
                  text: '完成评价 · 生成评价图',
                  icon: Icons.done_all,
                  fullWidth: true,
                  onPressed: _submit,
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
    );
  }
}

/// 评价图展示（雷达图 + 分数列表，历史/当前共用）
class RadarResultView extends StatelessWidget {
  final List<VisionScore> scores;
  final bool showTitle;

  const RadarResultView({super.key, required this.scores, this.showTitle = true});

  @override
  Widget build(BuildContext context) {
    final entries = [for (final s in scores) RadarEntry(label: s.dimensionName, value: s.score.toDouble())];
    return Column(
      children: [
        if (showTitle) ...[
          const Text('多维度评价图', style: TextStyle(
            fontSize: AppTextStyle.sizeLg,
            fontWeight: FontWeight.w600,
            color: AppColors.textMain,
          )),
          const SizedBox(height: AppSpacing.md),
        ],
        RadarChart(entries: entries),
        const SizedBox(height: AppSpacing.lg),
        for (final s in scores)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Expanded(child: Text(s.dimensionName, style: AppTextStyle.body)),
                Text(
                  '${s.score} 分',
                  style: const TextStyle(
                    fontSize: AppTextStyle.sizeMd,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
