import 'dart:async';
import 'package:flutter/material.dart';
import '../models/player.dart';
import '../widgets/common_widgets.dart';

class TapRaceGame extends StatefulWidget {
  final List<Player> players;
  final VoidCallback onScoresUpdated;

  const TapRaceGame({
    super.key,
    required this.players,
    required this.onScoresUpdated,
  });

  @override
  State<TapRaceGame> createState() => _TapRaceGameState();
}

class _TapResult {
  final Player player;
  final int taps;

  _TapResult({required this.player, required this.taps});
}

enum _TapPhase { pass, playing, turnResult, finalResult }

class _TapRaceGameState extends State<TapRaceGame> {
  static const int _durationSeconds = 10;
  Timer? _timer;
  int _currentIndex = 0;
  int _taps = 0;
  int _remainingMs = _durationSeconds * 1000;
  _TapPhase _phase = _TapPhase.pass;
  final List<_TapResult> _results = [];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTurn() {
    _timer?.cancel();
    setState(() {
      _taps = 0;
      _remainingMs = _durationSeconds * 1000;
      _phase = _TapPhase.playing;
    });

    _timer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _remainingMs -= 50;
        if (_remainingMs <= 0) {
          _remainingMs = 0;
          timer.cancel();
          _results.add(
            _TapResult(player: widget.players[_currentIndex], taps: _taps),
          );
          _phase = _TapPhase.turnResult;
        }
      });
    });
  }

  void _onTapButton() {
    if (_phase != _TapPhase.playing || _remainingMs <= 0) return;
    setState(() {
      _taps++;
    });
  }

  void _nextTurn() {
    if (_currentIndex + 1 < widget.players.length) {
      setState(() {
        _currentIndex++;
        _phase = _TapPhase.pass;
      });
    } else {
      final sorted = List<_TapResult>.from(_results)
        ..sort((a, b) => b.taps.compareTo(a.taps));
      final winner = sorted.first.player;
      winner.score += 4;
      winner.wins += 1;
      widget.onScoresUpdated();
      setState(() {
        _phase = _TapPhase.finalResult;
      });
    }
  }

  void _restart() {
    setState(() {
      _currentIndex = 0;
      _taps = 0;
      _results.clear();
      _phase = _TapPhase.pass;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('سباق النقر السريع')),
        body: SafeArea(child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    switch (_phase) {
      case _TapPhase.pass:
        return PassDevicePrompt(
          player: widget.players[_currentIndex],
          instruction:
              'اضغط على الزر بأقصى سرعة ممكنة خلال $_durationSeconds ثوانٍ!',
          buttonText: 'ابدأ العد',
          onReady: _startTurn,
        );
      case _TapPhase.playing:
        final player = widget.players[_currentIndex];
        final progress = _remainingMs / (_durationSeconds * 1000);
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              PlayerBadge(player: player, highlighted: true),
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 14,
                  backgroundColor: AppTheme.surfaceDark,
                  valueColor: AlwaysStoppedAnimation<Color>(player.color),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'الوقت المتبقي: ${(_remainingMs / 1000).toStringAsFixed(1)} ثانية',
                style: const TextStyle(fontSize: 18, color: Colors.white70),
              ),
              const Spacer(),
              Text(
                '$_taps',
                style: TextStyle(
                  fontSize: 64,
                  fontWeight: FontWeight.w900,
                  color: player.color,
                ),
              ),
              const Text(
                'نقرة',
                style: TextStyle(fontSize: 18, color: Colors.white60),
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTapDown: (_) => _onTapButton(),
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: player.color,
                    boxShadow: [
                      BoxShadow(
                        color: player.color.withOpacity(0.5),
                        blurRadius: 30,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text(
                      'اضغط!',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        );
      case _TapPhase.turnResult:
        final last = _results.last;
        final cps = (last.taps / _durationSeconds).toStringAsFixed(1);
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
                  const SizedBox(height: 18),
                  Text(
                    '${last.taps} نقرة',
                    style: const TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'المعدل: $cps نقرة/ثانية',
                    style: const TextStyle(fontSize: 16, color: Colors.white70),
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
                            : 'عرض النتائج',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      case _TapPhase.finalResult:
        final sorted = List<_TapResult>.from(_results)
          ..sort((a, b) => b.taps.compareTo(a.taps));
        final winner = sorted.first;

        return SingleChildScrollView(
          child: RoundResultCard(
            title: 'فاز ${winner.player.name}!',
            subtitle: 'سجّل ${winner.taps} نقرة في $_durationSeconds ثوانٍ (+4 نقاط)',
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
                      '${r.taps} نقرة',
                      style: const TextStyle(
                        color: Colors.white70,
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
