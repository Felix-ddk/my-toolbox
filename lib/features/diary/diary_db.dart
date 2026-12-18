import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// 早起日记数据模型
class DiaryEntry {
  final String date; // yyyy-MM-dd
  final String content;

  const DiaryEntry({required this.date, required this.content});

  factory DiaryEntry.fromMap(Map<String, Object?> map) => DiaryEntry(
        date: map['date'] as String,
        content: (map['content'] as String?) ?? '',
      );
}

class WeeklySummary {
  final int year;
  final int week;
  final String q1;
  final String q2;
  final String q3;

  const WeeklySummary({
    required this.year,
    required this.week,
    required this.q1,
    required this.q2,
    required this.q3,
  });

  factory WeeklySummary.fromMap(Map<String, Object?> map) => WeeklySummary(
        year: map['year'] as int,
        week: map['week'] as int,
        q1: (map['q1'] as String?) ?? '',
        q2: (map['q2'] as String?) ?? '',
        q3: (map['q3'] as String?) ?? '',
      );
}

class WeeklyGoals {
  final int year;
  final int week;
  final String content;

  const WeeklyGoals({required this.year, required this.week, required this.content});

  factory WeeklyGoals.fromMap(Map<String, Object?> map) => WeeklyGoals(
        year: map['year'] as int,
        week: map['week'] as int,
        content: (map['content'] as String?) ?? '',
      );
}

class YearlySummary {
  final int year;
  final String q1;
  final String q2;
  final String q3;
  final String q4;

  const YearlySummary({
    required this.year,
    required this.q1,
    required this.q2,
    required this.q3,
    required this.q4,
  });

  factory YearlySummary.fromMap(Map<String, Object?> map) => YearlySummary(
        year: map['year'] as int,
        q1: (map['q1'] as String?) ?? '',
        q2: (map['q2'] as String?) ?? '',
        q3: (map['q3'] as String?) ?? '',
        q4: (map['q4'] as String?) ?? '',
      );
}

/// 早起日记本地数据库
class DiaryDb {
  DiaryDb._();

  static final DiaryDb instance = DiaryDb._();

  static const _dbName = 'diary.db';

  Database? _db;

