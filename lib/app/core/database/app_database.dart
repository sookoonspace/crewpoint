import 'package:drift/drift.dart';

part 'app_database.g.dart';

/// Users table — local cache of authenticated users.
class Users extends Table {
  TextColumn get id => text()();
  TextColumn get email => text()();
  TextColumn get displayName => text().nullable()();
  TextColumn get photoUrl => text().nullable()();
  TextColumn get paymentMethod => text().nullable()();
  TextColumn get paymentHandle => text().nullable()();
  TextColumn get venmoHandle => text().nullable()();
  TextColumn get cashappHandle => text().nullable()();
  TextColumn get currency => text().withDefault(const Constant('USD'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Events table — core event data.
class Events extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get description => text().nullable()();
  // Display text only since schema v9 (Req 21). Empty for newer events.
  TextColumn get eventType => text().withDefault(const Constant('custom'))();
  TextColumn get creatorId => text()();
  DateTimeColumn get startDate => dateTime().nullable()();
  DateTimeColumn get endDate => dateTime().nullable()();
  TextColumn get adminIds => text().withDefault(const Constant('[]'))(); // JSON
  TextColumn get memberIds =>
      text().withDefault(const Constant('[]'))(); // JSON
  TextColumn get status => text().withDefault(const Constant('active'))();
  TextColumn get currency => text().withDefault(const Constant('USD'))();
  TextColumn get templateId => text().withDefault(const Constant('blank'))();
  TextColumn get organizerId => text().nullable()();
  TextColumn get timeZone => text().withDefault(const Constant('UTC'))();
  TextColumn get venues => text().withDefault(const Constant('[]'))(); // JSON
  TextColumn get languages =>
      text().withDefault(const Constant('["en"]'))(); // JSON
  TextColumn get modules => text().withDefault(
    const Constant('{"tasks":true,"budget":true,"chat":true}'),
  )(); // JSON
  TextColumn get labels => text().withDefault(const Constant('{}'))(); // JSON
  TextColumn get settings => text().withDefault(const Constant('{}'))(); // JSON
  IntColumn get capacity => integer().nullable()();
  IntColumn get memberLimit => integer().nullable()();
  // Since v13 (#80): how many people are in the event, kept by the server.
  // Null on rows synced before, which count the member array.
  IntColumn get memberCount => integer().nullable()();
  BoolColumn get dateOnly => boolean().withDefault(const Constant(false))();
  // Since v11 (#66): the signed-in person's access, from their member
  // document. Null on rows synced before, which fall back to the arrays.
  TextColumn get viewerId => text().nullable()();
  TextColumn get myRoleIds => text().nullable()(); // JSON
  TextColumn get myPermissions => text().nullable()(); // JSON
  // Since v18 (Spec #186): the cover photo's Storage path and when it last
  // changed, so thumbnails show on an offline cold start.
  TextColumn get coverPath => text().nullable()();
  DateTimeColumn get coverUpdatedAt => dateTime().nullable()();
  // Since v19 (#254): the name and description in other languages,
  // `{gu: {title, description}}`.
  TextColumn get translations =>
      text().withDefault(const Constant('{}'))(); // JSON
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Tasks table — tasks within events.
class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get eventId => text().references(Events, #id)();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get description => text().nullable()();
  TextColumn get assigneeId => text().nullable().references(Users, #id)();
  TextColumn get createdBy => text().nullable().references(Users, #id)();
  TextColumn get status =>
      text().withDefault(const Constant('todo'))(); // todo, inProgress, done
  IntColumn get priority => integer().withDefault(const Constant(0))();
  DateTimeColumn get dueDate => dateTime().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  TextColumn get completedBy => text().nullable().references(Users, #id)();
  RealColumn get budgetEstimate => real().nullable()();

  /// The task's crew (Req 72), or null.
  TextColumn get crewId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Task checklist items — child rows of a task.
class TaskChecklistItems extends Table {
  TextColumn get id => text()();
  TextColumn get taskId => text().references(Tasks, #id)();
  TextColumn get content => text()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Chat messages table — local cache.
class ChatMessages extends Table {
  TextColumn get id => text()();
  TextColumn get eventId => text().references(Events, #id)();
  TextColumn get senderId => text().references(Users, #id)();
  TextColumn get content => text()();
  BoolColumn get isHighPriority =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get urgentPushSkipped =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get timestamp => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// `settlement` for settlement and dispute notices, else null (#85).
  TextColumn get kind => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Expenses table — budget tracking.
class Expenses extends Table {
  TextColumn get id => text()();
  TextColumn get eventId => text().references(Events, #id)();
  TextColumn get payerId => text().references(Users, #id)();
  RealColumn get amount => real()();
  TextColumn get description => text().nullable()();
  TextColumn get receiptPath => text().nullable()();
  BoolColumn get isDonation => boolean().withDefault(const Constant(false))();
  BoolColumn get isPayment => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Expense splits — per-user share of an expense.
class ExpenseSplits extends Table {
  TextColumn get expenseId => text().references(Expenses, #id)();
  TextColumn get userId => text().references(Users, #id)();
  RealColumn get amount => real()();

  @override
  Set<Column> get primaryKey => {expenseId, userId};
}

/// Per-user, per-event last-read timestamp powering the global chat
/// inbox unread badges. Source of truth is Firestore
/// (`users/{uid}/chatReads/{eventId}`); this table is the local cache.
class ChatReads extends Table {
  TextColumn get eventId => text()();
  TextColumn get uid => text()();
  DateTimeColumn get lastReadAt => dateTime()();

  /// The chat summary's message count when read (#86, Req 57a).
  IntColumn get readCount => integer().nullable()();

  @override
  Set<Column> get primaryKey => {eventId, uid};
}

/// An event's schedule (#81, Req 48), mirrored from
/// `events/{eventId}/sessions`. Tags and eligibility are stored as JSON.
class Sessions extends Table {
  TextColumn get id => text()();
  TextColumn get eventId => text()();
  TextColumn get title => text()();
  DateTimeColumn get startAt => dateTime()();
  DateTimeColumn get endAt => dateTime().nullable()();
  BoolColumn get timeTbc => boolean().withDefault(const Constant(false))();
  TextColumn get venueId => text().nullable()();
  BoolColumn get locationTba => boolean().withDefault(const Constant(false))();
  TextColumn get type => text().nullable()();
  TextColumn get tags => text().withDefault(const Constant('[]'))();
  IntColumn get capacity => integer().nullable()();
  TextColumn get eligibility => text().withDefault(const Constant('{}'))();
  BoolColumn get hidden => boolean().withDefault(const Constant(false))();

  /// The session's own attendance rule, or null to follow the event (#82).
  TextColumn get attendance => text().nullable()();

  @override
  Set<Column> get primaryKey => {eventId, id};
}

/// The signed-in person's own participant and group records in an event
/// (#82, Req 74), so the agenda works offline. [data] is the document as
/// JSON. Rosters are never mirrored.
class MyRecords extends Table {
  TextColumn get eventId => text()();

  /// `participant` or `group`.
  TextColumn get kind => text()();
  TextColumn get id => text()();
  TextColumn get data => text()();

  @override
  Set<Column> get primaryKey => {eventId, kind, id};
}

/// When each mirror last heard from the server, and whether it is now
/// reading from the device's cache (Req 74). Keyed like `tasks/{eventId}`.
class MirrorSyncs extends Table {
  TextColumn get mirrorKey => text()();
  DateTimeColumn get syncedAt => dateTime().nullable()();
  BoolColumn get fromCache => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {mirrorKey};
}

@DriftDatabase(
  tables: [
    Users,
    Events,
    Tasks,
    TaskChecklistItems,
    ChatMessages,
    Expenses,
    ExpenseSplits,
    ChatReads,
    Sessions,
    MyRecords,
    MirrorSyncs,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 19;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 4) {
        await m.addColumn(events, events.currency);
        await m.addColumn(users, users.venmoHandle);
        await m.addColumn(users, users.cashappHandle);
        await m.addColumn(tasks, tasks.createdBy);
        await m.addColumn(tasks, tasks.completedAt);
        await m.addColumn(tasks, tasks.completedBy);
        await m.createTable(taskChecklistItems);
        await m.createTable(expenseSplits);
      }
      if (from < 5) {
        // Drop the FK on Events.creatorId. SQLite cannot drop FKs in
        // place, so Drift's TableMigration rebuilds the table: creates a
        // shadow with the new schema (no FK), copies rows, drops the
        // original, renames. Architectural rationale lives in the
        // Firestore-Write / Drift-Read spec — events are mirrored from
        // Firestore and don't depend on a Drift Users row existing.
        // `TableMigration` is marked experimental by Drift, but it is the
        // only supported way to drop an FK and this migration is already
        // shipped at schema v5. Suppressed narrowly rather than repo-wide
        // so a genuinely new experimental API still trips the analyzer.
        // ignore: experimental_member_use
        await m.alterTable(TableMigration(events));
      }
      if (from < 6) {
        await m.addColumn(tasks, tasks.budgetEstimate);
      }
      if (from < 7) {
        // Idempotent: a prior partial-migration run may have left the
        // table already present. CREATE TABLE IF NOT EXISTS is the safe
        // form for crash-tolerant migrations.
        await customStatement(
          'CREATE TABLE IF NOT EXISTS chat_reads ('
          'event_id TEXT NOT NULL, '
          'uid TEXT NOT NULL, '
          'last_read_at INTEGER NOT NULL, '
          'PRIMARY KEY (event_id, uid)'
          ')',
        );
      }
      if (from < 8) {
        // Safe to re-run after a partial migration, like the step above.
        final columns = await customSelect(
          'PRAGMA table_info(chat_messages)',
        ).get();
        final hasColumn = columns.any(
          (c) => c.data['name'] == 'urgent_push_skipped',
        );
        if (columns.isNotEmpty && !hasColumn) {
          await m.addColumn(chatMessages, chatMessages.urgentPushSkipped);
        }
      }
      if (from < 9) {
        // Safe to re-run after a partial migration, like the steps above.
        final existing = await customSelect('PRAGMA table_info(events)').get();
        final names = existing.map((c) => c.data['name']).toSet();
        final added = <String, GeneratedColumn<Object>>{
          'template_id': events.templateId,
          'organizer_id': events.organizerId,
          'time_zone': events.timeZone,
          'venues': events.venues,
          'languages': events.languages,
          'modules': events.modules,
          'labels': events.labels,
          'settings': events.settings,
          'capacity': events.capacity,
          'member_limit': events.memberLimit,
        };
        for (final entry in added.entries) {
          if (existing.isNotEmpty && !names.contains(entry.key)) {
            await m.addColumn(events, entry.value);
          }
        }
      }
      if (from < 10) {
        // Safe to re-run after a partial migration, like the steps above.
        final existing = await customSelect('PRAGMA table_info(events)').get();
        final hasColumn = existing.any((c) => c.data['name'] == 'date_only');
        if (existing.isNotEmpty && !hasColumn) {
          await m.addColumn(events, events.dateOnly);
        }
      }
      if (from < 11) {
        final existing = await customSelect('PRAGMA table_info(events)').get();
        final names = existing.map((c) => c.data['name']).toSet();
        final added = <String, GeneratedColumn<Object>>{
          'viewer_id': events.viewerId,
          'my_role_ids': events.myRoleIds,
          'my_permissions': events.myPermissions,
        };
        for (final entry in added.entries) {
          if (existing.isNotEmpty && !names.contains(entry.key)) {
            await m.addColumn(events, entry.value);
          }
        }
      }
      if (from < 12) {
        // A task's crew (#68). Safe to re-run, like the steps above.
        final existing = await customSelect('PRAGMA table_info(tasks)').get();
        final hasColumn = existing.any((c) => c.data['name'] == 'crew_id');
        if (existing.isNotEmpty && !hasColumn) {
          await m.addColumn(tasks, tasks.crewId);
        }
      }
      if (from < 13) {
        // An event's member count (#80). Safe to re-run, like the steps above.
        final existing = await customSelect('PRAGMA table_info(events)').get();
        final hasColumn = existing.any((c) => c.data['name'] == 'member_count');
        if (existing.isNotEmpty && !hasColumn) {
          await m.addColumn(events, events.memberCount);
        }
      }
      if (from < 14) {
        // The schedule mirror (#81). Safe to re-run, like the steps above.
        final existing = await customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name = 'sessions'",
        ).get();
        if (existing.isEmpty) await m.createTable(sessions);
      }
      if (from < 15) {
        // Attendance (#82). Safe to re-run, like the steps above.
        final columns = await customSelect('PRAGMA table_info(sessions)').get();
        if (!columns.any((c) => c.data['name'] == 'attendance')) {
          await m.addColumn(sessions, sessions.attendance);
        }
        final tables = (await customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table'",
        ).get()).map((r) => r.data['name']).toSet();
        if (!tables.contains('my_records')) await m.createTable(myRecords);
        if (!tables.contains('mirror_syncs')) await m.createTable(mirrorSyncs);
      }
      if (from < 16) {
        // A chat message's kind (#85). Safe to re-run, like the steps above.
        final columns = await customSelect(
          'PRAGMA table_info(chat_messages)',
        ).get();
        if (columns.isNotEmpty &&
            !columns.any((c) => c.data['name'] == 'kind')) {
          await m.addColumn(chatMessages, chatMessages.kind);
        }
      }
      if (from < 17) {
        // A read marker's message count (#86). Safe to re-run.
        final columns = await customSelect(
          'PRAGMA table_info(chat_reads)',
        ).get();
        if (columns.isNotEmpty &&
            !columns.any((c) => c.data['name'] == 'read_count')) {
          await m.addColumn(chatReads, chatReads.readCount);
        }
      }
      if (from < 18) {
        // An event's cover photo (Spec #186 Req 43). Safe to re-run.
        final columns = await customSelect('PRAGMA table_info(events)').get();
        final names = columns.map((c) => c.data['name']).toSet();
        if (columns.isNotEmpty && !names.contains('cover_path')) {
          await m.addColumn(events, events.coverPath);
        }
        if (columns.isNotEmpty && !names.contains('cover_updated_at')) {
          await m.addColumn(events, events.coverUpdatedAt);
        }
      }
      if (from < 19) {
        // The name and description in Gujarati (#254). Safe to re-run.
        final columns = await customSelect('PRAGMA table_info(events)').get();
        if (columns.isNotEmpty &&
            !columns.any((c) => c.data['name'] == 'translations')) {
          await m.addColumn(events, events.translations);
        }
      }
    },
  );
}
