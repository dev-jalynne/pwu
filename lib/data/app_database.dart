import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

// ─────────────────────────────────────────────
// 데이터 모델
// ─────────────────────────────────────────────

/// 단어 자체의 정보
class WordEntry {
  final int id;
  final String term;
  final String language;
  final DateTime createdAt;
  final DateTime updatedAt;

  const WordEntry({
    required this.id,
    required this.term,
    required this.language,
    required this.createdAt,
    required this.updatedAt,
  });

  factory WordEntry.fromMap(Map<String, Object?> map) {
    return WordEntry(
      id: map['id'] as int,
      term: map['term'] as String,
      language: map['language'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}

/// 사전에서 가져올 뜻 입력 데이터
class DefinitionInput {
  final String partOfSpeech;
  final String definition;
  final int senseOrder;

  const DefinitionInput({
    required this.partOfSpeech,
    required this.definition,
    this.senseOrder = 1,
  });
}

/// 사전에서 가져온 정보
class DictionaryEntry {
  final int id;
  final int wordId;
  final String provider;
  final String? sourceUrl;
  final String? pronunciation;
  final String? audioUrl;
  final String? etymology;
  final DateTime fetchedAt;

  const DictionaryEntry({
    required this.id,
    required this.wordId,
    required this.provider,
    this.sourceUrl,
    this.pronunciation,
    this.audioUrl,
    this.etymology,
    required this.fetchedAt,
  });

  factory DictionaryEntry.fromMap(Map<String, Object?> map) {
    return DictionaryEntry(
      id: map['id'] as int,
      wordId: map['word_id'] as int,
      provider: map['provider'] as String,
      sourceUrl: map['source_url'] as String?,
      pronunciation: map['pronunciation'] as String?,
      audioUrl: map['audio_url'] as String?,
      etymology: map['etymology'] as String?,
      fetchedAt: DateTime.parse(map['fetched_at'] as String),
    );
  }
}

/// 사전에서 가져온 뜻
class DefinitionEntry {
  final int id;
  final int dictionaryEntryId;
  final String partOfSpeech;
  final String definition;
  final int senseOrder;

  const DefinitionEntry({
    required this.id,
    required this.dictionaryEntryId,
    required this.partOfSpeech,
    required this.definition,
    required this.senseOrder,
  });

  factory DefinitionEntry.fromMap(Map<String, Object?> map) {
    return DefinitionEntry(
      id: map['id'] as int,
      dictionaryEntryId: map['dictionary_entry_id'] as int,
      partOfSpeech: map['part_of_speech'] as String,
      definition: map['definition'] as String,
      senseOrder: map['sense_order'] as int,
    );
  }
}

/// 사용자가 직접 기록한 발견 정보
class DiscoveryEntry {
  final int id;
  final int wordId;
  final String? medium;
  final String? sourceTitle;
  final String? note;
  final DateTime discoveredAt;

  const DiscoveryEntry({
    required this.id,
    required this.wordId,
    this.medium,
    this.sourceTitle,
    this.note,
    required this.discoveredAt,
  });

  factory DiscoveryEntry.fromMap(Map<String, Object?> map) {
    return DiscoveryEntry(
      id: map['id'] as int,
      wordId: map['word_id'] as int,
      medium: map['medium'] as String?,
      sourceTitle: map['source_title'] as String?,
      note: map['note'] as String?,
      discoveredAt: DateTime.parse(map['discovered_at'] as String),
    );
  }
}

// ─────────────────────────────────────────────
// 데이터베이스
// ─────────────────────────────────────────────

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _openDatabase();
    return _database!;
  }

  Future<Database> _openDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'pwu.db');

    return openDatabase(
      path,
      version: 2,

      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },

      // 새 데이터베이스 생성
      onCreate: (db, version) async {
        // 1. 단어
        await db.execute('''
          CREATE TABLE words (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            term TEXT NOT NULL,
            language TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE UNIQUE INDEX idx_words_term_language
          ON words (lower(trim(term)), language)
        ''');

        // 2. 사전 출처 및 발음 정보
        await db.execute('''
          CREATE TABLE dictionary_entries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            word_id INTEGER NOT NULL,
            provider TEXT NOT NULL,
            source_url TEXT,
            pronunciation TEXT,
            audio_url TEXT,
            etymology TEXT,
            fetched_at TEXT NOT NULL,
            FOREIGN KEY (word_id)
              REFERENCES words(id)
              ON DELETE CASCADE,
            UNIQUE (word_id, provider)
          )
        ''');

        // 3. 사전의 뜻과 품사
        await db.execute('''
          CREATE TABLE definitions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            dictionary_entry_id INTEGER NOT NULL,
            part_of_speech TEXT NOT NULL,
            definition TEXT NOT NULL,
            sense_order INTEGER NOT NULL DEFAULT 1,
            FOREIGN KEY (dictionary_entry_id)
              REFERENCES dictionary_entries(id)
              ON DELETE CASCADE
          )
        ''');

        // 4. 사전의 유의어
        await db.execute('''
          CREATE TABLE synonyms (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            dictionary_entry_id INTEGER NOT NULL,
            synonym TEXT NOT NULL,
            FOREIGN KEY (dictionary_entry_id)
              REFERENCES dictionary_entries(id)
              ON DELETE CASCADE
          )
        ''');

        // 5. 사용자의 발견 기록
        // 출처와 매체는 기존 데이터 호환을 위해 nullable로 유지한다.
        await db.execute('''
          CREATE TABLE discoveries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            word_id INTEGER NOT NULL,
            medium TEXT,
            source_title TEXT,
            note TEXT,
            discovered_at TEXT NOT NULL,
            FOREIGN KEY (word_id)
              REFERENCES words(id)
              ON DELETE CASCADE
          )
        ''');
      },

