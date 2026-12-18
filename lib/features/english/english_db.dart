import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// 英语学习笔记（一天一条，日期即标题）
class EnglishNote {
  final String date; // yyyy-MM-dd
  final String word;
  final String sentence;
  final String paragraph;
  final DateTime createdAt;
  final DateTime updatedAt;

  const EnglishNote({
    required this.date,
    required this.word,
    required this.sentence,
    required this.paragraph,
    required this.createdAt,
    required this.updatedAt,
  });

  factory EnglishNote.fromMap(Map<String, Object?> map) => EnglishNote(
        date: map['date'] as String,
        word: (map['word'] as String?) ?? '',
        sentence: (map['sentence'] as String?) ?? '',
        paragraph: (map['paragraph'] as String?) ?? '',
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: DateTime.parse(map['updated_at'] as String),
      );

  bool get isEmpty => word.trim().isEmpty && sentence.trim().isEmpty && paragraph.trim().isEmpty;
}

/// 英语学习本地数据库
class EnglishDb {
  EnglishDb._();

  static final EnglishDb instance = EnglishDb._();

  static const _dbName = 'english.db';
  static const _table = 'english_note';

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
      CREATE TABLE IF NOT EXISTS $_table (
        date TEXT PRIMARY KEY,
        word TEXT NOT NULL DEFAULT '',
        sentence TEXT NOT NULL DEFAULT '',
        paragraph TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  /// 未来新增表/字段时，在 _createSchema 中同步添加（幂等语句）即可自动升级
  Future<void> _ensureSchema(Database db) async {
    await _createSchema(db);
  }

  /// 获取全部笔记，按日期倒序
  Future<List<EnglishNote>> getAllNotes() async {
    final db = await _database;
    final rows = await db.query(_table, orderBy: 'date DESC');
    return rows.map(EnglishNote.fromMap).toList();
  }

  /// 获取指定日期的笔记，不存在返回 null
  Future<EnglishNote?> getNote(String date) async {
    final db = await _database;
    final rows = await db.query(_table, where: 'date = ?', whereArgs: [date], limit: 1);
    if (rows.isEmpty) return null;
    return EnglishNote.fromMap(rows.first);
  }

  /// 新建空笔记（当天无笔记时调用），已存在则返回 false
  Future<bool> createNote(String date) async {
    final db = await _database;
    final now = DateTime.now().toIso8601String();
    final count = await db.insert(
      _table,
      {
        'date': date,
        'word': '',
        'sentence': '',
        'paragraph': '',
        'created_at': now,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    return count > 0;
  }

  /// 更新笔记内容，自动刷新 updated_at
  Future<void> updateNote(String date, {String? word, String? sentence, String? paragraph}) async {
    final db = await _database;
    await db.update(
      _table,
      {
        'word': ?word,
        'sentence': ?sentence,
        'paragraph': ?paragraph,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'date = ?',
      whereArgs: [date],
    );
  }

  Future<void> deleteNote(String date) async {
    final db = await _database;
    await db.delete(_table, where: 'date = ?', whereArgs: [date]);
  }
}
