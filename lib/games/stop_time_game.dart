import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/player.dart';
import '../widgets/common_widgets.dart';

class StopTimeGame extends StatefulWidget {
  final List<Player> players;
  final VoidCallback onScoresUpdated;

  const StopTimeGame({
    super.key,
    required this.players,
    required this.onScoresUpdated,
  });

  @override
  State<StopTimeGame> createState() => _StopTimeGameState();
}

class _TimeResult {
  final Player player;
  final int stoppedMs;
  final int diffMs;

  _TimeResult({
    required this.player,
    required this.stoppedMs,
    required this.diffMs,
  });
}

enum _StopPhase { setup, pass, playing, turnResult, finalResult }

class _StopTimeGameState extends State<StopTimeGame> {
  final Random _random = Random();
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _pulseTimer;

  int _targetMs = 5000;
  int _currentIndex = 0;
  _StopPhase _phase = _StopPhase.setup;
  bool _pulse = false;
  final List<_TimeResult> _results = [];

  @override
  void dispose() {
    _pulseTimer?.cancel();
    _stopwatch.stop();
    super.dispose();
  }

  void _startRound({bool randomTarget = false}) {
    setState(() {
      if (randomTarget) {
        final secs = 3 + _random.nextInt(6);
        final half = _random.nextBool() ? 500 : 0;
        _targetMs = secs * 1000 + half;
      }
      _currentIndex = 0;
      _results.clear();
      _phase = _StopPhase.pass;
    });
  }

