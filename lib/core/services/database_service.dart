import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:drip_stop/models/subscription_model.dart';

/// Offline SQLite persistence layer for DripStop.
class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  static const String _dbName = 'dripstop.db';
  static const int _dbVersion = 2;
  static const String tableSubscriptions = 'subscriptions';
  static const String tableAppMeta = 'app_meta';

  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) {
      return _db!;
    }
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);
    return openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $tableSubscriptions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            category TEXT NOT NULL,
            amount REAL NOT NULL,
            currency TEXT NOT NULL DEFAULT 'USD',
            billing_cycle TEXT NOT NULL,
            start_date TEXT NOT NULL,
            reminder_days INTEGER NOT NULL DEFAULT 3,
            status TEXT NOT NULL DEFAULT 'active',
            color_hex TEXT NOT NULL,
            icon_key TEXT NOT NULL,
            notes TEXT
          )
        ''');

        await _createIndexes(db);

        await db.execute('''
          CREATE TABLE $tableAppMeta (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createIndexes(db);
        }
      },
    );
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_subscriptions_status ON $tableSubscriptions(status)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_subscriptions_category ON $tableSubscriptions(category)',
    );
  }

  Future<List<SubscriptionModel>> getAllSubscriptions() async {
    final db = await database;
    final rows = await db.query(tableSubscriptions, orderBy: 'id DESC');
    return rows.map(SubscriptionModel.fromMap).toList();
  }

  Future<SubscriptionModel> insertSubscription(SubscriptionModel sub) async {
    final db = await database;
    final map = sub.copyWith(clearId: true).toMap();
    final id = await db.insert(
      tableSubscriptions,
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return sub.copyWith(id: id);
  }

  Future<int> updateSubscription(SubscriptionModel sub) async {
    if (sub.id == null) {
      throw ArgumentError('Cannot update a subscription without an id.');
    }
    final db = await database;
    return db.update(
      tableSubscriptions,
      sub.toMap(),
      where: 'id = ?',
      whereArgs: [sub.id],
    );
  }

  Future<int> deleteSubscription(int id) async {
    final db = await database;
    return db.delete(
      tableSubscriptions,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteAllSubscriptions() async {
    final db = await database;
    await db.delete(tableSubscriptions);
  }

  Future<List<SubscriptionModel>> insertBatchSubscriptions(
    List<SubscriptionModel> subscriptions,
  ) async {
    final db = await database;
    final inserted = <SubscriptionModel>[];
    await db.transaction((txn) async {
      for (final sub in subscriptions) {
        final id = await txn.insert(
          tableSubscriptions,
          sub.copyWith(clearId: true).toMap(),
        );
        inserted.add(sub.copyWith(id: id));
      }
    });
    return inserted;
  }

  Future<List<SubscriptionModel>> replaceAllSubscriptions(
    List<SubscriptionModel> subscriptions,
  ) async {
    final db = await database;
    final inserted = <SubscriptionModel>[];
    await db.transaction((txn) async {
      await txn.delete(tableSubscriptions);
      for (final sub in subscriptions) {
        final id = await txn.insert(
          tableSubscriptions,
          sub.copyWith(clearId: true).toMap(),
        );
        inserted.add(sub.copyWith(id: id));
      }
    });
    return inserted;
  }

  Future<String?> getMeta(String key) async {
    final db = await database;
    final rows = await db.query(
      tableAppMeta,
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setMeta(String key, String value) async {
    final db = await database;
    await db.insert(
      tableAppMeta,
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> close() async {
    final db = _db;
    if (db != null && db.isOpen) {
      await db.close();
      _db = null;
    }
  }
}
