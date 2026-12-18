/// 周维度工具：ISO 风格周序号（周一起始、周日结束），跨年边界安全
class WeekUtils {
  WeekUtils._();

  /// 日期所在周序号（1-53）
  static int weekOfYear(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    final thursday = d.add(Duration(days: 4 - d.weekday));
    final firstDay = DateTime(thursday.year, 1, 1);
    return 1 + (thursday.difference(firstDay).inDays ~/ 7);
  }

  /// 某年某周的周一日期（周范围起点，加 6 天为周日）
  static DateTime mondayOfWeek(int year, int week) {
    final jan4 = DateTime(year, 1, 4);
    final mondayJan4 = jan4.subtract(Duration(days: jan4.weekday - 1));
    return mondayJan4.add(Duration(days: (week - 1) * 7));
  }

  /// 某年某周的周日日期（周范围终点）
  static DateTime sundayOfWeek(int year, int week) =>
      mondayOfWeek(year, week).add(const Duration(days: 6));

  /// 下周的 (年, 周序号)，跨年安全
  static (int, int) nextWeek(int year, int week) {
    final date = mondayOfWeek(year, week).add(const Duration(days: 7));
    return (date.year, weekOfYear(date));
  }

  /// 周范围显示文案，如 "8月10日 - 8月16日"
  static String weekRangeText(int year, int week) {
    final monday = mondayOfWeek(year, week);
    final sunday = sundayOfWeek(year, week);
    String fmt(DateTime d) => '${d.month}月${d.day}日';
    // 跨年时显示年份
    if (monday.year != sunday.year) {
      return '${monday.year}年${fmt(monday)} - ${sunday.year}年${fmt(sunday)}';
    }
    return '${fmt(monday)} - ${fmt(sunday)}';
  }
}