      // 기존 데이터베이스 업그레이드
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          // 기존 발견 기록을 보존하면서 새 테이블 생성
          await db.execute('''
            CREATE TABLE discoveries_new (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              word_id INTEGER NOT NULL,
              medium TEXT,
              source_title TEXT,
              note TEXT,
              discovered_at TEXT NOT NULL,
              FOREIGN KEY (word_id)
                REFERENCES words(id)
                ON DELETE CASCADE
            )
          ''');

          // 기존 데이터 복사
          await db.execute('''
            INSERT INTO discoveries_new (
              id,
              word_id,
              medium,
              source_title,
              note,
              discovered_at
            )
            SELECT
              id,
              word_id,
              medium,
              source_title,
              note,
              discovered_at
            FROM discoveries
          ''');

          // 이전 테이블 교체
          await db.execute('DROP TABLE discoveries');

          await db.execute('''
            ALTER TABLE discoveries_new
            RENAME TO discoveries
          ''');
        }
      },
    );
  }

  // ───────────────────────────────────────────
  // 단어 및 사전 정보 저장
  // ───────────────────────────────────────────

  /// 단어, 사전 정보, 개인 발견 기록을 저장한다.
  ///
  /// 같은 단어와 언어가 이미 있으면 기존 단어에 연결한다.
  /// 사전 정보와 개인 발견 기록은 서로 독립적으로 관리한다.
  Future<int> saveWord({
    required String term,
    required String language,

    // 사전 정보
    String? dictionaryProvider,
    String? sourceUrl,
    String? pronunciation,
    String? audioUrl,
    String? etymology,
    List<DefinitionInput> definitions = const [],
    List<String> synonyms = const [],

    // 사용자 발견 정보
    required String medium,
    String? sourceTitle,
    String? note,
  }) async {
    final db = await database;

    final normalizedTerm = term.trim();
    final normalizedLanguage = language.trim();
    final normalizedMedium = medium.trim();
    final normalizedSourceTitle = sourceTitle?.trim();

    if (normalizedTerm.isEmpty) {
      throw ArgumentError('단어를 입력해 주세요.');
    }

    if (normalizedLanguage.isEmpty) {
      throw ArgumentError('언어 정보가 필요합니다.');
    }

    if (normalizedMedium.isEmpty) {
      throw ArgumentError('발견 매체를 선택해 주세요.');
    }

    // 출처가 필수인 매체
    const sourceRequiredMediums = {'책', '영화·드라마', '음악'};

    if (sourceRequiredMediums.contains(normalizedMedium) &&
        (normalizedSourceTitle == null || normalizedSourceTitle.isEmpty)) {
      throw ArgumentError('출처를 입력해 주세요.');
    }

    final now = DateTime.now().toIso8601String();

    return db.transaction((txn) async {
      // 기존 단어 확인
      final existing = await txn.query(
        'words',
        columns: ['id'],
        where: 'lower(trim(term)) = lower(trim(?)) AND language = ?',
        whereArgs: [normalizedTerm, normalizedLanguage],
        limit: 1,
      );

      late final int wordId;

      if (existing.isNotEmpty) {
        wordId = existing.first['id'] as int;

        await txn.update(
          'words',
          {'updated_at': now},
          where: 'id = ?',
          whereArgs: [wordId],
        );
      } else {
        wordId = await txn.insert('words', {
          'term': normalizedTerm,
          'language': normalizedLanguage,
          'created_at': now,
          'updated_at': now,
        });
      }

      // 사전 정보가 전달된 경우에만 저장
      if (dictionaryProvider != null && dictionaryProvider.trim().isNotEmpty) {
        final provider = dictionaryProvider.trim();

        final existingDictionary = await txn.query(
          'dictionary_entries',
          columns: ['id'],
          where: 'word_id = ? AND provider = ?',
          whereArgs: [wordId, provider],
          limit: 1,
        );

        late final int dictionaryEntryId;

        if (existingDictionary.isNotEmpty) {
          dictionaryEntryId = existingDictionary.first['id'] as int;

          await txn.update(
            'dictionary_entries',
            {
              'source_url': sourceUrl,
              'pronunciation': pronunciation,
              'audio_url': audioUrl,
              'etymology': etymology,
              'fetched_at': now,
            },
            where: 'id = ?',
            whereArgs: [dictionaryEntryId],
          );

          // 해당 사전의 이전 뜻과 유의어만 교체
          await txn.delete(
            'definitions',
            where: 'dictionary_entry_id = ?',
            whereArgs: [dictionaryEntryId],
          );

          await txn.delete(
            'synonyms',
            where: 'dictionary_entry_id = ?',
            whereArgs: [dictionaryEntryId],
          );
        } else {
          dictionaryEntryId = await txn.insert('dictionary_entries', {
            'word_id': wordId,
            'provider': provider,
            'source_url': sourceUrl,
            'pronunciation': pronunciation,
            'audio_url': audioUrl,
            'etymology': etymology,
            'fetched_at': now,
          });
        }

        for (final definition in definitions) {
          await txn.insert('definitions', {
            'dictionary_entry_id': dictionaryEntryId,
            'part_of_speech': definition.partOfSpeech,
            'definition': definition.definition,
            'sense_order': definition.senseOrder,
          });
        }

        for (final synonym in synonyms) {
          final value = synonym.trim();

          if (value.isNotEmpty) {
            await txn.insert('synonyms', {
              'dictionary_entry_id': dictionaryEntryId,
              'synonym': value,
            });
          }
        }
      }

      // 사용자 발견 기록 저장
      // 선택적 출처가 비어 있으면 null로 저장한다.
      await txn.insert('discoveries', {
        'word_id': wordId,
        'medium': normalizedMedium,
        'source_title':
            normalizedSourceTitle == null || normalizedSourceTitle.isEmpty
            ? null
            : normalizedSourceTitle,
        'note': (note == null || note.trim().isEmpty) ? null : note.trim(),
        'discovered_at': now,
      });

      return wordId;
    });
  }

  // ───────────────────────────────────────────
  // 데이터 조회
  // ───────────────────────────────────────────

  /// 전체 단어 또는 특정 언어의 단어 가져오기
  Future<List<WordEntry>> getWords({String? language}) async {
    final db = await database;

    final maps = await db.query(
      'words',
      where: language == null ? null : 'language = ?',
      whereArgs: language == null ? null : [language],
      orderBy: 'created_at DESC',
    );

    return maps.map(WordEntry.fromMap).toList();
  }

  /// 특정 단어에 연결된 사전 정보 가져오기
  Future<List<DictionaryEntry>> getDictionaryEntries(int wordId) async {
    final db = await database;

    final maps = await db.query(
      'dictionary_entries',
      where: 'word_id = ?',
      whereArgs: [wordId],
      orderBy: 'provider ASC',
    );

    return maps.map(DictionaryEntry.fromMap).toList();
  }

  /// 특정 사전 항목의 뜻 가져오기
  Future<List<DefinitionEntry>> getDefinitions(int dictionaryEntryId) async {
    final db = await database;

    final maps = await db.query(
      'definitions',
      where: 'dictionary_entry_id = ?',
      whereArgs: [dictionaryEntryId],
      orderBy: 'sense_order ASC',
    );

    return maps.map(DefinitionEntry.fromMap).toList();
  }

  /// 특정 사전 항목의 유의어 가져오기
  Future<List<String>> getSynonyms(int dictionaryEntryId) async {
    final db = await database;

    final maps = await db.query(
      'synonyms',
      columns: ['synonym'],
      where: 'dictionary_entry_id = ?',
      whereArgs: [dictionaryEntryId],
      orderBy: 'id ASC',
    );

    return maps.map((map) => map['synonym'] as String).toList();
  }

  /// 특정 단어의 발견 기록 가져오기
  Future<List<DiscoveryEntry>> getDiscoveries(int wordId) async {
    final db = await database;

    final maps = await db.query(
      'discoveries',
      where: 'word_id = ?',
      whereArgs: [wordId],
      orderBy: 'discovered_at DESC',
    );

    return maps.map(DiscoveryEntry.fromMap).toList();
  }

  // ───────────────────────────────────────────
  // 삭제
  // ───────────────────────────────────────────

  /// 단어 삭제
  /// 연결된 사전 정보와 발견 기록도 함께 삭제된다.
  Future<void> deleteWord(int wordId) async {
    final db = await database;

    await db.delete('words', where: 'id = ?', whereArgs: [wordId]);
  }

  // ───────────────────────────────────────────
  // 테스트용 로컬 데이터베이스 초기화
  // ───────────────────────────────────────────

  /// 현재 기기의 SQLite 데이터만 초기화한다.
  /// Supabase 계정과 클라우드 백업에는 영향을 주지 않는다.
  Future<void> resetLocalDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'pwu.db');

    if (_database != null) {
      await _database!.close();
      _database = null;
    }

    await deleteDatabase(path);
  }
}
