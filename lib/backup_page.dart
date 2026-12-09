import 'package:material_ui/material_ui.dart';

import 'backup_service.dart';
import 'data/app_database.dart';

class BackupPage extends StatefulWidget {
  const BackupPage({super.key});

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  BackupInfo? backupInfo;

  bool isLoading = true;
  bool isBackingUp = false;
  bool isRestoring = false;
  bool isResetting = false;
  bool isLocalDataReset = false;

  String? errorMessage;

  bool get isWorking => isBackingUp || isRestoring || isResetting;

  @override
  void initState() {
    super.initState();
    _loadBackupInfo();
  }

  Future<void> _loadBackupInfo() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final info = await BackupService.instance.getBackupInfo();

      if (!mounted) return;

      setState(() {
        backupInfo = info;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage = '백업 정보를 불러오지 못했어요.\n$error';
        isLoading = false;
      });
    }
  }

  Future<bool> _confirmOverwrite() async {
    final shouldOverwrite = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('기존 백업을 교체할까요?'),
          content: const Text(
            '이미 클라우드에 저장된 백업이 있어요.\n\n'
            '계속하면 기존 클라우드 백업이 '
            '현재 기기에 저장된 데이터로 교체돼요.\n\n'
            '기존 백업을 유지하려면 취소를 눌러 주세요.',
            style: TextStyle(height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('백업 교체'),
            ),
          ],
        );
      },
    );

    return shouldOverwrite ?? false;
  }

  Future<bool> _confirmRestore() async {
    final shouldRestore = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('클라우드 백업을 복원할까요?'),
          content: const Text(
            '클라우드에 저장된 데이터를 현재 기기로 가져와요.\n\n'
            '기존 기기의 데이터는 삭제되지 않아요. '
            '이미 저장된 항목은 중복으로 추가하지 않고, '
            '새로운 데이터만 병합해요.\n\n'
            '복원을 진행할까요?',
            style: TextStyle(height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('복원하기'),
            ),
          ],
        );
      },
    );

    return shouldRestore ?? false;
  }

  Future<bool> _confirmLocalReset() async {
    final shouldReset = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('기기 데이터를 초기화할까요?'),
          content: const Text(
            '이 작업은 현재 기기에 저장된 SQLite 데이터를 '
            '모두 삭제해요.\n\n'
            '단어, 사전 정보, 뜻풀이, 유의어, 발견 기록이 '
            '이 기기에서 삭제돼요.\n\n'
            '클라우드에 저장된 백업은 삭제되지 않아요. '
            '초기화 후 기존 계정으로 로그인하면 '
            '클라우드 백업을 다시 복원할 수 있어요.\n\n'
            '삭제한 로컬 데이터는 되돌릴 수 없어요. '
            '클라우드 백업이 존재하는지 먼저 확인해 주세요.',
            style: TextStyle(height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('취소'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('초기화 진행'),
            ),
          ],
        );
      },
    );

    return shouldReset ?? false;
  }

  Future<void> _resetLocalData() async {
    if (isLoading || isWorking) return;

    if (backupInfo == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('클라우드 백업이 있는지 먼저 확인해 주세요.')));
      return;
    }

    final confirmed = await _confirmLocalReset();

    if (!mounted || !confirmed) return;

    setState(() {
      isResetting = true;
      errorMessage = null;
    });

    try {
      await AppDatabase.instance.resetLocalDatabase();

      if (!mounted) return;

      setState(() {
        isLocalDataReset = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('이 기기의 데이터가 초기화됐어요. 클라우드 백업은 유지돼요.'),
          duration: Duration(seconds: 4),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('로컬 데이터를 초기화하지 못했어요: $error')));
    } finally {
      if (mounted) {
        setState(() {
          isResetting = false;
        });
      }
    }
  }

  Future<void> _backupNow() async {
    if (isLoading || isWorking || isLocalDataReset) return;

    if (backupInfo != null) {
      final confirmed = await _confirmOverwrite();

      if (!mounted || !confirmed) return;
    }

    setState(() {
      isBackingUp = true;
      errorMessage = null;
    });

    try {
      await BackupService.instance.backupNow();

      if (!mounted) return;

      await _loadBackupInfo();

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('클라우드 백업이 완료됐어요.')));
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('백업하지 못했어요: $error')));
    } finally {
      if (mounted) {
        setState(() {
          isBackingUp = false;
        });
      }
    }
  }

  Future<void> _restoreNow() async {
    if (isLoading || isWorking || backupInfo == null) return;

    final confirmed = await _confirmRestore();

    if (!mounted || !confirmed) return;

    setState(() {
      isRestoring = true;
    });

    try {
      final result = await BackupService.instance.restoreNow();

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('복원이 완료됐어요.'),
            content: Text(
              '클라우드 백업 데이터를 현재 기기에 병합했어요.\n\n'
              '추가된 항목\n'
              '단어: ${result.addedWords}개\n'
              '사전 정보: ${result.addedDictionaryEntries}개\n'
              '뜻풀이: ${result.addedDefinitions}개\n'
              '유의어: ${result.addedSynonyms}개\n'
              '발견 기록: ${result.addedDiscoveries}개\n\n'
              '기존 로컬 데이터는 유지됐어요.',
              style: const TextStyle(height: 1.6),
            ),
            actions: [
              FilledButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('확인'),
              ),
            ],
          );
        },
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('복원하지 못했어요: $error')));
    } finally {
      if (mounted) {
        setState(() {
          isRestoring = false;
        });
      }
    }
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();

    return '${local.year}.'
        '${local.month.toString().padLeft(2, '0')}.'
        '${local.day.toString().padLeft(2, '0')} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('클라우드 백업')),
      body: RefreshIndicator(
        onRefresh: _loadBackupInfo,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 12),

            const Icon(Icons.cloud_outlined, size: 64, color: Colors.blueGrey),

            const SizedBox(height: 20),

            const Text(
              '나의 단어를 안전하게 보관하세요.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            const Text(
              '저장한 단어와 사전 정보, 발견 기록을 '
              '클라우드에 백업할 수 있어요.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, height: 1.6),
            ),

            const SizedBox(height: 36),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '백업 상태',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 18),

                  if (isLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (errorMessage != null)
                    Text(
                      errorMessage!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        height: 1.5,
                      ),
                    )
                  else if (backupInfo == null)
                    const Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.blueGrey),
                        SizedBox(width: 10),
                        Expanded(child: Text('아직 클라우드 백업이 없어요.')),
                      ],
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.cloud_done_outlined,
                              color: Colors.green,
                            ),
                            SizedBox(width: 10),
                            Text('클라우드 백업이 있어요.'),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '마지막 백업: '
                          '${_formatDate(backupInfo!.backedUpAt)}',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),

                  const SizedBox(height: 16),

                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: isLoading || isWorking
                          ? null
                          : _loadBackupInfo,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('상태 새로고침'),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              height: 54,
              child: FilledButton.icon(
                onPressed: isLoading || isWorking || isLocalDataReset
                    ? null
                    : _backupNow,
                icon: isBackingUp
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_upload_outlined),
                label: Text(isBackingUp ? '백업하는 중...' : '지금 백업하기'),
              ),
            ),

            if (backupInfo != null) ...[
              const SizedBox(height: 12),

              SizedBox(
                height: 54,
                child: OutlinedButton.icon(
                  onPressed: isLoading || isWorking ? null : _restoreNow,
                  icon: isRestoring
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_download_outlined),
                  label: Text(isRestoring ? '복원하는 중...' : '클라우드 백업 복원하기'),
                ),
              ),
            ],

            const SizedBox(height: 20),

            const Divider(),

            const SizedBox(height: 12),

            const Text(
              '테스트 도구',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            SizedBox(
              height: 50,
              child: OutlinedButton.icon(
                onPressed: isLoading || isWorking || isLocalDataReset
                    ? null
                    : _resetLocalData,
                style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                icon: isResetting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.delete_outline),
                label: Text(
                  isResetting
                      ? '초기화하는 중...'
                      : isLocalDataReset
                      ? '로컬 데이터 초기화 완료'
                      : '테스트용 로컬 데이터 초기화',
                ),
              ),
            ),

            const SizedBox(height: 10),

            const Text(
              '현재 기기의 SQLite 데이터만 삭제해요. '
              '클라우드 백업은 유지돼요. '
              '초기화 후에는 백업하기를 누르지 말고 '
              '기존 백업을 복원해 주세요.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.6),
            ),

            const SizedBox(height: 20),

            const Text(
              '백업은 현재 기기에 저장된 데이터를 클라우드에 '
              '복사하는 작업이에요. 복원은 클라우드 데이터를 '
              '현재 기기에 병합하는 작업이에요.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}
