import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';
import '../models/prospect_model.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() {
    return _instance;
  }

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    // Initialize FFI for Linux/Windows/macOS
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    final Directory documentsDirectory =
        await getApplicationDocumentsDirectory();
    final String path = join(documentsDirectory.path, 'prospects.db');

    return await openDatabase(path, version: 1, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE prospects(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        profession TEXT,
        phoneNumber TEXT,
        email TEXT,
        country TEXT,
        city TEXT,
        interests TEXT,
        status TEXT
      )
    ''');
    // Ensure phoneNumber is unique
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_phone_number ON prospects(phoneNumber)',
    );
  }

  // Insert prospects in batch for performance and atomicity
  Future<void> insertProspects(List<Prospect> prospects) async {
    final db = await database;

    // Ensure index exists (idempotent) - helpful if DB already created without it
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_phone_number ON prospects(phoneNumber)',
    );

    await db.transaction((txn) async {
      final batch = txn.batch();
      for (var prospect in prospects) {
        batch.insert(
          'prospects',
          prospect.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  // Clear all data (useful before new upload if replacing)
  Future<void> clearAll() async {
    final db = await database;
    await db.delete('prospects');
  }

  // Get prospects with filtering and searching
  Future<List<Prospect>> getProspects({
    String? query,
    String? country,
    String? profession,
    int? limit,
    int? offset,
  }) async {
    final db = await database;
    String whereClause = '1 = 1';
    List<dynamic> args = [];

    if (query != null && query.isNotEmpty) {
      whereClause += ' AND name LIKE ?';
      args.add('%$query%');
    }

    if (country != null && country.isNotEmpty) {
      whereClause += ' AND country = ?';
      args.add(country);
    }

    if (profession != null && profession.isNotEmpty) {
      whereClause += ' AND profession = ?';
      args.add(profession);
    }

    final List<Map<String, dynamic>> maps = await db.query(
      'prospects',
      where: whereClause,
      whereArgs: args,
      limit: limit,
      offset: offset,
      orderBy: 'name ASC', // Optional: sort by name
    );

    return List.generate(maps.length, (i) {
      return Prospect.fromMap(maps[i]);
    });
  }

  // Get count of prospects with filtering
  Future<int> getProspectsCount({
    String? query,
    String? country,
    String? profession,
  }) async {
    final db = await database;
    String whereClause = '1 = 1';
    List<dynamic> args = [];

    if (query != null && query.isNotEmpty) {
      whereClause += ' AND name LIKE ?';
      args.add('%$query%');
    }

    if (country != null && country.isNotEmpty) {
      whereClause += ' AND country = ?';
      args.add(country);
    }

    if (profession != null && profession.isNotEmpty) {
      whereClause += ' AND profession = ?';
      args.add(profession);
    }

    return _firstIntValue(
          await db.query(
            'prospects',
            columns: ['COUNT(*)'],
            where: whereClause,
            whereArgs: args,
          ),
        ) ??
        0;
  }

  // Update status of a prospect
  Future<void> updateStatus(String phoneNumber, String newStatus) async {
    final db = await database;
    await db.update(
      'prospects',
      {'status': newStatus},
      where: 'phoneNumber = ?',
      whereArgs: [phoneNumber],
    );
  }

  // Get unique countries for filter dropdown
  Future<List<String>> getUniqueCountries() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT DISTINCT country FROM prospects ORDER BY country',
    );
    return result
        .map((e) => e['country'] as String)
        .where((e) => e.isNotEmpty)
        .toList();
  }

  // Get unique professions for filter dropdown
  Future<List<String>> getUniqueProfessions() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT DISTINCT profession FROM prospects ORDER BY profession',
    );
    return result
        .map((e) => e['profession'] as String)
        .where((e) => e.isNotEmpty)
        .toList();
  }

  // Get statistics for dashboard
  Future<Map<String, int>> getStats() async {
    final db = await database;
    final total =
        _firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM prospects')) ??
        0;

    // Status counts
    final newCount =
        _firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM prospects WHERE status = 'new'",
          ),
        ) ??
        0;
    final calledCount =
        _firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM prospects WHERE status = 'called'",
          ),
        ) ??
        0;
    final convertedCount =
        _firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM prospects WHERE status = 'converted'",
          ),
        ) ??
        0;
    final rejectedCount =
        _firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM prospects WHERE status = 'rejected'",
          ),
        ) ??
        0;

    return {
      'total': total,
      'new': newCount,
      'called': calledCount,
      'converted': convertedCount,
      'rejected': rejectedCount,
    };
  }

  int? _firstIntValue(List<Map<String, Object?>> list) {
    if (list.isNotEmpty) {
      final firstRow = list.first;
      if (firstRow.isNotEmpty) {
        return firstRow.values.first as int?;
      }
    }
    return null;
  }
}
