import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/player.dart';
import '../widgets/common_widgets.dart';

class MemorySequenceGame extends StatefulWidget {
  final List<Player> players;
  final VoidCallback onScoresUpdated;

  const MemorySequenceGame({
    super.key,
    required this.players,
    required this.onScoresUpdated,
  });

  @override
  State<MemorySequenceGame> createState() => _MemorySequenceGameState();
}

enum _MemPhase { pass, showing, input, failed, winner }

class _MemorySequenceGameState extends State<MemorySequenceGame> {
  final Random _random = Random();
  final List<Color> _tileColors = const [
    Color(0xFFEF4444), // Red
    Color(0xFF3B82F6), // Blue
    Color(0xFF22C55E), // Green
    Color(0xFFF59E0B), // Yellow
  ];
  final List<IconData> _tileIcons = const [
    Icons.favorite_rounded,
    Icons.water_drop_rounded,
    Icons.eco_rounded,
    Icons.bolt_rounded,
  ];

  late List<int> _activePlayers;
  int _turnPointer = 0;
  List<int> _sequence = [];
  int _inputIndex = 0;
  int? _activeTile;
  _MemPhase _phase = _MemPhase.pass;
  int _round = 1;
  Player? _eliminatedPlayer;
  Player? _winner;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _initGame();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _initGame() {
    _activePlayers = List.generate(widget.players.length, (i) => i);
    _turnPointer = 0;
    _sequence = [_random.nextInt(4), _random.nextInt(4)];
    _inputIndex = 0;
    _activeTile = null;
    _round = 1;
    _eliminatedPlayer = null;
    _winner = null;
    _phase = _MemPhase.pass;
  }

  Player get _currentPlayer => widget.players[_activePlayers[_turnPointer]];

  Future<void> _playSequence() async {
    setState(() {
      _phase = _MemPhase.showing;
      _inputIndex = 0;
      _activeTile = null;
    });

    await Future.delayed(const Duration(milliseconds: 500));
    for (final tile in _sequence) {
      if (_disposed || !mounted) return;
      setState(() => _activeTile = tile);
      await Future.delayed(const Duration(milliseconds: 520));
      if (_disposed || !mounted) return;
      setState(() => _activeTile = null);
      await Future.delayed(const Duration(milliseconds: 220));
    }

    if (_disposed || !mounted) return;
    setState(() {
      _phase = _MemPhase.input;
    });
  }

  Future<void> _handleTileTap(int index) async {
    if (_phase != _MemPhase.input) return;

    setState(() => _activeTile = index);
    Future.delayed(const Duration(milliseconds: 180), () {
      if (!_disposed && mounted) {
        setState(() => _activeTile = null);
      }
    });

    if (index == _sequence[_inputIndex]) {
      _inputIndex++;
      if (_inputIndex == _sequence.length) {
        // Turn succeeded!
        await Future.delayed(const Duration(milliseconds: 300));
        if (_disposed || !mounted) return;
        setState(() {
          _turnPointer++;
          if (_turnPointer >= _activePlayers.length) {
            _turnPointer = 0;
            _round++;
            _sequence.add(_random.nextInt(4));
          }
          _phase = _MemPhase.pass;
        });
      }
    } else {
      // Mistake: eliminate current player
      final outPlayer = _currentPlayer;
      _activePlayers.removeAt(_turnPointer);
      if (_activePlayers.length == 1) {
        final win = widget.players[_activePlayers.first];
        win.score += 5;
        win.wins += 1;
        widget.onScoresUpdated();
        setState(() {
          _eliminatedPlayer = outPlayer;
          _winner = win;
          _phase = _MemPhase.winner;
        });
      } else {
        if (_turnPointer >= _activePlayers.length) {
          _turnPointer = 0;
        }
        setState(() {
          _eliminatedPlayer = outPlayer;
          _phase = _MemPhase.failed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('ذاكرة الألوان')),
        body: SafeArea(child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    switch (_phase) {
      case _MemPhase.pass:
        return PassDevicePrompt(
          player: _currentPlayer,
          instruction:
              'الجولة $_round • طول التسلسل: ${_sequence.length}\nراقب ترتيب الألوان ثم أعد الضغط عليها بنفس الترتيب!',
          buttonText: 'اعرض التسلسل',
          onReady: _playSequence,
        );
      case _MemPhase.showing:
      case _MemPhase.input:
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  PlayerBadge(player: _currentPlayer, highlighted: true),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceDark,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'المتبقي: ${_activePlayers.length}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                _phase == _MemPhase.showing
                    ? 'ركّز في التسلسل...'
                    : 'دورك! (${_inputIndex + 1} من ${_sequence.length})',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _phase == _MemPhase.showing
                      ? AppTheme.accentGold
                      : AppTheme.accentTeal,
                ),
              ),
              const Spacer(),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    itemCount: 4,
                    itemBuilder: (context, index) {
                      final lit = _activeTile == index;
                      final baseColor = _tileColors[index];
                      return GestureDetector(
                        onTap: () => _handleTileTap(index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          decoration: BoxDecoration(
                            color: lit ? baseColor : baseColor.withOpacity(0.32),
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                              color: lit ? Colors.white : baseColor.withOpacity(0.7),
                              width: lit ? 4 : 2,
                            ),
                            boxShadow: lit
                                ? [
                                    BoxShadow(
                                      color: baseColor.withOpacity(0.8),
                                      blurRadius: 26,
                                      spreadRadius: 2,
                                    ),
                                  ]
                                : [],
                          ),
                          child: Icon(
                            _tileIcons[index],
                            size: 56,
                            color: lit ? Colors.white : Colors.white70,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        );
      case _MemPhase.failed:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.redAccent, width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.close_rounded, size: 64, color: Colors.redAccent),
                  const SizedBox(height: 12),
                  Text(
                    'خرج ${_eliminatedPlayer?.name ?? ''}!',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'أخطأ في التسلسل. المتبقي في المنافسة: ${_activePlayers.length} لاعبين',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => setState(() => _phase = _MemPhase.pass),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentTeal,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: const Text('كمّل المنافسة'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      case _MemPhase.winner:
        return SingleChildScrollView(
          child: RoundResultCard(
            title: 'فاز ${_winner!.name}!',
            subtitle:
                'صمد حتى الجولة $_round بطول تسلسل ${_sequence.length} وحصل على +5 نقاط',
            winner: _winner,
            onPlayAgain: () => setState(_initGame),
            onExit: () => Navigator.pop(context),
          ),
        );
    }
  }
}
