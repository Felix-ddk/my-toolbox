import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/confirm_dialog.dart';
import 'vision_db.dart';

/// 愿景板：维度管理（增删）
class VisionDimensionPage extends StatefulWidget {
  const VisionDimensionPage({super.key});

  @override
  State<VisionDimensionPage> createState() => _VisionDimensionPageState();
}

class _VisionDimensionPageState extends State<VisionDimensionPage> {
  final VisionDb _db = VisionDb.instance;
  List<VisionDimension> _dimensions = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _db.getDimensions();
    if (!mounted) return;
    setState(() {
      _dimensions = list;
      _loaded = true;
    });
  }

  Future<void> _addDimension() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('添加维度'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: '维度名称，如：旅行'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              Navigator.pop(ctx, controller.text.trim());
            },
            child: const Text('添加'),
          ),
        ],
      ),
    );
    if (name == null) return;
    await _db.addDimension(name);
    await _load();
  }

  Future<void> _deleteDimension(VisionDimension d) async {
    final ok = await showConfirmDialog(
      context,
      title: '删除维度「${d.name}」？',
      content: '历史评价记录不受影响',
      confirmText: '删除',
      danger: true,
    );
    if (!ok) return;
    await _db.deleteDimension(d.id!);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('维度管理')),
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
                    '维度是自我评价的打分项，可自由增删。删除维度不会影响历史评价图。',
                    style: TextStyle(
                      fontSize: AppTextStyle.sizeMd,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                for (final d in _dimensions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 4, AppSpacing.xs, 4),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: AppRadius.circular(AppRadius.md),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(d.name, style: AppTextStyle.body),
                          ),
                          IconButton(
                            onPressed: () => _deleteDimension(d),
                            icon: const Icon(
                              Icons.remove_circle_outline,
                              size: 20,
                              color: AppColors.danger,
                            ),
                            tooltip: '删除维度',
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                Material(
                  color: AppColors.primaryLight,
                  borderRadius: AppRadius.circular(AppRadius.md),
                  child: InkWell(
                    onTap: _addDimension,
                    borderRadius: AppRadius.circular(AppRadius.md),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add, size: 18, color: AppColors.primary),
                          SizedBox(width: AppSpacing.xs),
                          Text(
                            '添加维度',
                            style: TextStyle(
                              fontSize: AppTextStyle.sizeMd,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
