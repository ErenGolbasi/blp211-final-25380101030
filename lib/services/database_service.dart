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
      // 2: session tablosu (oturumu hatırlama), 3: deleted_scans (silinenler)
      version: 3,
      // Yabancı anahtar (ON DELETE CASCADE) için gerekli.
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      // Eski sürümden güncelleyen telefonda yalnızca yeni tablo eklenir; hesaplar kalır.
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createSessionTable(db);
        if (oldVersion < 3) await _createDeletedScansTable(db);
      },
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
        await _createSessionTable(db);
        await _createDeletedScansTable(db);
      },
    );
  }

  // Geçmişten silinen taramalar. Ekranda gösterilmez, telefonda saklanır.
  // Hesap silinirse (ON DELETE CASCADE) bunlar da silinir.
  Future<void> _createDeletedScansTable(Database db) {
    return db.execute('''
CREATE TABLE deleted_scans(
  id INTEGER PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at TEXT NOT NULL,
  source TEXT NOT NULL,
  product_name TEXT,
  status TEXT NOT NULL,
  findings TEXT NOT NULL,
  analyzed_text TEXT,
  deleted_at TEXT NOT NULL
)''');
  }

  // Açık oturum: en fazla bir satır, yalnızca kullanıcının numarası (şifre yok).
  Future<void> _createSessionTable(Database db) {
    return db.execute('''
CREATE TABLE session(
  id INTEGER PRIMARY KEY CHECK (id = 1),
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE
)''');
  }
}
