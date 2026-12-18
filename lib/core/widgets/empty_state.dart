import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 统一空状态
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 无限高度（如 ListView 子项）时不做高度约束，仅内容自适应
        final bounded = constraints.maxHeight.isFinite;
        // 空间紧张时自动切换紧凑模式（如记账页空状态可用高度仅几十像素）
        final compact = bounded && constraints.maxHeight < 200;
        final iconSize = compact ? 44.0 : 88.0;
        final gap = compact ? AppSpacing.sm : AppSpacing.lg;
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: bounded ? constraints.maxHeight : 0),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: iconSize,
                    height: iconSize,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      size: compact ? 24 : 40,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(height: gap),
                  Text(
                    title,
                    style: compact
                        ? const TextStyle(
                            fontSize: AppTextStyle.sizeMd,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMain,
                          )
                        : AppTextStyle.sectionTitle,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                      child: Text(
                        subtitle!,
                        textAlign: TextAlign.center,
                        style: AppTextStyle.caption,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
