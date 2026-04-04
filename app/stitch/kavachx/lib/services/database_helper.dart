import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('kavachx.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY';
    const boolType = 'INTEGER NOT NULL';
    const doubleType = 'REAL NOT NULL';
    const textType = 'TEXT NOT NULL';
    const timeType = 'TEXT NOT NULL';

    await db.execute('''
CREATE TABLE emails (
  messageId $idType,
  sender $textType,
  subject $textType,
  htmlBody $textType,
  isPhishing $boolType,
  confidenceScore $doubleType,
  label $textType,
  scannedAt $timeType
)
''');

    await db.execute('''
CREATE TABLE sms (
  messageId $idType,
  sender $textType,
  body $textType,
  isPhishing $boolType,
  confidenceScore $doubleType,
  label $textType,
  scannedAt $timeType
)
''');
  }

  // --- Email Methods ---
  Future<bool> isEmailScanned(String messageId) async {
    final db = await instance.database;
    final maps = await db.query(
      'emails',
      columns: ['messageId'],
      where: 'messageId = ?',
      whereArgs: [messageId],
    );
    return maps.isNotEmpty;
  }

  Future<void> saveEmail(Map<String, dynamic> email) async {
    final db = await instance.database;
    await db.insert('emails', email, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getAllEmails() async {
    final db = await instance.database;
    return await db.query('emails', orderBy: 'scannedAt DESC');
  }

  // --- SMS Methods ---
  Future<bool> isSmsScanned(String messageId) async {
    final db = await instance.database;
    final maps = await db.query(
      'sms',
      columns: ['messageId'],
      where: 'messageId = ?',
      whereArgs: [messageId],
    );
    return maps.isNotEmpty;
  }

  Future<void> saveSms(Map<String, dynamic> sms) async {
    final db = await instance.database;
    await db.insert('sms', sms, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getAllSms() async {
    final db = await instance.database;
    return await db.query('sms', orderBy: 'scannedAt DESC');
  }
}
