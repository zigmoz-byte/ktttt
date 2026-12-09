import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/insurance.dart';

class DatabaseService {
  static Database? _db;
  static Future<Database> get db async => _db ??= await _initDb();
  static Future<Database> _initDb() async {
    final path = join(await getDatabasesPath(), 'insurance.db');
    return openDatabase(path, version: 2, onCreate: (db, v) async {
      await db.execute('CREATE TABLE insurance (id INTEGER PRIMARY KEY AUTOINCREMENT, registration TEXT, vin TEXT, endDate TEXT, policyNumber TEXT, brandModel TEXT, company TEXT, owner TEXT)');
    }, onUpgrade: (db, oldV, newV) async {
      if (oldV < 2) {
        await db.execute('ALTER TABLE insurance ADD COLUMN owner TEXT');
      }
    });
  }
  static Future<int> insert(Insurance i) async => (await db).insert('insurance', i.toMap());
  static Future<int> update(Insurance i) async => (await db).update('insurance', i.toMap(), where: 'id = ?', whereArgs: [i.id]);
  static Future<List<Insurance>> getAll() async => (await (await db).query('insurance', orderBy: 'endDate ASC')).map((m) => Insurance.fromMap(m)).toList();
  static Future<int?> getLastId() async {
    final result = await (await db).rawQuery("SELECT MAX(id) as id FROM insurance");
    return result.first["id"] as int?;
  }
  static Future<int> delete(int id) async => (await db).delete('insurance', where: 'id = ?', whereArgs: [id]);
}
