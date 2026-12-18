import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 统一卡片容器
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? AppColors.card,
      borderRadius: AppRadius.card,
      elevation: 0,
      shadowColor: AppColors.primaryDark,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.card,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: AppRadius.card,
            boxShadow: AppTextStyle.cardShadow,
          ),
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}
