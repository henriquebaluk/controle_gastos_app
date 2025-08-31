import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

import '../models/expense.dart';

class DbService {
  static final DbService _instance = DbService._internal();
  factory DbService() => _instance;
  DbService._internal();

  static const _kWebKey = 'expenses_json_v1';

  Future<List<Map<String, dynamic>>> _webLoadRaw() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kWebKey);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      return decoded.cast<Map<String, dynamic>>();
    }
    return <Map<String, dynamic>>[];
  }

  Future<void> _webSaveRaw(List<Map<String, dynamic>> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kWebKey, jsonEncode(list));
  }

  Database? _db;

  Future<Database> get _database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'expenses.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE expenses(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            description TEXT NOT NULL,
            value REAL NOT NULL,
            date INTEGER NOT NULL
          );
        ''');
      },
    );
    return _db!;
  }

  // --------- API PÚBLICA ----------
  Future<int> insertExpense(Expense e) async {
    if (kIsWeb) {
      final list = await _webLoadRaw();
      final newId = list.isEmpty
          ? 1
          : (list.map((m) => (m['id'] ?? 0) as int).fold<int>(0, math.max) + 1);
      final map = e.toMap()..['id'] = newId;
      list.add(map);
      await _webSaveRaw(list);
      return newId;
    } else {
      final db = await _database;
      return await db.insert('expenses', e.toMap());
    }
  }

  Future<List<Expense>> listExpenses() async {
    if (kIsWeb) {
      final list = await _webLoadRaw();
      // ordena mais recentes primeiro
      list.sort((a, b) {
        final ad = (a['date'] ?? 0) as int;
        final bd = (b['date'] ?? 0) as int;
        final ai = (a['id'] ?? 0) as int;
        final bi = (b['id'] ?? 0) as int;
        final byDate = bd.compareTo(ad);
        return byDate != 0 ? byDate : bi.compareTo(ai);
      });
      return list.map((m) => Expense.fromMap(m)).toList();
    } else {
      final db = await _database;
      final result = await db.query('expenses', orderBy: 'date DESC, id DESC');
      return result.map((m) => Expense.fromMap(m)).toList();
    }
  }

  Future<int> updateExpense(Expense e) async {
    if (e.id == null) return 0;
    if (kIsWeb) {
      final list = await _webLoadRaw();
      final idx = list.indexWhere((m) => m['id'] == e.id);
      if (idx == -1) return 0;
      list[idx] = e.toMap()..['id'] = e.id;
      await _webSaveRaw(list);
      return 1;
    } else {
      final db = await _database;
      return await db.update(
        'expenses',
        e.toMap(),
        where: 'id = ?',
        whereArgs: [e.id],
      );
    }
  }

  Future<int> deleteExpense(int id) async {
    if (kIsWeb) {
      final list = await _webLoadRaw();
      final newList = list.where((m) => m['id'] != id).toList();
      final changed = newList.length != list.length;
      if (changed) await _webSaveRaw(newList);
      return changed ? 1 : 0;
    } else {
      final db = await _database;
      return await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
    }
  }
}
