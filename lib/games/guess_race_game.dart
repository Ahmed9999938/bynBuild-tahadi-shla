import 'dart:math';
import 'package:flutter/material.dart';
import '../models/player.dart';
import '../widgets/common_widgets.dart';

class GuessRaceGame extends StatefulWidget {
  final List<Player> players;
  final VoidCallback onScoresUpdated;

  const GuessRaceGame({
    super.key,
    required this.players,
    required this.onScoresUpdated,
  });

  @override
  State<GuessRaceGame> createState() => _GuessRaceGameState();
}

class _GuessEntry {
  final Player player;
  final int value;
  final String hint;

  _GuessEntry({
    required this.player,
    required this.value,
    required this.hint,
  });
}

class _GuessRaceGameState extends State<GuessRaceGame> {
  final Random _random = Random();
  final TextEditingController _controller = TextEditingController();

  int _maxNumber = 100;
  bool _started = false;
  late int _secretNumber;
  int _currentPlayerIndex = 0;
  Player? _winner;
  String _feedback = '';
  Color _feedbackColor = Colors.white70;
  int _minBound = 1;
  int _maxBound = 100;
  final List<_GuessEntry> _history = [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _startGame() {
    setState(() {
      _started = true;
      _secretNumber = _random.nextInt(_maxNumber) + 1;
      _currentPlayerIndex = 0;
      _winner = null;
      _minBound = 1;
      _maxBound = _maxNumber;
      _feedback = 'خمّن الرقم السري بين 1 و $_maxNumber';
      _feedbackColor = Colors.white70;
      _history.clear();
      _controller.clear();
    });
  }

  void _submitGuess() {
    final text = _controller.text.trim();
    final guess = int.tryParse(text);
    if (guess == null || guess < 1 || guess > _maxNumber) {
      setState(() {
        _feedback = 'أدخل رقمًا صحيحًا بين 1 و $_maxNumber';
        _feedbackColor = AppTheme.accentGold;
      });
      return;
    }

    final currentPlayer = widget.players[_currentPlayerIndex];
    _controller.clear();

    if (guess == _secretNumber) {
      setState(() {
        _winner = currentPlayer;
        currentPlayer.score += 5;
        currentPlayer.wins += 1;
        _feedback = 'إجابة صحيحة! الرقم السري هو $_secretNumber';
        _feedbackColor = Colors.greenAccent;
        _history.insert(
          0,
          _GuessEntry(player: currentPlayer, value: guess, hint: 'صحيح! 🎯'),
        );
      });
      widget.onScoresUpdated();
      return;
    }

    final diff = (_secretNumber - guess).abs();
    final closeness = diff <= (_maxNumber * 0.05).ceil()
        ? ' (قريب جدًا 🔥)'
        : diff <= (_maxNumber * 0.15).ceil()
            ? ' (قريب)'
            : '';

    final hint = guess < _secretNumber
        ? 'أكبر من $guess ↑$closeness'
        : 'أصغر من $guess ↓$closeness';

    setState(() {
      if (guess < _secretNumber && guess >= _minBound) {
        _minBound = guess + 1;
      } else if (guess > _secretNumber && guess <= _maxBound) {
        _maxBound = guess - 1;
      }
      _feedback = hint;
      _feedbackColor = guess < _secretNumber ? Colors.lightBlueAccent : Colors.orangeAccent;
      _history.insert(
        0,
        _GuessEntry(
          player: currentPlayer,
          value: guess,
          hint: guess < _secretNumber ? 'الرقم أكبر ↑' : 'الرقم أصغر ↓',
        ),
      );
      _currentPlayerIndex = (_currentPlayerIndex + 1) % widget.players.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('تخمين السباق')),
        body: SafeArea(
          child: !_started ? _buildSetup() : _buildPlay(),
        ),
      ),
    );
  }

  Widget _buildSetup() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 16),
          const Icon(Icons.track_changes_rounded, size: 70, color: AppTheme.accentPink),
          const SizedBox(height: 14),
          const Text(
            'سباق التخمين',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'كل لاعب يخمن بدوره، وأول من يصيب الرقم السري يفوز بـ 5 نقاط!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: Colors.white70),
          ),
          const SizedBox(height: 28),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'اختر مستوى الصعوبة:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _difficultyChip('سهل (1 - 50)', 50),
                    _difficultyChip('متوسط (1 - 100)', 100),
                    _difficultyChip('صعب (1 - 500)', 500),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _startGame,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentPink,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('ابدأ السباق', style: TextStyle(fontSize: 18)),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _difficultyChip(String label, int value) {
    final selected = _maxNumber == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _maxNumber = value),
      selectedColor: AppTheme.accentPink,
      labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
    );
  }

  Widget _buildPlay() {
    final currentPlayer = widget.players[_currentPlayerIndex];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'النطاق الحالي: $_minBound — $_maxBound',
                style: const TextStyle(fontSize: 15, color: Colors.white70),
              ),
              Text(
                'المحاولات: ${_history.length}',
                style: const TextStyle(fontSize: 15, color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_winner != null)
          Expanded(
            child: SingleChildScrollView(
              child: RoundResultCard(
                title: 'فاز ${_winner!.name}!',
                subtitle: 'أصاب الرقم السري $_secretNumber خلال ${_history.length} محاولة وحصل على +5 نقاط',
                winner: _winner,
                onPlayAgain: _startGame,
                onExit: () => Navigator.pop(context),
              ),
            ),
          )
        else ...[
          PlayerBadge(
            player: currentPlayer,
            highlighted: true,
            trailingText: 'دورك الآن',
          ),
          const SizedBox(height: 16),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _feedbackColor.withOpacity(0.5)),
            ),
            child: Text(
              _feedback,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _feedbackColor,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: InputDecoration(
                      hintText: 'اكتب تخمينك...',
                      filled: true,
                      fillColor: AppTheme.cardDark,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (_) => _submitGuess(),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _submitGuess,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: currentPlayer.color,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 18,
                    ),
                  ),
                  child: const Text('خمّن'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _history.isEmpty
                ? const Center(
                    child: Text(
                      'لم تبدأ التخمينات بعد',
                      style: TextStyle(color: Colors.white38),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _history.length,
                    itemBuilder: (context, index) {
                      final entry = _history[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceDark,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: entry.player.color,
                              child: Text(
                                '${entry.value}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              entry.player.name,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const Spacer(),
                            Text(
                              '${entry.value}  •  ${entry.hint}',
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ],
    );
  }
}
