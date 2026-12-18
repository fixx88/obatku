import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/obat.dart';
import '../models/riwayat.dart';
import '../models/dokter.dart';

class DatabaseService {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  static Future<Database> _initDB() async {
    String path = join(await getDatabasesPath(), 'obatku.db');
    return await openDatabase(
      path,
      version: 5,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE obat(
            id TEXT PRIMARY KEY,
            nama TEXT,
            kategori TEXT,
            dosis TEXT,
            jumlahPerMinum INTEGER,
            stok INTEGER,
            waktuMinum TEXT,
            batasStokMenipis INTEGER
          )
        ''');
        await db.execute('''
          CREATE TABLE riwayat(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            obatId TEXT,
            namaObat TEXT,
            tanggal TEXT,
            diminum INTEGER
          )
        ''');
        await db.execute('''
          CREATE TABLE dokter(
            id TEXT PRIMARY KEY,
            nama TEXT,
            spesialisasi TEXT,
            nomor TEXT
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE riwayat(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              obatId TEXT,
              namaObat TEXT,
              tanggal TEXT,
              diminum INTEGER
            )
          ''');
        }
        if (oldVersion < 3) {
          await db.execute("ALTER TABLE obat ADD COLUMN kategori TEXT DEFAULT 'Lainnya'");
        }
        if (oldVersion < 4) {
          await db.execute('''
            CREATE TABLE dokter(
              id TEXT PRIMARY KEY,
              nama TEXT,
              spesialisasi TEXT,
              nomor TEXT
            )
          ''');
        }
        if (oldVersion < 5) {
          await db.execute("ALTER TABLE obat ADD COLUMN jumlahPerMinum INTEGER DEFAULT 1");
        }
      },
    );
  }

  // ---------- OBAT ----------
  static Future<void> tambahObat(Obat obat) async {
    final db = await database;
    await db.insert('obat', obat.toMap());
  }

  static Future<List<Obat>> getSemuaObat() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('obat');
    return maps.map((map) => Obat.fromMap(map)).toList();
  }

  static Future<void> updateObat(Obat obat) async {
    final db = await database;
    await db.update('obat', obat.toMap(), where: 'id = ?', whereArgs: [obat.id]);
  }

  static Future<void> hapusObat(String id) async {
    final db = await database;
    await db.delete('obat', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- RIWAYAT ----------
  static Future<void> tambahRiwayat(Riwayat riwayat) async {
    final db = await database;
    await db.insert('riwayat', riwayat.toMap());
  }

  static Future<List<Riwayat>> getRiwayat7Hari() async {
    final db = await database;
    final batas = DateTime.now().subtract(const Duration(days: 7));
    final maps = await db.query(
      'riwayat',
      where: 'tanggal >= ?',
      whereArgs: [batas.toIso8601String()],
      orderBy: 'tanggal DESC',
    );
    return maps.map((m) => Riwayat.fromMap(m)).toList();
  }

  static Future<List<Riwayat>> getSemuaRiwayat() async {
    final db = await database;
    final maps = await db.query('riwayat', orderBy: 'tanggal DESC');
    return maps.map((m) => Riwayat.fromMap(m)).toList();
  }

  static Future<void> hapusRiwayat(int id) async {
    final db = await database;
    await db.delete('riwayat', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- DOKTER ----------
  static Future<void> tambahDokter(Dokter dokter) async {
    final db = await database;
    await db.insert('dokter', dokter.toMap());
  }

  static Future<List<Dokter>> getSemuaDokter() async {
    final db = await database;
    final maps = await db.query('dokter');
    return maps.map((m) => Dokter.fromMap(m)).toList();
  }

  static Future<void> hapusDokter(String id) async {
    final db = await database;
    await db.delete('dokter', where: 'id = ?', whereArgs: [id]);
  }
}