  Future<Database> get _database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), _dbName);
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await _createSchema(db);
      },
      // 幂等迁移：老版本升级时自动补齐缺失的表/列，无需递增 version
      onOpen: (db) async {
        await _ensureSchema(db);
      },
    );
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS diary (
        date TEXT PRIMARY KEY,
        content TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS weekly_summary (
        year INTEGER NOT NULL,
        week INTEGER NOT NULL,
        q1 TEXT NOT NULL DEFAULT '',
        q2 TEXT NOT NULL DEFAULT '',
        q3 TEXT NOT NULL DEFAULT '',
        updated_at TEXT,
        PRIMARY KEY (year, week)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS weekly_goals (
        year INTEGER NOT NULL,
        week INTEGER NOT NULL,
        content TEXT NOT NULL DEFAULT '',
        updated_at TEXT,
        PRIMARY KEY (year, week)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS yearly_summary (
        year INTEGER PRIMARY KEY,
        q1 TEXT NOT NULL DEFAULT '',
        q2 TEXT NOT NULL DEFAULT '',
        q3 TEXT NOT NULL DEFAULT '',
        q4 TEXT NOT NULL DEFAULT '',
        updated_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS quotes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        text TEXT NOT NULL
      )
    ''');
    // 内置励志语句种子（仅当语句库为空时补种）
    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM quotes'));
    if ((count ?? 0) == 0) {
      final batch = db.batch();
      for (final q in _seedQuotes) {
        batch.insert('quotes', {'text': q});
      }
      await batch.commit(noResult: true);
    }
  }

  /// 未来新增表/字段时，在 _createSchema 中同步添加（幂等语句）即可自动升级
  Future<void> _ensureSchema(Database db) async {
    await _createSchema(db);
  }

  // ---------- 日记 ----------

  Future<String> getDiary(String date) async {
    final db = await _database;
    final rows = await db.query('diary', where: 'date = ?', whereArgs: [date], limit: 1);
    if (rows.isEmpty) return '';
    return (rows.first['content'] as String?) ?? '';
  }

  Future<void> saveDiary(String date, String content) async {
    final db = await _database;
    await db.insert(
      'diary',
      {'date': date, 'content': content},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------- 周总结 ----------

  Future<WeeklySummary?> getWeeklySummary(int year, int week) async {
    final db = await _database;
    final rows = await db.query(
      'weekly_summary',
      where: 'year = ? AND week = ?',
      whereArgs: [year, week],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return WeeklySummary.fromMap(rows.first);
  }

  Future<void> saveWeeklySummary(WeeklySummary summary) async {
    final db = await _database;
    await db.insert(
      'weekly_summary',
      {
        'year': summary.year,
        'week': summary.week,
        'q1': summary.q1,
        'q2': summary.q2,
        'q3': summary.q3,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------- 周最高目标 ----------

  Future<WeeklyGoals?> getWeeklyGoals(int year, int week) async {
    final db = await _database;
    final rows = await db.query(
      'weekly_goals',
      where: 'year = ? AND week = ?',
      whereArgs: [year, week],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return WeeklyGoals.fromMap(rows.first);
  }

  Future<void> saveWeeklyGoals(int year, int week, String content) async {
    final db = await _database;
    await db.insert(
      'weekly_goals',
      {
        'year': year,
        'week': week,
        'content': content,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------- 年总结 ----------

  Future<YearlySummary?> getYearlySummary(int year) async {
    final db = await _database;
    final rows = await db.query('yearly_summary', where: 'year = ?', whereArgs: [year], limit: 1);
    if (rows.isEmpty) return null;
    return YearlySummary.fromMap(rows.first);
  }

  Future<void> saveYearlySummary(YearlySummary summary) async {
    final db = await _database;
    await db.insert(
      'yearly_summary',
      {
        'year': summary.year,
        'q1': summary.q1,
        'q2': summary.q2,
        'q3': summary.q3,
        'q4': summary.q4,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------- 励志语句 ----------

  Future<String> randomQuote() async {
    final db = await _database;
    final rows = await db.query('quotes', orderBy: 'RANDOM()', limit: 1);
    if (rows.isEmpty) return '今天也要元气满满！';
    return (rows.first['text'] as String?) ?? '';
  }

  Future<int> quoteCount() async {
    final db = await _database;
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM quotes');
    return (rows.first['c'] as int?) ?? 0;
  }

  /// 内置 100 句励志语句（首次创建数据库时写入）
  static const List<String> _seedQuotes = [
    '你今天的努力，是幸运的伏笔。',
    '不积跬步，无以至千里；不积小流，无以成江海。',
    '千里之行，始于足下。',
    '滴水穿石，非一日之功。',
    '锲而不舍，金石可镂。',
    '天行健，君子以自强不息。',
    '宝剑锋从磨砺出，梅花香自苦寒来。',
    '世上无难事，只怕有心人。',
    '吃得苦中苦，方为人上人。',
    '行动是成功的阶梯，行动越多，登得越高。',
    '每天进步一点点，一年后就是巨大的飞跃。',
    '现在的汗水，是未来的甘露。',
    '早起的鸟儿有虫吃。',
    '一日之计在于晨，一年之计在于春。',
    '成功源于坚持，伟大始于平凡。',
    '不为失败找借口，只为成功找方法。',
    '今天能做的事，绝不要拖到明天。',
    '自律给你自由。',
    '你的时间在哪里，成就就在哪里。',
    '把每一个今天过好，就是对明天最好的准备。',
    '认真的人改变自己，执着的人改变命运。',
    '没有天生的信心，只有不断培养的信心。',
    '每一次挑战，都是成长的机会。',
    '苦难是人生的老师。',
    '逆境是磨练人的最高学府。',
    '失败是成功之母。',
    '从哪里跌倒，就从哪里爬起来。',
    '跌倒了不可怕，可怕的是不敢再站起来。',
    '只有经历过风雨，才能见到彩虹。',
    '黑暗的尽头，一定是光明。',
    '再长的路，一步步也能走完。',
    '再短的路，不迈开双脚也无法到达。',
    '志当存高远。',
    '有志者，事竟成。',
    '心有多大，舞台就有多大。',
    '梦想还是要有的，万一实现了呢。',
    '不忘初心，方得始终。',
    '向着目标奔跑，全世界都会为你让路。',
    '坚持是梦想的翅膀。',
    '越努力，越幸运。',
    '你只管努力，剩下的交给时间。',
    '所有的努力，都会在未来的某一天开花结果。',
    '现在的努力，是为了以后更好的自己。',
    '平凡中坚持，就是不平凡。',
    '伟大不是一蹴而就的，而是每一天的坚持。',
    '不怕慢，就怕站。',
    '只要功夫深，铁杵磨成针。',
    '一分耕耘，一分收获。',
    '种瓜得瓜，种豆得豆。',
    '付出不一定有回报，不付出一定没有回报。',
    '人生没有白走的路，每一步都算数。',
    '你所走的每一步，都在塑造未来的自己。',
    '拥抱今天，迎接更好的明天。',
    '生活不会辜负每一个努力的人。',
    '善待自己，从早睡早起开始。',
    '清晨的第一缕阳光，属于早起的人。',
    '美好的一天，从积极的念头开始。',
    '今天的你，比昨天更优秀。',
    '保持热爱，奔赴山海。',
    '心若向阳，无畏悲伤。',
    '生活明朗，万物可爱。',
    '一切都是最好的安排。',
    '相信自己，你比想象中更强大。',
    '你可以的，加油！',
    '你的潜力，超乎你的想象。',
    '勇敢不是不害怕，而是害怕了依然前行。',
    '办法总比困难多。',
    '车到山前必有路，船到桥头自然直。',
    '天无绝人之路。',
    '塞翁失马，焉知非福。',
    '山重水复疑无路，柳暗花明又一村。',
    '守得云开见月明。',
    '坚持到底，就是胜利。',
    '黎明前的黑暗，最需要坚持。',
    '成功在久不在速。',
    '欲速则不达。',
    '脚踏实地，仰望星空。',
    '细节决定成败。',
    '态度决定一切。',
    '习惯决定性格，性格决定命运。',
    '好习惯是成功的基石。',
    '今日事今日毕，勿将今事待明日。',
    '读书破万卷，下笔如有神。',
    '学如逆水行舟，不进则退。',
    '温故而知新，可以为师矣。',
    '三人行，必有我师焉。',
    '敏而好学，不耻下问。',
    '活到老，学到老。',
    '知识就是力量。',
    '书中自有黄金屋。',
    '开卷有益。',
    '知者不惑，仁者不忧，勇者不惧。',
    '静以修身，俭以养德。',
    '非淡泊无以明志，非宁静无以致远。',
    '少壮不努力，老大徒伤悲。',
    '黑发不知勤学早，白首方悔读书迟。',
    '盛年不重来，一日难再晨。',
    '及时当勉励，岁月不待人。',
    '天将降大任于斯人也，必先苦其心志，劳其筋骨。',
    '穷则变，变则通，通则久。',
  ];
}
