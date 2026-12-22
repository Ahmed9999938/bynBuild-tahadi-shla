import 'package:flutter/material.dart';
import '../models/player.dart';
import '../widgets/common_widgets.dart';
import '../games/tic_tac_toe_game.dart';
import '../games/guess_race_game.dart';
import '../games/stop_time_game.dart';
import '../games/reaction_game.dart';
import '../games/memory_sequence_game.dart';
import '../games/tap_race_game.dart';
import '../games/mafia_game.dart';
import '../games/roulette_game.dart';
import 'scoreboard_screen.dart';

class _GameInfo {
  final String title;
  final String subtitle;
  final String tag;
  final IconData icon;
  final Color color;
  final Widget Function() builder;

  _GameInfo({
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.icon,
    required this.color,
    required this.builder,
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static bool _introShown = false;

  int _playerCount = 4;
  late List<Player> _players;

  @override
  void initState() {
    super.initState();
    _players = Player.createDefaultPlayers(_playerCount);
    if (!_introShown) {
      _introShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showWelcomeDialog();
      });
    }
  }

  Future<void> _showWelcomeDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppTheme.surfaceDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: AppTheme.accentTeal, width: 1.5),
          ),
          title: const Row(
            children: [
              Icon(Icons.waving_hand_rounded, color: AppTheme.accentGold),
              SizedBox(width: 8),
              Text('أهلاً بك في تحدي الشلة!'),
            ],
          ),
          content: const Text(
            'جهّز العائلة أو الأصدقاء واختار عدد اللاعبين وابدأوا التحدي على جهاز واحد وبدون إنترنت.',
            style: TextStyle(fontSize: 15, color: Colors.white70, height: 1.5),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentTeal,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('التالي'),
              ),
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppTheme.surfaceDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: AppTheme.accentGold, width: 1.5),
          ),
          title: const Row(
            children: [
              Icon(Icons.science_rounded, color: AppTheme.accentGold),
              SizedBox(width: 8),
              Text('تنبيه نسخة Beta'),
            ],
          ),
          content: const Text(
            'اللعبة حالياً بعدهي في نسخة تجريبية (Beta)، وممكن تواجه بعض الكلجات أو الأخطاء البسيطة أثناء اللعب. شكرًا لتفهمكم وتجربتكم!',
            style: TextStyle(fontSize: 15, color: Colors.white70, height: 1.5),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentGold,
                  foregroundColor: Colors.black,
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('فهمت، ابدأ اللعب'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _updatePlayerCount(int newCount) {
    final safeCount = newCount.clamp(2, 10);
    if (safeCount == _playerCount) return;
    setState(() {
      _playerCount = safeCount;
      final updated = <Player>[];
      for (int i = 0; i < safeCount; i++) {
        if (i < _players.length) {
          updated.add(_players[i]);
        } else {
          updated.add(
            Player(
              id: i,
              name: 'لاعب ${i + 1}',
              color: Player.defaultColors[i % Player.defaultColors.length],
              icon: Player.defaultIcons[i % Player.defaultIcons.length],
            ),
          );
        }
      }
      _players = updated;
    });
  }

  void _editPlayerName(Player player) {
    final controller = TextEditingController(text: player.name);
    showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppTheme.surfaceDark,
          title: const Text('تعديل اسم اللاعب'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 14,
            decoration: InputDecoration(
              hintText: 'اكتب الاسم...',
              filled: true,
              fillColor: AppTheme.cardDark,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: player.color,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final text = controller.text.trim();
                if (text.isNotEmpty) {
                  setState(() => player.name = text);
                }
                Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  void _resetAllScores() {
    setState(() {
      for (final p in _players) {
        p.score = 0;
        p.wins = 0;
      }
    });
  }

  List<_GameInfo> get _games => [
        _GameInfo(
          title: 'إكس أو',
          subtitle: 'المواجهة الكلاسيكية بين لاعبين',
          tag: '2 لاعبين',
          icon: Icons.grid_3x3_rounded,
          color: const Color(0xFF3B82F6),
          builder: () => TicTacToeGame(
            players: _players,
            onScoresUpdated: () => setState(() {}),
          ),
        ),
        _GameInfo(
          title: 'تخمين السباق',
          subtitle: 'أول من يصيب الرقم السري يفوز',
          tag: '2 - 10 لاعبين',
          icon: Icons.track_changes_rounded,
          color: AppTheme.accentPink,
          builder: () => GuessRaceGame(
            players: _players,
            onScoresUpdated: () => setState(() {}),
          ),
        ),
        _GameInfo(
          title: 'أوقف الوقت',
          subtitle: 'المؤقت مخفي تماماً — اعتمد على إحساسك',
          tag: 'مؤقت مخفي',
          icon: Icons.timer_off_rounded,
          color: AppTheme.accentGold,
          builder: () => StopTimeGame(
            players: _players,
            onScoresUpdated: () => setState(() {}),
          ),
        ),
        _GameInfo(
          title: 'مافيا',
          subtitle: 'أدوار سرية، ليل ونهار، تصويت وإقصاء',
          tag: '4+ لاعبين',
          icon: Icons.masks_rounded,
          color: const Color(0xFFEF4444),
          builder: () => MafiaGame(
            players: _players,
            onScoresUpdated: () => setState(() {}),
          ),
        ),
        _GameInfo(
          title: 'روليت التحدي',
          subtitle: 'عجلة دوّارة لاختيار لاعب أو حكم عشوائي',
          tag: 'جديد',
          icon: Icons.casino_rounded,
          color: const Color(0xFFEAB308),
          builder: () => RouletteGame(
            players: _players,
          ),
        ),
        _GameInfo(
          title: 'رد الفعل السريع',
          subtitle: 'اضغط فور تحول الشاشة للأخضر',
          tag: 'سرعة',
          icon: Icons.bolt_rounded,
          color: const Color(0xFF10B981),
          builder: () => ReactionGame(
            players: _players,
            onScoresUpdated: () => setState(() {}),
          ),
        ),
        _GameInfo(
          title: 'ذاكرة الألوان',
          subtitle: 'احفظ وأعد تسلسل الألوان المتزايد',
          tag: 'تركيز',
          icon: Icons.psychology_rounded,
          color: const Color(0xFF8B5CF6),
          builder: () => MemorySequenceGame(
            players: _players,
            onScoresUpdated: () => setState(() {}),
          ),
        ),
        _GameInfo(
          title: 'سباق النقر',
          subtitle: 'أكثر عدد نقرات خلال 10 ثوانٍ',
          tag: 'حماس',
          icon: Icons.touch_app_rounded,
          color: const Color(0xFFF97316),
          builder: () => TapRaceGame(
            players: _players,
            onScoresUpdated: () => setState(() {}),
          ),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final games = _games;
    final leader = List<Player>.from(_players)
      ..sort((a, b) => b.score.compareTo(a.score));
    final topPlayer = leader.first;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppTheme.accentTeal, Color(0xFF0EA5E9)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.sports_esports_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'تحدي الشلة (Beta)',
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              'ألعاب جماعية أوفلاين على جهاز واحد',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white60,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'لوحة الترتيب',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => ScoreboardScreen(
                                players: _players,
                                onResetScores: _resetAllScores,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.emoji_events_rounded,
                          color: AppTheme.accentGold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceDark,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.groups_rounded,
                            color: AppTheme.accentTeal,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'عدد اللاعبين:',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          IconButton.filledTonal(
                            onPressed: _playerCount > 2
                                ? () => _updatePlayerCount(_playerCount - 1)
                                : null,
                            icon: const Icon(Icons.remove_rounded),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Text(
                              '$_playerCount',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.accentTeal,
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            onPressed: _playerCount < 10
                                ? () => _updatePlayerCount(_playerCount + 1)
                                : null,
                            icon: const Icon(Icons.add_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'اضغط على اسم أي لاعب لتعديله:',
                        style: TextStyle(fontSize: 12, color: Colors.white54),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _players.map((p) {
                          return InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _editPlayerName(p),
                            child: PlayerBadge(
                              player: p,
                              trailingText: '${p.score} ن',
                            ),
                          );
                        }).toList(),
                      ),
                      if (topPlayer.score > 0) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.accentGold.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.emoji_events_rounded,
                                color: AppTheme.accentGold,
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'المتصدر حاليًا: ${topPlayer.name} (${topPlayer.score} نقطة)',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.accentGold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: Text(
                    'اختر اللعبة وابدأ التحدي',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 230,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.92,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final game = games[index];
                      return InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => game.builder(),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceDark,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: game.color.withOpacity(0.35),
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor: game.color.withOpacity(0.2),
                                    child: Icon(
                                      game.icon,
                                      color: game.color,
                                      size: 26,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: game.color.withOpacity(0.18),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      game.tag,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: game.color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Text(
                                game.title,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                game.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white60,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: games.length,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
