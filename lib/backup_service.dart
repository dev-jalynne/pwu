import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/app_database.dart';

// ─────────────────────────────────────────────
// 클라우드 백업 정보
// ─────────────────────────────────────────────

class BackupInfo {
  final DateTime backedUpAt;
  final int schemaVersion;

  const BackupInfo({required this.backedUpAt, required this.schemaVersion});

  factory BackupInfo.fromMap(Map<String, dynamic> map) {
    return BackupInfo(
      backedUpAt: DateTime.parse(map['backed_up_at'] as String),
      schemaVersion: map['schema_version'] as int,
    );
  }
}

// ─────────────────────────────────────────────
// 복원 결과
// ─────────────────────────────────────────────

class RestoreResult {
  final int addedWords;
  final int addedDictionaryEntries;
  final int addedDefinitions;
  final int addedSynonyms;
  final int addedDiscoveries;

  const RestoreResult({
    required this.addedWords,
    required this.addedDictionaryEntries,
    required this.addedDefinitions,
    required this.addedSynonyms,
    required this.addedDiscoveries,
  });
}

// ─────────────────────────────────────────────
// 백업 서비스
// ─────────────────────────────────────────────

class BackupService {
  BackupService._();

  static final BackupService instance = BackupService._();

  SupabaseClient get _client => Supabase.instance.client;

  static const int currentSchemaVersion = 1;

  // ───────────────────────────────────────────
  // 로그인 사용자 확인
  // ───────────────────────────────────────────

  String get _userId {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw StateError('로그인이 필요합니다.');
    }

