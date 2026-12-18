import 'package:flutter/material.dart';

import '../config/features.dart';

/// 统一路由管理：所有功能页面在此注册，新增页面只需添加一条配置
class AppRouter {
  AppRouter._();

  static Route<dynamic> generateRoute(RouteSettings settings) {
    final feature = AppFeatures.findById(settings.name ?? '');
    if (feature != null) {
      return MaterialPageRoute(
        settings: settings,
        builder: feature.builder,
      );
    }
    return MaterialPageRoute(
      settings: settings,
      builder: (_) => Scaffold(
        body: Center(child: Text('页面不存在：${settings.name}')),
      ),
    );
  }

  /// 跳转到指定功能页面（独立页，与 Tab 内嵌不同）
  static void pushFeature(BuildContext context, String featureId) {
    Navigator.of(context).pushNamed(featureId);
  }
}
