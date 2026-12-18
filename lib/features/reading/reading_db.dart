import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// 读书笔记
class BookNote {
  final int? id;
  final String title;
  final String author;
  final String freeText;
  final DateTime createdAt;
  final DateTime updatedAt;

  const BookNote({
    this.id,
    required this.title,
    required this.author,
    required this.freeText,
    required this.createdAt,
    required this.updatedAt,
  });

  factory BookNote.fromMap(Map<String, Object?> map) => BookNote(
        id: map['id'] as int,
        title: (map['title'] as String?) ?? '',
        author: (map['author'] as String?) ?? '',
        freeText: (map['free_text'] as String?) ?? '',
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: DateTime.parse(map['updated_at'] as String),
      );
}

/// 复盘问题（含答案）
class BookQuestion {
  final int? id;
  final int noteId;
  final String question;
  final String answer;
  final int sortOrder;

  const BookQuestion({
    this.id,
    required this.noteId,
    required this.question,
    required this.answer,
    required this.sortOrder,
  });

  factory BookQuestion.fromMap(Map<String, Object?> map) => BookQuestion(
        id: map['id'] as int,
        noteId: map['note_id'] as int,
        question: (map['question'] as String?) ?? '',
        answer: (map['answer'] as String?) ?? '',
        sortOrder: (map['sort_order'] as int?) ?? 0,
      );
}

/// 阅读助手本地数据库
class ReadingDb {
  ReadingDb._();

  static final ReadingDb instance = ReadingDb._();

  static const _dbName = 'reading.db';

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
      CREATE TABLE IF NOT EXISTS book_note (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL DEFAULT '',
        author TEXT NOT NULL DEFAULT '',
        free_text TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS book_question (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        note_id INTEGER NOT NULL,
        question TEXT NOT NULL,
        answer TEXT NOT NULL DEFAULT '',
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_question_note ON book_question (note_id)');
  }

  /// 未来新增表/字段时，在 _createSchema 中同步添加（幂等语句）即可自动升级
  Future<void> _ensureSchema(Database db) async {
    await _createSchema(db);
  }

  /// 新建笔记（自动生成默认问题组），返回笔记 id
  Future<int> createNote(String title, String author) async {
    final db = await _database;
    final now = DateTime.now().toIso8601String();
    final id = await db.insert('book_note', {
      'title': title,
      'author': author,
      'free_text': '',
      'created_at': now,
      'updated_at': now,
    });
    final batch = db.batch();
    for (var i = 0; i < _defaultQuestions.length; i++) {
      batch.insert('book_question', {
        'note_id': id,
        'question': _defaultQuestions[i],
        'answer': '',
        'sort_order': i,
      });
    }
    await batch.commit(noResult: true);
    return id;
  }

  Future<List<BookNote>> getAllNotes() async {
    final db = await _database;
    final rows = await db.query('book_note', orderBy: 'updated_at DESC');
    return rows.map(BookNote.fromMap).toList();
  }

  Future<BookNote?> getNote(int id) async {
    final db = await _database;
    final rows = await db.query('book_note', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return BookNote.fromMap(rows.first);
  }

  Future<void> updateNoteMeta(int id, {required String title, required String author}) async {
    final db = await _database;
    await db.update(
      'book_note',
      {'title': title, 'author': author, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateFreeText(int id, String text) async {
    final db = await _database;
    await db.update(
      'book_note',
      {'free_text': text, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteNote(int id) async {
    final db = await _database;
    await db.transaction((txn) async {
      await txn.delete('book_question', where: 'note_id = ?', whereArgs: [id]);
      await txn.delete('book_note', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<BookQuestion>> getQuestions(int noteId) async {
    final db = await _database;
    final rows = await db.query(
      'book_question',
      where: 'note_id = ?',
      whereArgs: [noteId],
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(BookQuestion.fromMap).toList();
  }

  Future<void> addQuestion(int noteId, String question) async {
    final db = await _database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM book_question WHERE note_id = ?', [noteId]),
    );
    await db.insert('book_question', {
      'note_id': noteId,
      'question': question,
      'answer': '',
      'sort_order': count ?? 0,
    });
  }

  Future<void> updateAnswer(int questionId, String answer) async {
    final db = await _database;
    await db.update('book_question', {'answer': answer}, where: 'id = ?', whereArgs: [questionId]);
    await db.update(
      'book_note',
      {'updated_at': DateTime.now().toIso8601String()},
      where: 'id = (SELECT note_id FROM book_question WHERE id = ?)',
      whereArgs: [questionId],
    );
  }

  Future<void> deleteQuestion(int questionId) async {
    final db = await _database;
    await db.delete('book_question', where: 'id = ?', whereArgs: [questionId]);
  }

  /// 默认复盘问题组（新建笔记时生成，支持增删改）
  static const List<String> _defaultQuestions = [
    '为什么开始读这本书，可以写写你想了解的问题，或是其他任何动机？',
    '读这本书的过程中，可以把任何想写的内容写在这里！',
    '你愿意谈一谈书里的主要内容吗？',
    '读完了这本书之后，你最大的收获是什么？除此之外还有哪些值得说一说的收获与感想？',
    '书中有哪些问题我不同意或者存疑？',
    '读完了这本书之后，你最初选择这本书时想解决的问题或其他动机得到满足了吗？',
    '你如何把这本书推荐给别人？',
  ];
}
