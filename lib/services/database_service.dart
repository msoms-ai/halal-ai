import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/scan_result.dart';

/// Local SQLite database service for persisting successful product scans.
/// Unsuccessful scans are never inserted into this database.
class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  static const String _dbName = 'halal_or_not.db';
  static const int _dbVersion = 1;
  static const String _tableName = 'scan_history';

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            barcode TEXT,
            product_name TEXT NOT NULL,
            brand TEXT,
            description TEXT NOT NULL,
            ingredients_json TEXT NOT NULL,
            status TEXT NOT NULL,
            haram_reason TEXT,
            image_path TEXT,
            image_url TEXT,
            average_price REAL,
            currency_code TEXT NOT NULL,
            price_in_aed REAL,
            country_code TEXT NOT NULL,
            scan_method TEXT NOT NULL,
            source TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<ScanResult> insertScan(ScanResult result) async {
    final db = await database;
    final id = await db.insert(
      _tableName,
      result.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return result.copyWith(id: id);
  }

  Future<List<ScanResult>> getAllScans() async {
    final db = await database;
    final rows = await db.query(
      _tableName,
      orderBy: 'created_at DESC',
    );
    return rows.map(ScanResult.fromMap).toList();
  }

  Future<void> deleteScan(int id) async {
    final db = await database;
    final rows = await db.query(
      _tableName,
      columns: ['image_path'],
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isNotEmpty) {
      final imagePath = rows.first['image_path'] as String?;
      await _deleteLocalFileIfExists(imagePath);
    }
    await db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearAll() async {
    final db = await database;
    final rows = await db.query(_tableName, columns: ['image_path']);
    for (final row in rows) {
      await _deleteLocalFileIfExists(row['image_path'] as String?);
    }
    await db.delete(_tableName);
  }

  Future<void> _deleteLocalFileIfExists(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}
