import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/app_database.dart';
import 'auth_page.dart';
import 'backup_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Supabase.initialize(
      url: 'https://ifdzrkuyebnrgbswmnqj.supabase.co',
      publishableKey: 'sb_publishable_lc3HbH2IMpxksXVAXUJDPw_-CDiaaXu',
    );
  } catch (error) {
    debugPrint('Supabase 초기화 실패: $error');
  }

  runApp(const PwuApp());
}

class PwuApp extends StatelessWidget {
  const PwuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'pwu - Pick Words Up',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blueGrey,
          surface: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final client = Supabase.instance.client;

    return StreamBuilder<AuthState>(
      stream: client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = client.auth.currentSession;

        if (session == null) {
          return const AuthPage();
        }

        return const HomePage();
      },
    );
  }
}

class _WordView {
  final WordEntry word;
  final String meaning;

  const _WordView({required this.word, required this.meaning});
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedTab = 0;

  final TextEditingController searchController = TextEditingController();

  late Future<List<_WordView>> wordsFuture;

  @override
  void initState() {
    super.initState();
    wordsFuture = _loadWords();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<List<_WordView>> _loadWords() async {
    final words = await AppDatabase.instance.getWords();
    final result = <_WordView>[];

    for (final word in words) {
      String meaning = '사전 정보를 연결하면 뜻이 여기에 표시돼요.';

      final dictionaries = await AppDatabase.instance.getDictionaryEntries(
        word.id,
      );

      if (dictionaries.isNotEmpty) {
        final definitions = await AppDatabase.instance.getDefinitions(
          dictionaries.first.id,
        );

        if (definitions.isNotEmpty) {
          meaning = definitions.first.definition;
        }
      }

      result.add(_WordView(word: word, meaning: meaning));
    }

    return result;
  }

  void _refreshWords() {
    setState(() {
      wordsFuture = _loadWords();
    });
  }

  Future<void> _openAddWord(String initialTerm) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddWordPage(initialTerm: initialTerm)),
    );

    if (saved == true) {
      searchController.clear();
      _refreshWords();
    }
  }

  void _search() {
    final query = searchController.text.trim();

    if (query.isEmpty) return;

    _openAddWord(query);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: selectedTab,
          children: [_buildHome(), _buildLibrary(), _buildInsights()],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        elevation: 0,
        selectedIndex: selectedTab,
        onDestinationSelected: (index) {
          setState(() => selectedTab = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: '홈',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: '단어장',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: '결산',
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        children: [
          const Text(
            'pwu',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const Spacer(),
          const Text(
            'PICK WORDS UP',
            style: TextStyle(fontSize: 11, color: Colors.grey),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: '클라우드 백업',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BackupPage()),
              );

              if (!mounted) return;

              // 백업 화면에서 돌아오면 SQLite 데이터를 다시 불러오기
              _refreshWords();
            },
            icon: const Icon(Icons.cloud_outlined, size: 21),
          ),
          IconButton(
            tooltip: '로그아웃',
            onPressed: () async {
              try {
                await Supabase.instance.client.auth.signOut();
              } catch (error) {
                if (!mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('로그아웃하지 못했어요: $error')));
              }
            },
            icon: const Icon(Icons.logout, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildHome() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),

          const Text(
            'your wor(l)d archive.',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              fontStyle: FontStyle.italic,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            '여기저기 흩어진 단어들을 주워 모아 보세요.',
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),

          const SizedBox(height: 28),

          _buildSectionTitle('단어 검색'),

          const SizedBox(height: 10),

          TextField(
            controller: searchController,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              hintText: '어떤 단어를 발견했나요?',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                onPressed: _search,
                icon: const Icon(Icons.arrow_forward),
              ),
              border: const OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 32),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSectionTitle('최근 저장한 단어'),
              TextButton(
                onPressed: () {
                  setState(() => selectedTab = 1);
                },
                child: const Text('전체 보기'),
              ),
            ],
          ),

          const SizedBox(height: 8),

          FutureBuilder<List<_WordView>>(
            future: wordsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return const Text('단어를 불러오지 못했어요.');
              }

              final words = snapshot.data ?? [];

              if (words.isEmpty) {
                return _buildEmptyMessage(
                  '아직 저장한 단어가 없어요.\n마음에 드는 단어를 검색해 보세요.',
                );
              }

              return Column(
                children: words.take(2).map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _WordCard(item: item),
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 24),

          _buildSectionTitle('나의 기록'),

          const SizedBox(height: 10),

          FutureBuilder<List<_WordView>>(
            future: wordsFuture,
            builder: (context, snapshot) {
              final count = snapshot.data?.length ?? 0;

              return _buildOutlineBox(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('지금까지 모은 단어'),
                    Text(
                      '$count개',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLibrary() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),

          const Text(
            '나의 단어장',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          const Text(
            '저장한 단어를 모아보고 다시 살펴보세요.',
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),

          const SizedBox(height: 24),

          FutureBuilder<List<_WordView>>(
            future: wordsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return const Text('단어를 불러오지 못했어요.');
              }

              final words = snapshot.data ?? [];

              if (words.isEmpty) {
                return _buildEmptyMessage('저장된 단어가 아직 없어요.');
              }

              final languageCounts = <String, int>{};

              for (final item in words) {
                languageCounts[item.word.language] =
                    (languageCounts[item.word.language] ?? 0) + 1;
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [const Text('전체 단어'), Text('${words.length}개')],
                  ),

                  const SizedBox(height: 12),

                  Wrap(
                    spacing: 8,
                    children: languageCounts.entries.map((entry) {
                      return Chip(
                        label: Text(
                          '${_languageName(entry.key)} ${entry.value}',
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 12),

                  ...words.map((item) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _WordCard(item: item),
                    );
                  }),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildInsights() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),

          const Text(
            '나의 어휘 결산',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          const Text(
            '내가 모은 단어들을 살펴보세요.',
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),

          const SizedBox(height: 28),

          FutureBuilder<List<_WordView>>(
            future: wordsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return const Text('통계를 불러오지 못했어요.');
              }

              final words = snapshot.data ?? [];
              final counts = <String, int>{};

              for (final item in words) {
                counts[item.word.language] =
                    (counts[item.word.language] ?? 0) + 1;
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('전체 기록'),

                  const SizedBox(height: 10),

                  _buildOutlineBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('저장한 단어'),
                        const SizedBox(height: 8),
                        Text(
                          '${words.length}개',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  _buildSectionTitle('언어별 단어'),

                  const SizedBox(height: 10),

                  _buildOutlineBox(
                    child: counts.isEmpty
                        ? const Text(
                            '아직 분석할 단어가 없어요.',
                            style: TextStyle(color: Colors.grey),
                          )
                        : Column(
                            children: counts.entries.map((entry) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(_languageName(entry.key)),
                                    Text('${entry.value}개'),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                  ),

                  const SizedBox(height: 20),

                  _buildSectionTitle('나의 어휘 취향'),

                  const SizedBox(height: 10),

                  _buildOutlineBox(
                    child: const Text(
                      '단어가 더 많이 쌓이면 어휘 취향과 주제를 분석해 보여줄게요.',
                      style: TextStyle(color: Colors.grey, height: 1.5),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    );
  }

  Widget _buildOutlineBox({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: child,
    );
  }

  Widget _buildEmptyMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.grey, height: 1.6),
      ),
    );
  }

  String _languageName(String code) {
    switch (code) {
      case 'ko':
        return '한국어';
      case 'en':
        return '영어';
      case 'ja':
        return '일본어';
      case 'fr':
        return '프랑스어';
      case 'de':
        return '독일어';
      default:
        return code;
    }
  }
}

// ─────────────────────────────────────────────
// 단어 저장 화면
// ─────────────────────────────────────────────

class AddWordPage extends StatefulWidget {
  final String initialTerm;

  const AddWordPage({super.key, required this.initialTerm});

  @override
  State<AddWordPage> createState() => _AddWordPageState();
}

class _AddWordPageState extends State<AddWordPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController termController;
  final sourceController = TextEditingController();
  final noteController = TextEditingController();

  static const List<String> mediums = [
    '책',
    '영화·드라마',
    '음악',
    '웹사이트·블로그',
    'SNS',
    '뉴스·기사',
    '대화',
    '기타',
  ];

  static const Set<String> sourceRequiredMediums = {'책', '영화·드라마', '음악'};

  String language = 'ko';
  String languageDetectionMessage = '';

  bool isLanguageManuallySelected = false;

  String? selectedMedium;
  String? mediumError;

  bool isSaving = false;

  bool get isSourceRequired {
    return sourceRequiredMediums.contains(selectedMedium);
  }

  bool get shouldShowSource {
    return selectedMedium != null && selectedMedium != '대화';
  }

  @override
  void initState() {
    super.initState();

    termController = TextEditingController(text: widget.initialTerm);

    _detectAndSetLanguage();

    termController.addListener(_handleTermChanged);
  }

  @override
  void dispose() {
    termController.removeListener(_handleTermChanged);
    termController.dispose();
    sourceController.dispose();
    noteController.dispose();
    super.dispose();
  }

  // 단어 입력이 변경되면 자동 언어 감지
  void _handleTermChanged() {
    if (isLanguageManuallySelected) return;

    setState(() {
      _detectAndSetLanguage();
    });
  }

  // 감지 결과를 화면에 반영
  void _detectAndSetLanguage() {
    final detectedLanguage = _detectLanguage(termController.text);

    if (detectedLanguage == null) {
      languageDetectionMessage = termController.text.trim().isEmpty
          ? '단어를 입력하면 언어를 자동으로 감지해요.'
          : '언어를 판별하기 어려워요. 직접 선택해 주세요.';
      return;
    }

    language = detectedLanguage;

    languageDetectionMessage =
        '자동으로 ${_languageName(detectedLanguage)}를 감지했어요.';
  }

  // 문자 체계를 기반으로 언어 판별
  String? _detectLanguage(String text) {
    int hangulCount = 0;
    int japaneseKanaCount = 0;
    int latinCount = 0;

    int frenchMarkCount = 0;
    int germanMarkCount = 0;

    const frenchMarks = 'éèêëàâçùûôîïœæÿ';
    const germanMarks = 'äöüß';

    for (final rune in text.toLowerCase().runes) {
      // 한글 완성형 및 자모
      if ((rune >= 0xAC00 && rune <= 0xD7A3) ||
          (rune >= 0x1100 && rune <= 0x11FF) ||
          (rune >= 0x3130 && rune <= 0x318F)) {
        hangulCount++;
        continue;
      }

      // 일본어 히라가나 및 가타카나
      if ((rune >= 0x3040 && rune <= 0x30FF) ||
          (rune >= 0x31F0 && rune <= 0x31FF) ||
          (rune >= 0xFF66 && rune <= 0xFF9D)) {
        japaneseKanaCount++;
        continue;
      }

      // 라틴 문자
      final isLatin =
          (rune >= 0x41 && rune <= 0x5A) ||
          (rune >= 0x61 && rune <= 0x7A) ||
          (rune >= 0x00C0 && rune <= 0x024F) ||
          (rune >= 0x1E00 && rune <= 0x1EFF);

      if (isLatin) {
        latinCount++;

        final character = String.fromCharCode(rune);

        if (frenchMarks.contains(character)) {
          frenchMarkCount++;
        }

        if (germanMarks.contains(character)) {
          germanMarkCount++;
        }
      }
    }

    final counts = [hangulCount, japaneseKanaCount, latinCount];

    final maxCount = counts.reduce((a, b) => a > b ? a : b);

    if (maxCount == 0) {
      return null;
    }

    final maxCountOccurrences = counts
        .where((count) => count == maxCount)
        .length;

    if (maxCountOccurrences > 1) {
      return null;
    }

    if (hangulCount == maxCount) {
      return 'ko';
    }

    if (japaneseKanaCount == maxCount) {
      return 'ja';
    }

    if (germanMarkCount > frenchMarkCount) {
      return 'de';
    }

    if (frenchMarkCount > germanMarkCount) {
      return 'fr';
    }

    return 'en';
  }

  String _languageName(String code) {
    switch (code) {
      case 'ko':
        return '한국어';
      case 'en':
        return '영어';
      case 'ja':
        return '일본어';
      case 'fr':
        return '프랑스어';
      case 'de':
        return '독일어';
      default:
        return code;
    }
  }

  Future<void> _save() async {
    setState(() {
      mediumError = selectedMedium == null ? '발견 매체를 선택해 주세요.' : null;
    });

    if (!_formKey.currentState!.validate() || selectedMedium == null) {
      return;
    }

    setState(() => isSaving = true);

    try {
      await AppDatabase.instance.saveWord(
        term: termController.text.trim(),
        language: language,
        medium: selectedMedium!,
        sourceTitle: shouldShowSource ? sourceController.text.trim() : '',
        note: _nullableValue(noteController.text),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('단어를 저장했어요.')));

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('저장하지 못했어요: $error')));
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  String? _nullableValue(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('새 단어 저장')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              '어떤 단어를 발견했나요?',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 24),

            _fieldLabel('단어'),

            TextFormField(
              controller: termController,
              decoration: const InputDecoration(
                hintText: '단어를 입력하세요',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return '단어를 입력해 주세요.';
                }
                return null;
              },
            ),

            const SizedBox(height: 20),

            _fieldLabel('언어'),

            DropdownButtonFormField<String>(
              key: ValueKey(language),
              initialValue: language,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'ko', child: Text('한국어')),
                DropdownMenuItem(value: 'en', child: Text('영어')),
                DropdownMenuItem(value: 'ja', child: Text('일본어')),
                DropdownMenuItem(value: 'fr', child: Text('프랑스어')),
                DropdownMenuItem(value: 'de', child: Text('독일어')),
              ],
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  language = value;
                  isLanguageManuallySelected = true;
                  languageDetectionMessage = '직접 선택한 언어예요.';
                });
              },
            ),

            const SizedBox(height: 8),

            Text(
              languageDetectionMessage,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),

            const SizedBox(height: 32),

            const Divider(),

            const SizedBox(height: 16),

            const Text(
              '나의 발견 기록',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            const Text(
              '이 단어를 어디서 만났는지 기록해 보세요.',
              style: TextStyle(color: Colors.grey, height: 1.5),
            ),

            const SizedBox(height: 20),

            _fieldLabel('발견 매체 *'),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: mediums.map((medium) {
                final isSelected = selectedMedium == medium;

                return ChoiceChip(
                  label: Text(medium),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      selectedMedium = selected ? medium : null;
                      mediumError = null;
                    });
                  },
                );
              }).toList(),
            ),

            if (mediumError != null) ...[
              const SizedBox(height: 8),

              Text(
                mediumError!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ],

            if (shouldShowSource) ...[
              const SizedBox(height: 20),

              _fieldLabel(isSourceRequired ? '출처 *' : '출처 (선택)'),

              TextFormField(
                controller: sourceController,
                decoration: InputDecoration(
                  hintText: isSourceRequired
                      ? '책 또는 작품 제목을 입력해 주세요'
                      : '출처를 기록하고 싶다면 입력해 주세요',
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (isSourceRequired &&
                      (value == null || value.trim().isEmpty)) {
                    return '출처를 입력해 주세요.';
                  }

                  return null;
                },
              ),
            ],

            const SizedBox(height: 20),

            _fieldLabel('나만의 메모'),

            TextFormField(
              controller: noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: '이 단어에 대한 나의 생각이나 느낌',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 32),

            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: isSaving ? null : _save,
                child: isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('저장'),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}

// ─────────────────────────────────────────────
// 단어 카드
// ─────────────────────────────────────────────

class _WordCard extends StatelessWidget {
  final _WordView item;

  const _WordCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final word = item.word;

    final date =
        '${word.createdAt.year}.'
        '${word.createdAt.month.toString().padLeft(2, '0')}.'
        '${word.createdAt.day.toString().padLeft(2, '0')}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  word.term,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              Text(
                _languageName(word.language),
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Text(item.meaning, style: const TextStyle(fontSize: 14)),

          const SizedBox(height: 12),

          Text(date, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }

  String _languageName(String code) {
    switch (code) {
      case 'ko':
        return '한국어';
      case 'en':
        return '영어';
      case 'ja':
        return '일본어';
      case 'fr':
        return '프랑스어';
      case 'de':
        return '독일어';
      default:
        return code;
    }
  }
}
