import 'dart:convert';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';
import 'note.dart';

/// Encrypted SQLite (SQLCipher). The random 256-bit key lives in the
/// Android Keystore / iOS Keychain via flutter_secure_storage, never in code.
class NoteDb {
  NoteDb._();
  static final NoteDb instance = NoteDb._();

  final _secure = const FlutterSecureStorage();
  Database? _db;

  Future<String> _passphrase() async {
    var key = await _secure.read(key: 'db_key');
    if (key == null) {
      final rnd = Random.secure();
      key = base64UrlEncode(List<int>.generate(32, (_) => rnd.nextInt(256)));
      await _secure.write(key: 'db_key', value: key);
    }
    return key;
  }

  Future<Database> get _database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'notes_encrypted.db');
    return openDatabase(
      path,
      password: await _passphrase(),
      version: 1,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE notes(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          body TEXT NOT NULL,
          updated_at INTEGER NOT NULL
        )'''),
    );
  }

  // CREATE
  Future<int> insert(Note n) async =>
      (await _database).insert('notes', n.toMap()..remove('id'));

  // READ (optional search)
  Future<List<Note>> all({String query = ''}) async {
    final rows = await (await _database).query(
      'notes',
      where: query.isEmpty ? null : 'title LIKE ? OR body LIKE ?',
      whereArgs: query.isEmpty ? null : ['%$query%', '%$query%'],
      orderBy: 'updated_at DESC',
    );
    return rows.map(Note.fromMap).toList();
  }

  // UPDATE
  Future<int> update(Note n) async => (await _database)
      .update('notes', n.toMap(), where: 'id = ?', whereArgs: [n.id]);

  // DELETE
  Future<int> delete(int id) async =>
      (await _database).delete('notes', where: 'id = ?', whereArgs: [id]);
}
