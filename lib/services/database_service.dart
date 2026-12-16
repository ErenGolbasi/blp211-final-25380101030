// SQLite veritabanını (okibi.db) bir kez açıp tablolarını oluşturan servis.
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  // Açılmış veritabanı; açma başarısız olursa null kalır, sonraki çağrı yeniden dener.
  Database? _db;

  Future<Database> get database async {
    return _db ??= await _open();
  }

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'okibi.db');
    return openDatabase(
      path,
      version: 1,
      // Yabancı anahtar (ON DELETE CASCADE) için gerekli.
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
CREATE TABLE users(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  username TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  salt TEXT NOT NULL,
  created_at TEXT NOT NULL
)''');
        await db.execute('''
CREATE TABLE profile_selections(
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  sensitivity_id TEXT NOT NULL,
  PRIMARY KEY(user_id, sensitivity_id)
)''');
        await db.execute('''
CREATE TABLE scans(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at TEXT NOT NULL,
  source TEXT NOT NULL,
  product_name TEXT,
  status TEXT NOT NULL,
  findings TEXT NOT NULL,
  analyzed_text TEXT
)''');
      },
    );
  }
}
