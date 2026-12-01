import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/insurance.dart';

class DatabaseService {
  static Database? _db;
  static Future<Database> get db async => _db ??= await _initDb();
  static Future<Database> _initDb() async {
    final path = join(await getDatabasesPath(), 'insurance.db');
    return openDatabase(path, version: 1, onCreate: (db, v) async {
      await db.execute('CREATE TABLE insurance (id INTEGER PRIMARY KEY AUTOINCREMENT, registration TEXT, vin TEXT, endDate TEXT, policyNumber TEXT, brandModel TEXT, company TEXT)');
    });
  }
  static Future<int> insert(Insurance i) async => (await db).insert('insurance', i.toMap());
  static Future<List<Insurance>> getAll() async => (await (await db).query('insurance', orderBy: 'endDate ASC')).map((m) => Insurance.fromMap(m)).toList();
  static Future<int> delete(int id) async => (await db).delete('insurance', where: 'id = ?', whereArgs: [id]);
}
