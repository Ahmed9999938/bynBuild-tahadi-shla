import 'package:flutter/material.dart';
import '../models/player.dart';
import '../widgets/common_widgets.dart';

class TicTacToeGame extends StatefulWidget {
  final List<Player> players;
  final VoidCallback onScoresUpdated;

  const TicTacToeGame({
    super.key,
    required this.players,
    required this.onScoresUpdated,
  });

  @override
  State<TicTacToeGame> createState() => _TicTacToeGameState();
}

class _TicTacToeGameState extends State<TicTacToeGame> {
  late int _player1Index;
  late int _player2Index;
  bool _pickingPlayers = false;

  List<String> _board = List.filled(9, '');
  bool _isXTurn = true;
  List<int> _winningLine = [];
  String? _winnerMark; // 'X', 'O', or 'DRAW'

  static const List<List<int>> _winPatterns = [
    [0, 1, 2],
    [3, 4, 5],
    [6, 7, 8],
    [0, 3, 6],
    [1, 4, 7],
    [2, 5, 8],
    [0, 4, 8],
    [2, 4, 6],
  ];

  @override
  void initState() {
    super.initState();
    _player1Index = 0;
    _player2Index = widget.players.length > 1 ? 1 : 0;
    _pickingPlayers = widget.players.length > 2;
  }

  Player get _p1 => widget.players[_player1Index];
  Player get _p2 => widget.players[_player2Index];

  void _resetBoard() {
    setState(() {
      _board = List.filled(9, '');
      _isXTurn = true;
      _winningLine = [];
      _winnerMark = null;
    });
  }

  void _handleTap(int index) {
    if (_board[index].isNotEmpty || _winnerMark != null) return;

    setState(() {
      _board[index] = _isXTurn ? 'X' : 'O';
      final result = _checkWinner();
      if (result != null) {
        _winnerMark = result;
        if (result == 'X') {
          _p1.score += 3;
          _p1.wins += 1;
          widget.onScoresUpdated();
        } else if (result == 'O') {
          _p2.score += 3;
          _p2.wins += 1;
          widget.onScoresUpdated();
        }
      } else {
        _isXTurn = !_isXTurn;
      }
    });
  }

  String? _checkWinner() {
    for (final pattern in _winPatterns) {
      final a = _board[pattern[0]];
      final b = _board[pattern[1]];
      final c = _board[pattern[2]];
      if (a.isNotEmpty && a == b && b == c) {
        _winningLine = pattern;
        return a;
      }
    }
    if (!_board.contains('')) {
      return 'DRAW';
    }
    return null;
  }

  Widget _buildPlayerPicker() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 12),
          const Text(
            'اختر المتنافسَين لهذه الجولة',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'اللعبة بين لاعبين اثنين، والفائز يحصل على 3 نقاط',
            style: TextStyle(fontSize: 14, color: Colors.white70),
          ),
          const SizedBox(height: 24),
          _buildPickerRow(
            label: 'اللاعب الأول (X)',
            selectedIndex: _player1Index,
            disabledIndex: _player2Index,
            onSelect: (idx) => setState(() => _player1Index = idx),
          ),
          const SizedBox(height: 20),
          _buildPickerRow(
            label: 'اللاعب الثاني (O)',
            selectedIndex: _player2Index,
            disabledIndex: _player1Index,
            onSelect: (idx) => setState(() => _player2Index = idx),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _pickingPlayers = false;
                  _resetBoard();
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentTeal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('ابدأ المباراة', style: TextStyle(fontSize: 18)),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildPickerRow({
    required String label,
    required int selectedIndex,
    required int disabledIndex,
    required ValueChanged<int> onSelect,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: List.generate(widget.players.length, (i) {
              final p = widget.players[i];
              final isSelected = i == selectedIndex;
              final isDisabled = i == disabledIndex;
              return ChoiceChip(
                label: Text(p.name),
                selected: isSelected,
                onSelected: isDisabled ? null : (_) => onSelect(i),
                selectedColor: p.color.withOpacity(0.85),
                labelStyle: TextStyle(
                  color: isDisabled ? Colors.white30 : Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                avatar: CircleAvatar(
                  backgroundColor: isDisabled ? Colors.white12 : p.color,
                  child: Icon(p.icon, size: 14, color: Colors.white),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إكس أو'),
          actions: [
            if (widget.players.length > 2 && !_pickingPlayers)
              IconButton(
                tooltip: 'تغيير اللاعبين',
                icon: const Icon(Icons.swap_horiz_rounded),
                onPressed: () => setState(() => _pickingPlayers = true),
              ),
          ],
        ),
        body: SafeArea(
          child: _pickingPlayers ? _buildPlayerPicker() : _buildGameBody(),
        ),
      ),
    );
  }

  Widget _buildGameBody() {
    final activePlayer = _isXTurn ? _p1 : _p2;
    Player? winner;
    if (_winnerMark == 'X') winner = _p1;
    if (_winnerMark == 'O') winner = _p2;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: PlayerBadge(
                  player: _p1,
                  highlighted: _winnerMark == null && _isXTurn,
                  trailingText: 'X',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PlayerBadge(
                  player: _p2,
                  highlighted: _winnerMark == null && !_isXTurn,
                  trailingText: 'O',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_winnerMark == null)
            Text(
              'دور ${activePlayer.name} (${_isXTurn ? 'X' : 'O'})',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: activePlayer.color,
              ),
            ),
          const SizedBox(height: 18),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: AspectRatio(
                aspectRatio: 1,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceDark,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: 9,
                    itemBuilder: (context, index) {
                      final mark = _board[index];
                      final isWinCell = _winningLine.contains(index);
                      final color = mark == 'X' ? _p1.color : _p2.color;
                      return GestureDetector(
                        onTap: () => _handleTap(index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          decoration: BoxDecoration(
                            color: isWinCell
                                ? color.withOpacity(0.35)
                                : AppTheme.cardDark,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isWinCell ? color : Colors.white10,
                              width: isWinCell ? 3 : 1,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              mark,
                              style: TextStyle(
                                fontSize: 52,
                                fontWeight: FontWeight.w900,
                                color: color,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (_winnerMark != null)
            RoundResultCard(
              title: _winnerMark == 'DRAW'
                  ? 'تعادل!'
                  : 'فاز ${winner!.name}!',
              subtitle: _winnerMark == 'DRAW'
                  ? 'لا يوجد فائز في هذه الجولة'
                  : 'حصل على +3 نقاط في الترتيب العام',
              winner: winner,
              onPlayAgain: _resetBoard,
              onExit: () => Navigator.pop(context),
            )
          else
            OutlinedButton.icon(
              onPressed: _resetBoard,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white70,
                side: const BorderSide(color: Colors.white24),
              ),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('إعادة اللوحة'),
            ),
        ],
      ),
    );
  }
}
