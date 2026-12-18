import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 统一确认弹窗
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String content = '',
  String confirmText = '确定',
  String cancelText = '取消',
  bool danger = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: AppTextStyle.sectionTitle),
      content: content.isEmpty ? null : Text(content, style: AppTextStyle.bodySecondary),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(cancelText),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(
            foregroundColor: danger ? AppColors.danger : AppColors.primary,
          ),
          child: Text(confirmText),
        ),
      ],
    ),
  );
  return result ?? false;
}
