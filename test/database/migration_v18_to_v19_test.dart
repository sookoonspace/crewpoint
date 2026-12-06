import 'package:crewpoint_app/app/core/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

/// Drift v18→v19 (#254): events keep their name and description in other
/// languages as JSON. Existing events have none until the next sync.
void main() {
  Database v18({bool partly = false}) {
    final raw = sqlite3.openInMemory();
    raw.execute(
      'CREATE TABLE events (id TEXT NOT NULL PRIMARY KEY, '
      'title TEXT NOT NULL, creator_id TEXT NOT NULL'
      "${partly ? ", translations TEXT NOT NULL DEFAULT '{}'" : ''});",
    );
    raw.execute(
      "INSERT INTO events (id, title, creator_id) VALUES ('e1', 'Hall', 'u1');",
    );
    raw.execute('PRAGMA user_version = 18');
    return raw;
  }

  test('adds the translations column, empty for existing events', () async {
    final raw = v18();
    final db = AppDatabase(NativeDatabase.opened(raw));
    final row = (await db.customSelect('SELECT * FROM events').get()).single;
    expect(row.data['translations'], '{}');
    expect(raw.select('PRAGMA user_version').first.values.first, 19);
    await db.close();
  });

  test('is safe to re-run after a partial migration', () async {
    final raw = v18(partly: true);
    final db = AppDatabase(NativeDatabase.opened(raw));
    final row = (await db.customSelect('SELECT * FROM events').get()).single;
    expect(row.data['translations'], '{}');
    await db.close();
  });

  test('schemaVersion is 19', () {
    final db = AppDatabase(NativeDatabase.memory());
    expect(db.schemaVersion, 19);
    db.close();
  });
}