  void _startTimer() {
    _stopwatch.reset();
    _stopwatch.start();
    _pulseTimer?.cancel();
    _pulseTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted) return;
      setState(() => _pulse = !_pulse);
    });
    setState(() {
      _pulse = true;
      _phase = _StopPhase.playing;
    });
  }

  void _stopTimer() {
    _pulseTimer?.cancel();
    _stopwatch.stop();
    final elapsed = _stopwatch.elapsedMilliseconds;
    final diff = (elapsed - _targetMs).abs();
    final player = widget.players[_currentIndex];

    setState(() {
      _results.add(_TimeResult(player: player, stoppedMs: elapsed, diffMs: diff));
      _phase = _StopPhase.turnResult;
    });
  }

  void _nextTurn() {
    if (_currentIndex + 1 < widget.players.length) {
      setState(() {
        _currentIndex++;
        _phase = _StopPhase.pass;
      });
    } else {
      final sorted = List<_TimeResult>.from(_results)
        ..sort((a, b) => a.diffMs.compareTo(b.diffMs));
      final winner = sorted.first.player;
      winner.score += 5;
      winner.wins += 1;
      widget.onScoresUpdated();
      setState(() {
        _phase = _StopPhase.finalResult;
      });
    }
  }

  String _formatMs(int ms) {
    final seconds = (ms ~/ 1000).toString();
    final centis = ((ms % 1000) ~/ 10).toString().padLeft(2, '0');
    return '$seconds.$centis';
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('أوقف الوقت')),
        body: SafeArea(child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    switch (_phase) {
      case _StopPhase.setup:
        return _buildSetup();
      case _StopPhase.pass:
        return PassDevicePrompt(
          player: widget.players[_currentIndex],
          instruction:
              'أوقف الساعة عند ${_formatMs(_targetMs)} ثانية بالضبط!\nالمؤقت مخفي تمامًا أثناء المحاولة — عدّ ببالك!',
          buttonText: 'ابدأ محاولتي',
          onReady: _startTimer,
        );
      case _StopPhase.playing:
        return _buildPlaying();
      case _StopPhase.turnResult:
        return _buildTurnResult();
      case _StopPhase.finalResult:
        return _buildFinalResult();
    }
  }

  Widget _buildSetup() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 16),
          const Icon(Icons.timer_off_rounded, size: 70, color: AppTheme.accentGold),
          const SizedBox(height: 12),
          const Text(
            'تحدي المؤقت المخفي',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'المؤقت لا يظهر أثناء اللعب! أقرب لاعب للوقت المطلوب يفوز بـ 5 نقاط.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: Colors.white70),
          ),
          const SizedBox(height: 24),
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
                  'اختر الوقت المطلوب:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [3000, 5000, 7000, 10000].map((ms) {
                    return ChoiceChip(
                      label: Text('${ms ~/ 1000} ثوانٍ'),
                      selected: _targetMs == ms,
                      onSelected: (_) => setState(() => _targetMs = ms),
                      selectedColor: AppTheme.accentGold,
                      labelStyle: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _startRound(randomTarget: false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentGold,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('ابدأ بالوقت المحدد'),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: () => _startRound(randomTarget: true),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  side: const BorderSide(color: AppTheme.accentGold),
                  foregroundColor: AppTheme.accentGold,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.shuffle_rounded),
                label: const Text('عشوائي'),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildPlaying() {
    final player = widget.players[_currentIndex];

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          PlayerBadge(player: player, highlighted: true),
          const SizedBox(height: 20),
          Text(
            'الهدف: ${_formatMs(_targetMs)} ثانية',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppTheme.accentGold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'الوقت يعمل في الخفاء — اضغط عندما تعتقد أنك وصلت!',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white60, fontSize: 14),
          ),
          const Spacer(),
          AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.surfaceDark,
              border: Border.all(
                color: _pulse ? player.color : player.color.withOpacity(0.4),
                width: _pulse ? 8 : 4,
              ),
              boxShadow: [
                BoxShadow(
                  color: player.color.withOpacity(_pulse ? 0.35 : 0.1),
                  blurRadius: _pulse ? 30 : 12,
                ),
              ],
            ),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.visibility_off_rounded, size: 54, color: Colors.white38),
                SizedBox(height: 12),
                Text(
                  'مخفي',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.white54,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 70,
            child: ElevatedButton.icon(
              onPressed: _stopTimer,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              icon: const Icon(Icons.stop_circle_rounded, size: 32),
              label: const Text(
                'أوقِف الآن!',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildTurnResult() {
    final last = _results.last;
    final exact = last.diffMs <= 80;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppTheme.surfaceDark,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: last.player.color, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PlayerBadge(player: last.player, highlighted: true),
              const SizedBox(height: 20),
              Text(
                '${_formatMs(last.stoppedMs)} ثانية',
                style: const TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                exact
                    ? 'دقة خرافية! 🎯'
                    : 'الفرق عن الهدف: ${(last.diffMs / 1000).toStringAsFixed(2)} ثانية',
                style: TextStyle(
                  fontSize: 17,
                  color: exact ? Colors.greenAccent : AppTheme.accentGold,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _nextTurn,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentTeal,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(
                    _currentIndex + 1 < widget.players.length
                        ? 'دور اللاعب التالي'
                        : 'عرض النتائج النهائية',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFinalResult() {
    final sorted = List<_TimeResult>.from(_results)
      ..sort((a, b) => a.diffMs.compareTo(b.diffMs));
    final winner = sorted.first;

    return SingleChildScrollView(
      child: RoundResultCard(
        title: 'فاز ${winner.player.name}!',
        subtitle:
            'الهدف كان ${_formatMs(_targetMs)} ثانية • أقرب فرق ${(winner.diffMs / 1000).toStringAsFixed(2)} ثانية (+5 نقاط)',
        winner: winner.player,
        details: List.generate(sorted.length, (i) {
          final r = sorted[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Text(
                  '#${i + 1}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.accentGold,
                  ),
                ),
                const SizedBox(width: 10),
                CircleAvatar(
                  radius: 12,
                  backgroundColor: r.player.color,
                  child: Icon(r.player.icon, size: 13, color: Colors.white),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    r.player.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '${_formatMs(r.stoppedMs)}ث (±${(r.diffMs / 1000).toStringAsFixed(2)})',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          );
        }),
        onPlayAgain: () => setState(() => _phase = _StopPhase.setup),
        onExit: () => Navigator.pop(context),
      ),
    );
  }
}
