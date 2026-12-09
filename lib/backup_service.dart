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
// 백업 서비스
// ─────────────────────────────────────────────

class BackupService {
  BackupService._();

  static final BackupService instance = BackupService._();

  SupabaseClient get _client => Supabase.instance.client;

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

    if (response == null) {
      return null;
    }

    return BackupInfo.fromMap(Map<String, dynamic>.from(response));
  }

  // ───────────────────────────────────────────
  // SQLite 데이터 읽기
  // ───────────────────────────────────────────

  Future<Map<String, dynamic>> _exportLocalData() async {
    final db = await AppDatabase.instance.database;

    return db.transaction((txn) async {
      // 1. 단어
      final words = await txn.query('words', orderBy: 'id ASC');

      // 2. 사전 정보
      final dictionaryEntries = await txn.query(
        'dictionary_entries',
        orderBy: 'id ASC',
      );

      // 3. 뜻과 품사
      final definitions = await txn.query('definitions', orderBy: 'id ASC');

      // 4. 유의어
      final synonyms = await txn.query('synonyms', orderBy: 'id ASC');

      // 5. 발견 기록
      final discoveries = await txn.query('discoveries', orderBy: 'id ASC');

      return {
        'words': words.map((row) => Map<String, dynamic>.from(row)).toList(),
        'dictionary_entries': dictionaryEntries
            .map((row) => Map<String, dynamic>.from(row))
            .toList(),
        'definitions': definitions
            .map((row) => Map<String, dynamic>.from(row))
            .toList(),
        'synonyms': synonyms
            .map((row) => Map<String, dynamic>.from(row))
            .toList(),
        'discoveries': discoveries
            .map((row) => Map<String, dynamic>.from(row))
            .toList(),
      };
    });
  }

  // ───────────────────────────────────────────
  // 클라우드 백업 실행
  // ───────────────────────────────────────────

  Future<void> backupNow() async {
    final userId = _userId;

    // SQLite의 전체 데이터를 읽는다.
    final payload = await _exportLocalData();

    final backedUpAt = DateTime.now().toUtc().toIso8601String();

    // 사용자별 백업을 생성하거나 갱신한다.
    await _client.from('user_backups').upsert({
      'user_id': userId,
      'payload': payload,
      'schema_version': 1,
      'backed_up_at': backedUpAt,
    });
  }
}
