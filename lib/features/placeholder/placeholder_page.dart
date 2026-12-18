import 'package:flutter/material.dart';

import '../../core/config/features.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';

/// 开发中占位页：后续功能就绪后替换为真实页面
class PlaceholderPage extends StatelessWidget {
  final String featureId;
  final String featureName;

  const PlaceholderPage({
    super.key,
    required this.featureId,
    required this.featureName,
  });

  @override
  Widget build(BuildContext context) {
    final feature = AppFeatures.findById(featureId);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(featureName)),
      body: EmptyState(
        icon: feature?.icon ?? Icons.construction_outlined,
        title: '$featureName · 开发中',
        subtitle: '该功能正在制作中，敬请期待',
      ),
    );
  }
}
