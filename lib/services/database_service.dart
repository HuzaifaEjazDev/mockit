import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/creation_model.dart';

class DatabaseService {
  static Database? _database;
  static const String _tableName = 'creations';
  
  static Future<Database> get database async {
    if (_database != null) return _database!;
    
    _database = await _initDB();
    return _database!;
  }
  
  static Future<Database> _initDB() async {
    String path = join(await getDatabasesPath(), 'mockit_creations.db');
    
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) {
        return db.execute('''
          CREATE TABLE $_tableName(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            imageData TEXT NOT NULL,
            productType TEXT NOT NULL,
            variant TEXT NOT NULL,
            createdAt TEXT NOT NULL,
            taskKey TEXT
          )
        ''');
      },
    );
  }
  
  // Insert a new creation
  static Future<int> insertCreation(Creation creation) async {
    final db = await database;
    return await db.insert(_tableName, creation.toMap());
  }
  
  // Get all creations
  static Future<List<Creation>> getAllCreations() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      orderBy: 'createdAt DESC',
    );
    
    return List.generate(maps.length, (i) {
      return Creation.fromMap(maps[i]);
    });
  }
  
  // Get creation by ID
  static Future<Creation?> getCreationById(int id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
    
    if (maps.isNotEmpty) {
      return Creation.fromMap(maps.first);
    }
    return null;
  }
  
  // Update a creation
  static Future<int> updateCreation(Creation creation) async {
    final db = await database;
    return await db.update(
      _tableName,
      creation.toMap(),
      where: 'id = ?',
      whereArgs: [creation.id],
    );
  }
  
  // Delete a creation
  static Future<int> deleteCreation(int id) async {
    final db = await database;
    return await db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
  
  // Delete all creations
  static Future<int> deleteAllCreations() async {
    final db = await database;
    return await db.delete(_tableName);
  }
  
  // Get creations count
  static Future<int> getCreationsCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) FROM $_tableName');
    return Sqflite.firstIntValue(result) ?? 0;
  }
  
  // Close database
  static Future<void> closeDatabase() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
