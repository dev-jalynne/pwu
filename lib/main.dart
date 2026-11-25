import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const PwuApp());
}

const Color cream = Color(0xFFFFF7D6);
const Color paper = Color(0xFFFFFBEA);
const Color brown = Color(0xFF542A18);
const Color mutedBrown = Color(0xFF9A765B);
const Color olive = Color(0xFF858044);
const Color line = Color(0xFFE8D8B5);

class PwuApp extends StatelessWidget {
  const PwuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'pwu — Pick Words Up',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: cream,
        colorScheme: ColorScheme.fromSeed(seedColor: brown, surface: cream),
        fontFamily: 'Georgia',
      ),
      home: const HomePage(),
    );
  }
}

class Word {
  final String word;
  final String meaning;
  final String language;
  final String date;

  const Word({
    required this.word,
    required this.meaning,
    required this.language,
    required this.date,
  });
}

const List<Word> sampleWords = [
  Word(
    word: 'sonder',
    meaning: '타인의 삶도 나만큼 복잡하고 풍부하다는 깨달음',
    language: 'ENGLISH',
    date: 'NOV 24, 2026',
  ),
  Word(
    word: '윤슬',
    meaning: '햇빛이나 달빛에 비치어 반짝이는 잔물결',
    language: 'KOREAN',
    date: 'NOV 23, 2026',
  ),
  Word(
    word: 'komorebi',
    meaning: '나뭇잎 사이로 비치는 햇살',
    language: 'JAPANESE',
    date: 'NOV 21, 2026',
  ),
];

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedTab = 0;
  final TextEditingController searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _search() {
    final query = searchController.text.trim();
    if (query.isEmpty) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"$query" 검색 기능은 다음 단계에서 연결할게요.'),
        backgroundColor: brown,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: selectedTab,
          children: [_buildHome(), _buildLibrary(), _buildInsights()],
        ),
      ),
      bottomNavigationBar: _buildNavigation(),
    );
  }

  Widget _buildHome() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 46),

          // Main editorial title
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Words worth',
                      style: TextStyle(
                        color: brown,
                        fontSize: 39,
                        height: 1.0,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -2.2,
                      ),
                    ),
                    const Text(
                      'keeping.',
                      style: TextStyle(
                        color: brown,
                        fontSize: 47,
                        height: 1.05,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        letterSpacing: -2.8,
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 7, right: 5),
                child: PixelFlower(color: olive, size: 42),
              ),
            ],
          ),

          const SizedBox(height: 18),
          const Text(
            '일상에서 발견한 단어들을 모아보세요.',
            style: TextStyle(
              fontFamily: 'Arial',
              fontSize: 13,
              color: mutedBrown,
              letterSpacing: -0.3,
            ),
          ),

          const SizedBox(height: 30),
          Row(
            children: [
              Container(width: 27, height: 1, color: olive),
              const SizedBox(width: 10),
              const Text(
                'A LITTLE COLLECTION OF WORDS',
                style: TextStyle(
                  color: olive,
                  fontSize: 9,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 34),
          _buildSearchBox(),

          const SizedBox(height: 42),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recently collected',
                style: TextStyle(
                  color: brown,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.8,
                ),
              ),
              TextButton(
                onPressed: () => setState(() => selectedTab = 1),
                child: const Text(
                  'VIEW ALL  ↗',
                  style: TextStyle(
                    color: olive,
                    fontSize: 9,
                    letterSpacing: 1,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),
          ...sampleWords
              .take(2)
              .map(
                (word) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: WordCard(word: word),
                ),
              ),

          const SizedBox(height: 16),
          _buildBottomNote(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Text(
          'pwu.',
          style: TextStyle(
            color: brown,
            fontSize: 31,
            fontWeight: FontWeight.w900,
            letterSpacing: -2,
          ),
        ),
        const Spacer(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: const [
            Text(
              'PICK WORDS UP',
              style: TextStyle(
                color: brown,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.7,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'YOUR WORD ARCHIVE',
              style: TextStyle(
                color: mutedBrown,
                fontSize: 8,
                letterSpacing: 1.3,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchBox() {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: paper,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: mutedBrown, size: 21),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: searchController,
              onSubmitted: (_) => _search(),
              style: const TextStyle(
                color: brown,
                fontFamily: 'Arial',
                fontSize: 14,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: '어떤 단어를 발견했나요?',
                hintStyle: TextStyle(color: mutedBrown, fontSize: 13),
              ),
            ),
          ),
          IconButton(
            onPressed: _search,
            icon: const Icon(Icons.north_east, color: brown, size: 19),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNote() {
    return Container(
      padding: const EdgeInsets.only(top: 20),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: line)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: const [
          Text(
            'KEEP THE WORDS THAT FIND YOU.',
            style: TextStyle(
              color: olive,
              fontSize: 8,
              letterSpacing: 1.2,
              fontWeight: FontWeight.bold,
            ),
          ),
          PixelFlower(color: olive, size: 20),
        ],
      ),
    );
  }

  Widget _buildLibrary() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 48),
          const Text(
            'Your little\nword library.',
            style: TextStyle(
              color: brown,
              fontSize: 38,
              height: 1.05,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            '차곡차곡 모아온 단어들을 다시 만나보세요.',
            style: TextStyle(
              color: mutedBrown,
              fontFamily: 'Arial',
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 32),
          ...sampleWords.map(
            (word) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: WordCard(word: word),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsights() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 48),
          const Text(
            'A world of\nwords.',
            style: TextStyle(
              color: brown,
              fontSize: 42,
              height: 1.0,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            '내가 모은 단어들을 천천히 들여다보는 곳.',
            style: TextStyle(
              color: mutedBrown,
              fontFamily: 'Arial',
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 38),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: paper,
              border: Border.all(color: line),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'YOUR COLLECTION',
                  style: TextStyle(
                    color: olive,
                    fontSize: 9,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 15),
                Text(
                  '03',
                  style: TextStyle(
                    color: brown,
                    fontSize: 54,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'WORDS COLLECTED',
                  style: TextStyle(
                    color: mutedBrown,
                    fontSize: 9,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            '조금 더 많은 단어가 쌓이면 나만의 어휘 취향을 분석해볼게요.',
            style: TextStyle(
              color: mutedBrown,
              fontFamily: 'Arial',
              fontSize: 12,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigation() {
    return Container(
      decoration: const BoxDecoration(
        color: paper,
        border: Border(top: BorderSide(color: line)),
      ),
      child: NavigationBar(
        height: 72,
        backgroundColor: paper,
        indicatorColor: const Color(0xFFEBD9B8),
        selectedIndex: selectedTab,
        onDestinationSelected: (index) {
          setState(() => selectedTab = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'HOME',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'LIBRARY',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_graph_outlined),
            selectedIcon: Icon(Icons.auto_graph),
            label: 'INSIGHTS',
          ),
        ],
      ),
    );
  }
}

class WordCard extends StatelessWidget {
  final Word word;

  const WordCard({super.key, required this.word});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(17, 17, 17, 14),
      decoration: BoxDecoration(
        color: paper,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  word.word,
                  style: const TextStyle(
                    color: brown,
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    fontStyle: FontStyle.italic,
                    letterSpacing: -0.8,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: line),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(
                  word.language,
                  style: const TextStyle(
                    color: olive,
                    fontSize: 8,
                    letterSpacing: 1,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            word.meaning,
            style: const TextStyle(
              color: mutedBrown,
              fontFamily: 'Arial',
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.bookmark_border, color: olive, size: 12),
              const SizedBox(width: 5),
              Text(
                word.date,
                style: const TextStyle(
                  color: mutedBrown,
                  fontSize: 8,
                  letterSpacing: 1,
                ),
              ),
              const Spacer(),
              const Text(
                '01  /  WORD',
                style: TextStyle(color: olive, fontSize: 8, letterSpacing: 1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Small pixel-style flower decoration.
class PixelFlower extends StatelessWidget {
  final Color color;
  final double size;

  const PixelFlower({super.key, required this.color, this.size = 32});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: PixelFlowerPainter(color)),
    );
  }
}

class PixelFlowerPainter extends CustomPainter {
  final Color color;

  PixelFlowerPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final unit = size.width / 9;

    const pixels = [
      [0, 3],
      [1, 2],
      [2, 3],
      [3, 0],
      [3, 1],
      [3, 2],
      [4, 3],
      [5, 2],
      [6, 3],
      [3, 4],
      [2, 5],
      [3, 6],
      [4, 5],
      [5, 6],
      [3, 7],
      [4, 4],
    ];

    for (final pixel in pixels) {
      canvas.drawRect(
        Rect.fromLTWH(pixel[0] * unit, pixel[1] * unit, unit, unit),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant PixelFlowerPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
