import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// 记账渠道
enum ExpenseChannel {
  wechat('微信支付', 0),
  bank('银行支付', 1);

  final String label;
  final int code;

  const ExpenseChannel(this.label, this.code);

  static ExpenseChannel fromCode(int code) =>
      code == 0 ? ExpenseChannel.wechat : ExpenseChannel.bank;
}

/// 单条消费记录
class ExpenseRecord {
  final int? id;
  final String date; // yyyy-MM-dd
  final ExpenseChannel channel;
  final double amount;

  const ExpenseRecord({
    this.id,
    required this.date,
    required this.channel,
    required this.amount,
  });

  factory ExpenseRecord.fromMap(Map<String, Object?> map) => ExpenseRecord(
        id: map['id'] as int,
        date: map['date'] as String,
        channel: ExpenseChannel.fromCode(map['channel'] as int),
        amount: (map['amount'] as num).toDouble(),
      );
}

/// 记账助手本地数据库
class ExpenseDb {
  ExpenseDb._();

  static final ExpenseDb instance = ExpenseDb._();

  static const _dbName = 'expense.db';
  static const _table = 'expense';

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
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        channel INTEGER NOT NULL,
        amount REAL NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_expense_date ON $_table (date)');
  }

  /// 未来新增表/字段时，在 _createSchema 和 _ensureSchema 中同步添加即可
  Future<void> _ensureSchema(Database db) async {
    await _createSchema(db);
  }

  /// 查询指定日期的记录
  Future<List<ExpenseRecord>> getByDate(String date) async {
    final db = await _database;
    final rows = await db.query(
      _table,
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'id DESC',
    );
    return rows.map(ExpenseRecord.fromMap).toList();
  }

  /// 查询指定月份（yyyy-MM）的记录
  Future<List<ExpenseRecord>> getByMonth(String yearMonth) async {
    final db = await _database;
    final rows = await db.query(
      _table,
      where: 'date LIKE ?',
      whereArgs: ['$yearMonth%'],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(ExpenseRecord.fromMap).toList();
  }

  /// 新增记录
  Future<void> insert({
    required String date,
    required ExpenseChannel channel,
    required double amount,
  }) async {
    final db = await _database;
    await db.insert(_table, {
      'date': date,
      'channel': channel.code,
      'amount': amount,
    });
  }

  /// 删除记录
  Future<void> delete(int id) async {
    final db = await _database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }
}
