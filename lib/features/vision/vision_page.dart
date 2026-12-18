import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state.dart';
import 'radar_chart.dart';
import 'vision_db.dart';
import 'vision_dimension_page.dart';
import 'vision_evaluate_page.dart';
import 'vision_history_page.dart';

/// 愿景板：十维度愿景 + 半年自我评价 + 多维度评价图
class VisionPage extends StatefulWidget {
  const VisionPage({super.key});

  @override
  State<VisionPage> createState() => _VisionPageState();
}

class _VisionPageState extends State<VisionPage> {
  final VisionDb _db = VisionDb.instance;

  List<VisionDimension> _dimensions = [];
  VisionEvaluation? _latest;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final dims = await _db.getDimensions();
    final latest = await _db.getLatestEvaluation();
    if (!mounted) return;
    setState(() {
      _dimensions = dims;
      _latest = latest;
      _loaded = true;
    });
    _checkHalfYearPrompt();
  }

  /// 自然半年提醒：到期半期第一次进入提示
  Future<void> _checkHalfYearPrompt() async {
    final need = await _db.shouldPromptHalfYear();
    if (!need || !mounted) return;
    await _db.markHalfPrompted();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('半年自我评价时间到啦'),
        content: const Text(
          '又到了做半年自我评价的时候。回顾这段时间，为十个维度打打分，看看自己的成长轨迹吧！',
          style: TextStyle(
            fontSize: AppTextStyle.sizeMd,
            fontWeight: FontWeight.w400,
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('稍后'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _startEvaluation();
            },
            child: const Text('去评价'),
          ),
        ],
      ),
    );
  }

  Future<void> _startEvaluation() async {
    final done = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => const VisionEvaluatePage(),
    ));
    if (done == true) {
      final latest = await _db.getLatestEvaluation();
      if (!mounted) return;
      setState(() => _latest = latest);
    }
  }

  Future<void> _editDimension(VisionDimension d) async {
    final nameController = TextEditingController(text: d.name);
    final textController = TextEditingController(text: d.visionText);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('编辑维度'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: '维度名称'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: textController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: '我的愿景',
                hintText: '写下这个维度的愿景…',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
    await _db.updateDimension(
      d.id!,
      name: nameController.text.trim().isEmpty ? d.name : nameController.text.trim(),
      visionText: textController.text.trim(),
    );
    final dims = await _db.getDimensions();
    if (!mounted) return;
    setState(() => _dimensions = dims);
  }

  int? _scoreOf(String name) {
    if (_latest == null) return null;
    for (final s in _latest!.scores) {
      if (s.dimensionName == name) return s.score;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _buildTopBar(),
        const SizedBox(height: AppSpacing.md),
        _buildRadarCard(),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          text: _latest == null ? '开始第一次自我评价' : '立即自我评价',
          icon: Icons.edit_outlined,
          fullWidth: true,
          onPressed: _startEvaluation,
        ),
        const SizedBox(height: AppSpacing.lg),
        const Text('我的愿景', style: TextStyle(
          fontSize: AppTextStyle.sizeLg,
          fontWeight: FontWeight.w600,
          color: AppColors.textMain,
        )),
        const SizedBox(height: AppSpacing.md),
        for (final d in _dimensions) ...[
          _buildDimensionCard(d),
          const SizedBox(height: AppSpacing.md),
        ],
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        Text(
          _latest == null ? '还没有评价记录' : '最近评价：${_latest!.evaluatedAt.year}年${_latest!.evaluatedAt.month}月 · 均分 ${_latest!.averageScore.toStringAsFixed(1)}',
          style: AppTextStyle.caption,
        ),
        const Spacer(),
        _TopIconButton(
          icon: Icons.history,
          tooltip: '评价历史',
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => const VisionHistoryPage(),
          )),
        ),
        const SizedBox(width: AppSpacing.sm),
        _TopIconButton(
          icon: Icons.tune,
          tooltip: '维度管理',
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => const VisionDimensionPage(),
          )).then((_) => _init()),
        ),
      ],
    );
  }

  Widget _buildRadarCard() {
    final hasData = _latest != null && _latest!.scores.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.card,
        boxShadow: AppTextStyle.cardShadow,
      ),
      child: hasData
          ? Column(
              children: [
                const Text('多维度评价图', style: TextStyle(
                  fontSize: AppTextStyle.sizeLg,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMain,
                )),
                const SizedBox(height: AppSpacing.md),
                RadarChart(entries: [
                  for (final s in _latest!.scores)
                    RadarEntry(label: s.dimensionName, value: s.score.toDouble()),
                ]),
              ],
            )
          : const EmptyState(
              icon: Icons.radar,
              title: '还没有评价图',
              subtitle: '完成一次半年自我评价，生成你的多维度成长雷达图',
            ),
    );
  }

  Widget _buildDimensionCard(VisionDimension d) {
    final score = _scoreOf(d.name);
    return Material(
      color: AppColors.card,
      borderRadius: AppRadius.card,
      child: InkWell(
        onTap: () => _editDimension(d),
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
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${d.sortOrder + 1}',
                  style: const TextStyle(
                    fontSize: AppTextStyle.sizeMd,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.name, style: AppTextStyle.body),
                    if (d.visionText.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        d.visionText,
                        style: AppTextStyle.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (score != null)
                Text(
                  '$score',
                  style: const TextStyle(
                    fontSize: AppTextStyle.sizeMd,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              const Icon(Icons.edit_outlined, size: 16, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _TopIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: AppRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: AppRadius.circular(AppRadius.md),
            boxShadow: AppTextStyle.cardShadow,
          ),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
      ),
    );
  }
}
