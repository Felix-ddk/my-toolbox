import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// 愿景维度（含愿景描述）
class VisionDimension {
  final int? id;
  final String name;
  final String visionText;
  final int sortOrder;

  const VisionDimension({
    this.id,
    required this.name,
    required this.visionText,
    required this.sortOrder,
  });

  factory VisionDimension.fromMap(Map<String, Object?> map) => VisionDimension(
        id: map['id'] as int,
        name: (map['name'] as String?) ?? '',
        visionText: (map['vision_text'] as String?) ?? '',
        sortOrder: (map['sort_order'] as int?) ?? 0,
      );
}

/// 单次评价记录（含分数快照）
class VisionEvaluation {
  final int id;
  final DateTime evaluatedAt;
  final List<VisionScore> scores;

  const VisionEvaluation({
    required this.id,
    required this.evaluatedAt,
    required this.scores,
  });

  double get averageScore {
    if (scores.isEmpty) return 0;
    return scores.fold<double>(0, (sum, s) => sum + s.score) / scores.length;
  }
}

class VisionScore {
  final String dimensionName;
  final int score;

  const VisionScore({required this.dimensionName, required this.score});
}

/// 愿景板本地数据库
class VisionDb {
  VisionDb._();

  static final VisionDb instance = VisionDb._();

  static const _dbName = 'vision.db';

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
      CREATE TABLE IF NOT EXISTS vision_dimension (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        vision_text TEXT NOT NULL DEFAULT '',
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS vision_evaluation (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        evaluated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS vision_score (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        evaluation_id INTEGER NOT NULL,
        dimension_name TEXT NOT NULL,
        score INTEGER NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_score_eval ON vision_score (evaluation_id)');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS vision_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL DEFAULT ''
      )
    ''');
    // 预置维度（仅当维度表为空时补种）
    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM vision_dimension'));
    if ((count ?? 0) == 0) {
      final batch = db.batch();
      for (var i = 0; i < _defaultDimensions.length; i++) {
        batch.insert('vision_dimension', {
          'name': _defaultDimensions[i],
          'vision_text': '',
          'sort_order': i,
        });
      }
      await batch.commit(noResult: true);
    }
  }

  /// 未来新增表/字段时，在 _createSchema 中同步添加（幂等语句）即可自动升级
  Future<void> _ensureSchema(Database db) async {
    await _createSchema(db);
  }

  // ---------- 维度 ----------

  Future<List<VisionDimension>> getDimensions() async {
    final db = await _database;
    final rows = await db.query('vision_dimension', orderBy: 'sort_order ASC, id ASC');
    return rows.map(VisionDimension.fromMap).toList();
  }

  Future<int> addDimension(String name) async {
    final db = await _database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM vision_dimension'),
    );
    return db.insert('vision_dimension', {
      'name': name,
      'vision_text': '',
      'sort_order': count ?? 0,
    });
  }

  Future<void> deleteDimension(int id) async {
    final db = await _database;
    await db.delete('vision_dimension', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateDimension(int id, {required String name, required String visionText}) async {
    final db = await _database;
    await db.update(
      'vision_dimension',
      {'name': name, 'vision_text': visionText},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ---------- 评价 ----------

  Future<int> createEvaluation(Map<String, int> scores) async {
    final db = await _database;
    final now = DateTime.now().toIso8601String();
    final id = await db.insert('vision_evaluation', {'evaluated_at': now});
    final batch = db.batch();
    scores.forEach((name, score) {
      batch.insert('vision_score', {
        'evaluation_id': id,
        'dimension_name': name,
        'score': score,
      });
    });
    await batch.commit(noResult: true);
    return id;
  }

  Future<List<VisionEvaluation>> getEvaluations() async {
    final db = await _database;
    final rows = await db.query('vision_evaluation', orderBy: 'evaluated_at DESC');
    final evaluations = <VisionEvaluation>[];
    for (final row in rows) {
      final id = row['id'] as int;
      final scoreRows = await db.query(
        'vision_score',
        where: 'evaluation_id = ?',
        whereArgs: [id],
        orderBy: 'id ASC',
      );
      evaluations.add(VisionEvaluation(
        id: id,
        evaluatedAt: DateTime.parse(row['evaluated_at'] as String),
        scores: [
          for (final s in scoreRows)
            VisionScore(
              dimensionName: (s['dimension_name'] as String?) ?? '',
              score: (s['score'] as int?) ?? 0,
            ),
        ],
      ));
    }
    return evaluations;
  }

  Future<VisionEvaluation?> getLatestEvaluation() async {
    final list = await getEvaluations();
    return list.isEmpty ? null : list.first;
  }

  // ---------- 半年提醒 ----------

  static const _metaKey = 'last_prompt_half';

  /// 当前自然半期标记，如 "2026H2"
  static String currentHalf(DateTime now) {
    final half = now.month <= 6 ? 'H1' : 'H2';
    return '${now.year}$half';
  }

  Future<String?> _getMeta(String key) async {
    final db = await _database;
    final rows = await db.query('vision_meta', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return (rows.first['value'] as String?) ?? '';
  }

  Future<void> _setMeta(String key, String value) async {
    final db = await _database;
    await db.insert('vision_meta', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// 当前半期是否需要提示（该半期无评价 且 本半期未提示过）
  Future<bool> shouldPromptHalfYear() async {
    final now = DateTime.now();
    final half = currentHalf(now);
    final db = await _database;
    final evalCount = Sqflite.firstIntValue(await db.rawQuery('''
      SELECT COUNT(*) FROM vision_evaluation
      WHERE substr(evaluated_at, 1, 10) >= ?
    ''', ['${now.year}-${now.month <= 6 ? '01' : '07'}-01']));
    if ((evalCount ?? 0) > 0) return false;
    final last = await _getMeta(_metaKey);
    return last != half;
  }

  /// 标记本半期已提示
  Future<void> markHalfPrompted() async {
    await _setMeta(_metaKey, currentHalf(DateTime.now()));
  }

  /// 默认 10 维度（预置，可增删）
  static const List<String> _defaultDimensions = [
    '家人和朋友',
    '个人成长与发展',
    '精神',
    '财务',
    '职业或事业',
    '爱情',
    '娱乐休闲',
    '贡献或给予',
    '健康或身材',
    '居住或工作环境',
  ];
}
