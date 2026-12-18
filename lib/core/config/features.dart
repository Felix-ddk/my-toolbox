import 'package:flutter/material.dart';

import '../../features/diary/diary_page.dart';
import '../../features/english/english_page.dart';
import '../../features/expense/expense_page.dart';
import '../../features/reading/reading_list_page.dart';
import '../../features/vision/vision_page.dart';

/// 功能注册项：底部 Tab 与侧边抽屉共用的唯一配置来源
class FeatureItem {
  final String id;
  final String name;
  final IconData icon;
  final WidgetBuilder builder;
  final bool showInTab;

  const FeatureItem({
    required this.id,
    required this.name,
    required this.icon,
    required this.builder,
    this.showInTab = false,
  });
}

/// 全部功能注册表：新增功能只需在此添加一条配置 + 页面文件
class AppFeatures {
  AppFeatures._();

  static const String _expenseId = 'expense';
  static const String _readingId = 'reading';
  static const String _diaryId = 'diary';
  static const String _visionId = 'vision';
  static const String _englishId = 'english';

  static List<FeatureItem> get all => [
        FeatureItem(
          id: _expenseId,
          name: '记账助手',
          icon: Icons.payments_outlined,
          showInTab: true,
          builder: (c) => const ExpensePage(),
        ),
        FeatureItem(
          id: _readingId,
          name: '阅读助手',
          icon: Icons.menu_book_outlined,
          showInTab: true,
          builder: (c) => const ReadingListPage(),
        ),
        FeatureItem(
          id: _diaryId,
          name: '早起日记',
          icon: Icons.wb_sunny_outlined,
          showInTab: true,
          builder: (c) => const DiaryPage(),
        ),
        FeatureItem(
          id: _visionId,
          name: '愿景板',
          icon: Icons.flag_outlined,
          showInTab: true,
          builder: (c) => const VisionPage(),
        ),
        FeatureItem(
          id: _englishId,
          name: '英语学习',
          icon: Icons.translate,
          builder: (c) => const EnglishPage(),
        ),
      ];

  /// 底部固定展示的前 4 个核心功能
  static List<FeatureItem> get tabFeatures => all.where((f) => f.showInTab).toList();

  static FeatureItem? findById(String id) {
    for (final f in all) {
      if (f.id == id) return f;
    }
    return null;
  }
}