    return user.id;
  }

  // ───────────────────────────────────────────
  // 기존 클라우드 백업 확인
  // ───────────────────────────────────────────

  Future<BackupInfo?> getBackupInfo() async {
    final userId = _userId;

    final response = await _client
        .from('user_backups')
        .select('backed_up_at, schema_version')
        .eq('user_id', userId)
        .maybeSingle();

    if (response == null) return null;

    return BackupInfo.fromMap(Map<String, dynamic>.from(response));
  }

  // ───────────────────────────────────────────
  // SQLite 데이터 내보내기
  // ───────────────────────────────────────────

  Future<Map<String, dynamic>> _exportLocalData() async {
    final db = await AppDatabase.instance.database;

    return db.transaction((txn) async {
      final words = await txn.query('words', orderBy: 'id ASC');
      final dictionaryEntries = await txn.query(
        'dictionary_entries',
        orderBy: 'id ASC',
      );
      final definitions = await txn.query('definitions', orderBy: 'id ASC');
      final synonyms = await txn.query('synonyms', orderBy: 'id ASC');
      final discoveries = await txn.query('discoveries', orderBy: 'id ASC');

      return {
        'words': words,
        'dictionary_entries': dictionaryEntries,
        'definitions': definitions,
        'synonyms': synonyms,
        'discoveries': discoveries,
      };
    });
  }

  // ───────────────────────────────────────────
  // 클라우드 백업 실행
  // ───────────────────────────────────────────

  Future<void> backupNow() async {
    final userId = _userId;
    final payload = await _exportLocalData();

    final backedUpAt = DateTime.now().toUtc().toIso8601String();

    await _client.from('user_backups').upsert({
      'user_id': userId,
      'payload': payload,
      'schema_version': currentSchemaVersion,
      'backed_up_at': backedUpAt,
    });
  }

  // ───────────────────────────────────────────
  // 클라우드 백업 데이터 가져오기
  // ───────────────────────────────────────────

  Future<Map<String, dynamic>> _downloadBackup() async {
    final userId = _userId;

    final response = await _client
        .from('user_backups')
        .select('payload, schema_version')
        .eq('user_id', userId)
        .maybeSingle();

    if (response == null) {
      throw StateError('복원할 클라우드 백업이 없어요.');
    }

    final map = Map<String, dynamic>.from(response);

    final schemaVersion = map['schema_version'] as int;

    if (schemaVersion > currentSchemaVersion) {
      throw StateError(
        '이 백업은 더 최신 버전의 pwu에서 만들어졌어요. '
        '앱을 업데이트한 뒤 다시 시도해 주세요.',
      );
    }

    if (schemaVersion < 1) {
      throw StateError('지원하지 않는 백업 형식이에요.');
    }

    final payload = Map<String, dynamic>.from(map['payload'] as Map);

    const requiredTables = [
      'words',
      'dictionary_entries',
      'definitions',
      'synonyms',
      'discoveries',
    ];

    for (final table in requiredTables) {
      if (payload[table] is! List) {
        throw FormatException('백업 데이터의 $table 항목을 확인할 수 없어요.');
      }
    }

    return payload;
  }

  // ───────────────────────────────────────────
  // 데이터 변환 도우미
  // ───────────────────────────────────────────

  Map<String, Object?> _toRow(dynamic value) {
    if (value is! Map) {
      throw const FormatException('올바르지 않은 백업 데이터예요.');
    }

    return Map<String, Object?>.from(value);
  }

  String _requiredString(Map<String, Object?> row, String key) {
    final value = row[key];

    if (value is! String || value.trim().isEmpty) {
      throw FormatException('백업 데이터의 $key 항목이 올바르지 않아요.');
    }

    return value;
  }

  int _requiredInt(Map<String, Object?> row, String key) {
    final value = row[key];

    if (value is! int) {
      throw FormatException('백업 데이터의 $key 항목이 올바르지 않아요.');
    }

    return value;
  }

  String _discoveryKey(Map<String, Object?> row) {
    return [
      row['medium'] ?? '',
      row['source_title'] ?? '',
      row['note'] ?? '',
      row['discovered_at'] ?? '',
    ].join('|');
  }

  // ───────────────────────────────────────────
  // 클라우드 데이터와 로컬 데이터 병합
  // ───────────────────────────────────────────

  Future<RestoreResult> restoreNow() async {
    final payload = await _downloadBackup();
    final db = await AppDatabase.instance.database;

    return db.transaction((txn) async {
      int addedWords = 0;
      int addedDictionaryEntries = 0;
      int addedDefinitions = 0;
      int addedSynonyms = 0;
      int addedDiscoveries = 0;

      // 클라우드의 기존 단어 ID와 로컬 단어 ID 연결
      final wordIdMap = <int, int>{};

      // 1. 단어 병합
      final wordRows = (payload['words'] as List).map(_toRow).toList();

      for (final cloudWord in wordRows) {
        final oldId = _requiredInt(cloudWord, 'id');
        final term = _requiredString(cloudWord, 'term').trim();
        final language = _requiredString(cloudWord, 'language').trim();

        final existing = await txn.query(
          'words',
          columns: ['id'],
          where: 'lower(trim(term)) = lower(trim(?)) AND language = ?',
          whereArgs: [term, language],
          limit: 1,
        );

        int localId;

        if (existing.isNotEmpty) {
          localId = existing.first['id'] as int;
        } else {
          localId = await txn.insert('words', {
            'term': term,
            'language': language,
            'created_at': _requiredString(cloudWord, 'created_at'),
            'updated_at': _requiredString(cloudWord, 'updated_at'),
          });

          addedWords++;
        }

        wordIdMap[oldId] = localId;
      }

      // 2. 사전 정보 병합
      final dictionaryRows = (payload['dictionary_entries'] as List)
          .map(_toRow)
          .toList();

      final dictionaryIdMap = <int, int>{};

      for (final cloudEntry in dictionaryRows) {
        final oldId = _requiredInt(cloudEntry, 'id');
        final oldWordId = _requiredInt(cloudEntry, 'word_id');

        final localWordId = wordIdMap[oldWordId];

        if (localWordId == null) {
          throw const FormatException('사전 정보에 연결된 단어를 찾을 수 없어요.');
        }

        final provider = _requiredString(cloudEntry, 'provider').trim();

        final existing = await txn.query(
          'dictionary_entries',
          columns: ['id'],
          where: 'word_id = ? AND provider = ?',
          whereArgs: [localWordId, provider],
          limit: 1,
        );

        int localDictionaryId;

        if (existing.isNotEmpty) {
          localDictionaryId = existing.first['id'] as int;

          // 기존 로컬 정보는 보존하고 비어 있는 값만 채운다.
          final localRows = await txn.query(
            'dictionary_entries',
            where: 'id = ?',
            whereArgs: [localDictionaryId],
            limit: 1,
          );

          final local = localRows.first;

          final updates = <String, Object?>{};

          for (final field in [
            'source_url',
            'pronunciation',
            'audio_url',
            'etymology',
          ]) {
            if (local[field] == null && cloudEntry[field] != null) {
              updates[field] = cloudEntry[field];
            }
          }

          if (updates.isNotEmpty) {
            await txn.update(
              'dictionary_entries',
              updates,
              where: 'id = ?',
              whereArgs: [localDictionaryId],
            );
          }
        } else {
          localDictionaryId = await txn.insert('dictionary_entries', {
            'word_id': localWordId,
            'provider': provider,
            'source_url': cloudEntry['source_url'],
            'pronunciation': cloudEntry['pronunciation'],
            'audio_url': cloudEntry['audio_url'],
            'etymology': cloudEntry['etymology'],
            'fetched_at': _requiredString(cloudEntry, 'fetched_at'),
          });

          addedDictionaryEntries++;
        }

        dictionaryIdMap[oldId] = localDictionaryId;
      }

      // 3. 뜻 병합
      final definitionRows = (payload['definitions'] as List)
          .map(_toRow)
          .toList();

      for (final cloudDefinition in definitionRows) {
        final oldDictionaryId = _requiredInt(
          cloudDefinition,
          'dictionary_entry_id',
        );

        final localDictionaryId = dictionaryIdMap[oldDictionaryId];

        if (localDictionaryId == null) {
          throw const FormatException('뜻에 연결된 사전 정보를 찾을 수 없어요.');
        }

        final partOfSpeech = _requiredString(cloudDefinition, 'part_of_speech');
        final definition = _requiredString(cloudDefinition, 'definition');
        final senseOrder = _requiredInt(cloudDefinition, 'sense_order');

        final existing = await txn.query(
          'definitions',
          columns: ['id'],
          where: '''
            dictionary_entry_id = ?
            AND part_of_speech = ?
            AND definition = ?
            AND sense_order = ?
          ''',
          whereArgs: [localDictionaryId, partOfSpeech, definition, senseOrder],
          limit: 1,
        );

        if (existing.isEmpty) {
          await txn.insert('definitions', {
            'dictionary_entry_id': localDictionaryId,
            'part_of_speech': partOfSpeech,
            'definition': definition,
            'sense_order': senseOrder,
          });

          addedDefinitions++;
        }
      }

      // 4. 유의어 병합
      final synonymRows = (payload['synonyms'] as List).map(_toRow).toList();

      for (final cloudSynonym in synonymRows) {
        final oldDictionaryId = _requiredInt(
          cloudSynonym,
          'dictionary_entry_id',
        );

        final localDictionaryId = dictionaryIdMap[oldDictionaryId];

        if (localDictionaryId == null) {
          throw const FormatException('유의어에 연결된 사전 정보를 찾을 수 없어요.');
        }

        final synonym = _requiredString(cloudSynonym, 'synonym').trim();

        final existing = await txn.query(
          'synonyms',
          columns: ['id'],
          where: '''
            dictionary_entry_id = ?
            AND lower(trim(synonym)) = lower(trim(?))
          ''',
          whereArgs: [localDictionaryId, synonym],
          limit: 1,
        );

        if (existing.isEmpty) {
          await txn.insert('synonyms', {
            'dictionary_entry_id': localDictionaryId,
            'synonym': synonym,
          });

          addedSynonyms++;
        }
      }

      // 5. 발견 기록 병합
      final discoveryRows = (payload['discoveries'] as List)
          .map(_toRow)
          .toList();

      for (final cloudDiscovery in discoveryRows) {
        final oldWordId = _requiredInt(cloudDiscovery, 'word_id');

        final localWordId = wordIdMap[oldWordId];

        if (localWordId == null) {
          throw const FormatException('발견 기록에 연결된 단어를 찾을 수 없어요.');
        }

        final cloudKey = _discoveryKey(cloudDiscovery);

        final localDiscoveries = await txn.query(
          'discoveries',
          where: 'word_id = ?',
          whereArgs: [localWordId],
        );

        final alreadyExists = localDiscoveries.any(
          (row) => _discoveryKey(row) == cloudKey,
        );

        if (!alreadyExists) {
          await txn.insert('discoveries', {
            'word_id': localWordId,
            'medium': cloudDiscovery['medium'],
            'source_title': cloudDiscovery['source_title'],
            'note': cloudDiscovery['note'],
            'discovered_at': _requiredString(cloudDiscovery, 'discovered_at'),
          });

          addedDiscoveries++;
        }
      }

      return RestoreResult(
        addedWords: addedWords,
        addedDictionaryEntries: addedDictionaryEntries,
        addedDefinitions: addedDefinitions,
        addedSynonyms: addedSynonyms,
        addedDiscoveries: addedDiscoveries,
      );
    });
  }
}
