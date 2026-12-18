import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import 'vision_db.dart';
import 'vision_evaluate_page.dart';

/// 愿景板：评价历史列表
class VisionHistoryPage extends StatefulWidget {
  const VisionHistoryPage({super.key});

  @override
  State<VisionHistoryPage> createState() => _VisionHistoryPageState();
}

class _VisionHistoryPageState extends State<VisionHistoryPage> {
  final VisionDb _db = VisionDb.instance;
  List<VisionEvaluation> _evaluations = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _db.getEvaluations();
    if (!mounted) return;
    setState(() {
      _evaluations = list;
      _loaded = true;
    });
  }

  Future<void> _viewDetail(VisionEvaluation e) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: Text('${e.evaluatedAt.year}年${e.evaluatedAt.month}月评价')),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: AppRadius.card,
                boxShadow: AppTextStyle.cardShadow,
              ),
              child: RadarResultView(scores: e.scores),
            ),
          ],
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('评价历史')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _evaluations.isEmpty
              ? const EmptyState(
                  icon: Icons.history,
                  title: '还没有评价记录',
                  subtitle: '完成一次自我评价后，历史记录会保存在这里',
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: _evaluations.length,
                  itemBuilder: (context, index) {
                    final e = _evaluations[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Material(
                        color: AppColors.card,
                        borderRadius: AppRadius.card,
                        child: InkWell(
                          onTap: () => _viewDetail(e),
                          borderRadius: AppRadius.card,
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            decoration: BoxDecoration(
                              borderRadius: AppRadius.card,
                              boxShadow: AppTextStyle.cardShadow,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primaryLight,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.radar,
                                    color: AppColors.primary,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${e.evaluatedAt.year}年${e.evaluatedAt.month}月${e.evaluatedAt.day}日',
                                        style: AppTextStyle.body,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '共 ${e.scores.length} 个维度',
                                        style: AppTextStyle.caption,
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '均分 ${e.averageScore.toStringAsFixed(1)}',
                                  style: const TextStyle(
                                    fontSize: AppTextStyle.sizeMd,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const Icon(Icons.chevron_right,
                                    color: AppColors.textSecondary),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
