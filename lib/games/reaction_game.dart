import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/player.dart';
import '../widgets/common_widgets.dart';

class ReactionGame extends StatefulWidget {
  final List<Player> players;
  final VoidCallback onScoresUpdated;

  const ReactionGame({
    super.key,
    required this.players,
    required this.onScoresUpdated,
  });

  @override
  State<ReactionGame> createState() => _ReactionGameState();
}

class _ReactionResult {
  final Player player;
  final int reactionMs;
  final bool tooEarly;

  _ReactionResult({
    required this.player,
    required this.reactionMs,
    this.tooEarly = false,
  });
}

enum _ReactionPhase { pass, waiting, go, turnResult, finalResult }

class _ReactionGameState extends State<ReactionGame> {
  final Random _random = Random();
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _waitTimer;

  int _currentIndex = 0;
  _ReactionPhase _phase = _ReactionPhase.pass;
  final List<_ReactionResult> _results = [];

  @override
  void dispose() {
    _waitTimer?.cancel();
    _stopwatch.stop();
    super.dispose();
  }

  void _startTurn() {
    _waitTimer?.cancel();
    _stopwatch.reset();
    setState(() {
      _phase = _ReactionPhase.waiting;
    });
    final delayMs = 1800 + _random.nextInt(3200);
    _waitTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted) return;
      _stopwatch.start();
      setState(() {
        _phase = _ReactionPhase.go;
      });
    });
  }

  void _handleScreenTap() {
    final player = widget.players[_currentIndex];
    if (_phase == _ReactionPhase.waiting) {
      _waitTimer?.cancel();
      setState(() {
        _results.add(
          _ReactionResult(player: player, reactionMs: 9999, tooEarly: true),
        );
        _phase = _ReactionPhase.turnResult;
      });
    } else if (_phase == _ReactionPhase.go) {
      _stopwatch.stop();
      final ms = _stopwatch.elapsedMilliseconds;
      setState(() {
        _results.add(_ReactionResult(player: player, reactionMs: ms));
        _phase = _ReactionPhase.turnResult;
      });
    }
  }

  void _nextTurn() {
    if (_currentIndex + 1 < widget.players.length) {
      setState(() {
        _currentIndex++;
        _phase = _ReactionPhase.pass;
      });
    } else {
      final sorted = List<_ReactionResult>.from(_results)
        ..sort((a, b) => a.reactionMs.compareTo(b.reactionMs));
      if (!sorted.first.tooEarly) {
        sorted.first.player.score += 4;
        sorted.first.player.wins += 1;
        widget.onScoresUpdated();
      }
      setState(() {
        _phase = _ReactionPhase.finalResult;
      });
    }
  }

  void _restart() {
    setState(() {
      _currentIndex = 0;
      _results.clear();
      _phase = _ReactionPhase.pass;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('رد الفعل السريع')),
        body: SafeArea(child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    switch (_phase) {
      case _ReactionPhase.pass:
        return PassDevicePrompt(
          player: widget.players[_currentIndex],
          instruction: 'انتظر حتى تتحول الشاشة إلى الأخضر ثم اضغط فورًا بأسرع ما يمكنك!',
          buttonText: 'ابدأ المحاولة',
          onReady: _startTurn,
        );
      case _ReactionPhase.waiting:
      case _ReactionPhase.go:
        final isGo = _phase == _ReactionPhase.go;
        return GestureDetector(
          onTapDown: (_) => _handleScreenTap(),
          child: Container(
            width: double.infinity,
            height: double.infinity,
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isGo ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isGo ? Icons.touch_app_rounded : Icons.hourglass_top_rounded,
                  size: 84,
                  color: Colors.white,
                ),
                const SizedBox(height: 20),
                Text(
                  isGo ? 'اضغط الآن!' : 'انتظر...',
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  widget.players[_currentIndex].name,
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        );
      case _ReactionPhase.turnResult:
        final last = _results.last;
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: last.tooEarly ? Colors.redAccent : last.player.color,
                  width: 2,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PlayerBadge(player: last.player, highlighted: true),
                  const SizedBox(height: 20),
                  Icon(
                    last.tooEarly ? Icons.warning_rounded : Icons.bolt_rounded,
                    size: 60,
                    color: last.tooEarly ? Colors.redAccent : AppTheme.accentGold,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    last.tooEarly
                        ? 'ضغطت مبكرًا!'
                        : '${last.reactionMs} ملّي ثانية',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    last.tooEarly
                        ? 'تُسجّل مخالفة لهذه المحاولة'
                        : last.reactionMs < 250
                            ? 'سرعة خارقة! ⚡'
                            : 'استجابة رائعة!',
                    style: const TextStyle(color: Colors.white70, fontSize: 15),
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
                            : 'عرض الفائز',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      case _ReactionPhase.finalResult:
        final sorted = List<_ReactionResult>.from(_results)
          ..sort((a, b) => a.reactionMs.compareTo(b.reactionMs));
        final hasWinner = !sorted.first.tooEarly;
        final winner = hasWinner ? sorted.first.player : null;

        return SingleChildScrollView(
          child: RoundResultCard(
            title: hasWinner ? 'الأسرع: ${winner!.name}!' : 'لا يوجد فائز',
            subtitle: hasWinner
                ? 'استجابة خلال ${sorted.first.reactionMs} ملّي ثانية (+4 نقاط)'
                : 'الجميع ضغط مبكرًا قبل اللون الأخضر!',
            winner: winner,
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
                      r.tooEarly ? 'مبكر ❌' : '${r.reactionMs} ms',
                      style: TextStyle(
                        color: r.tooEarly ? Colors.redAccent : Colors.white70,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            }),
            onPlayAgain: _restart,
            onExit: () => Navigator.pop(context),
          ),
        );
    }
  }
}
