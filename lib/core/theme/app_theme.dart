import 'package:flutter/material.dart';

/// 全局样式变量：清新浅色系（白底 + 青绿主色）
class AppColors {
  AppColors._();

  /// 主色：青绿
  static const Color primary = Color(0xFF00BFA5);

  /// 主色渐变（卡片头/横幅）
  static const Color primaryDark = Color(0xFF00897B);

  /// 主色浅背景
  static const Color primaryLight = Color(0xFFE0F7F5);

  /// 页面背景
  static const Color background = Color(0xFFF7FAFA);

  /// 卡片背景
  static const Color card = Colors.white;

  /// 主文字
  static const Color textMain = Color(0xFF263238);

  /// 次要文字
  static const Color textSecondary = Color(0xFF78909C);

  /// 分割线/描边
  static const Color divider = Color(0xFFE6EDED);

  /// 危险色（删除）
  static const Color danger = Color(0xFFE57373);

  /// 微信渠道色
  static const Color wechat = Color(0xFF07C160);

  /// 银行渠道色
  static const Color bank = Color(0xFF4A90E2);
}

/// 全局间距
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

/// 全局圆角
class AppRadius {
  AppRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;

  static BorderRadius circular(double r) => BorderRadius.circular(r);
  static const BorderRadius card = BorderRadius.all(Radius.circular(lg));
}

/// 字体层级
class AppTextStyle {
  AppTextStyle._();

  static const double sizeXs = 11;
  static const double sizeSm = 13;
  static const double sizeMd = 15;
  static const double sizeLg = 17;
  static const double sizeXl = 20;
  static const double sizeTitle = 24;

  static const FontWeight w400 = FontWeight.w400;
  static const FontWeight w500 = FontWeight.w500;
  static const FontWeight w600 = FontWeight.w600;
  static const FontWeight w700 = FontWeight.w700;

  static TextStyle get pageTitle =>
      const TextStyle(fontSize: sizeTitle, fontWeight: w700, color: AppColors.textMain);

  static TextStyle get sectionTitle =>
      const TextStyle(fontSize: sizeLg, fontWeight: w600, color: AppColors.textMain);

  static TextStyle get body =>
      const TextStyle(fontSize: sizeMd, fontWeight: w400, color: AppColors.textMain);

  static TextStyle get bodySecondary =>
      const TextStyle(fontSize: sizeMd, fontWeight: w400, color: AppColors.textSecondary);

  static TextStyle get caption =>
      const TextStyle(fontSize: sizeSm, fontWeight: w400, color: AppColors.textSecondary);

  static TextStyle get amount =>
      const TextStyle(fontSize: sizeXl, fontWeight: w700, color: AppColors.textMain);

  /// 阴影
  static List<BoxShadow> get cardShadow => const [
        BoxShadow(
          color: Color(0x14008A75),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ];
}

/// 全局 ThemeData
ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.primaryDark,
      surface: AppColors.card,
    ),
    scaffoldBackgroundColor: AppColors.background,
    fontFamilyFallback: const ['PingFang SC', 'Microsoft YaHei'],
  );
  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: AppTextStyle.sizeLg,
        fontWeight: FontWeight.w600,
        color: AppColors.textMain,
      ),
      iconTheme: IconThemeData(color: AppColors.textMain),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.card,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textSecondary,
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.divider, thickness: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.textMain,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.circular(AppRadius.md)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.circular(AppRadius.lg)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: const TextStyle(fontSize: AppTextStyle.sizeMd, fontWeight: FontWeight.w600),
      ),
    ),
  );
}
