import 'dart:math';
import 'package:flutter/material.dart';
import '../models/player.dart';
import '../widgets/common_widgets.dart';

class RouletteGame extends StatefulWidget {
  final List<Player> players;

  const RouletteGame({
    super.key,
    required this.players,
  });

  @override
  State<RouletteGame> createState() => _RouletteGameState();
}

class _RouletteGameState extends State<RouletteGame>
    with SingleTickerProviderStateMixin {
  final Random _random = Random();
  late AnimationController _controller;
  late Animation<double> _animation;

  bool _daresMode = false;
  double _currentAngle = 0;
  bool _spinning = false;
  String? _selectedResult;
  Color _resultColor = AppTheme.accentGold;

  static const List<String> _dares = [
    'احكِ موقف محرج',
    'تكلّم بلهجة ثانية',
    'غنِّ مقطع أغنية',
    'سوي 5 قفزات',
    'جاوب بصراحة',
    'امدح شخص هنا',
    'قلّد شخصية مشهورة',
    'جولة صامتة',
  ];

  static const List<Color> _dareColors = [
    Color(0xFFE53935),
    Color(0xFF1E88E5),
    Color(0xFF43A047),
    Color(0xFFFB8C00),
    Color(0xFF8E24AA),
    Color(0xFF00ACC1),
    Color(0xFFEC4899),
    Color(0xFFEAB308),
  ];

  List<String> get _items =>
      _daresMode ? _dares : widget.players.map((p) => p.name).toList();

  List<Color> get _colors =>
      _daresMode ? _dareColors : widget.players.map((p) => p.color).toList();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
    _animation = const AlwaysStoppedAnimation<double>(0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _spin() {
    if (_spinning || _items.isEmpty) return;

    final extraTurns = 5 + _random.nextInt(4);
    final randomOffset = _random.nextDouble() * 2 * pi;
    final targetAngle = _currentAngle + extraTurns * 2 * pi + randomOffset;

    _animation = Tween<double>(
      begin: _currentAngle,
      end: targetAngle,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    setState(() {
      _spinning = true;
      _selectedResult = null;
    });

    _controller
      ..reset()
      ..forward().whenComplete(() {
        if (!mounted) return;
        _currentAngle = targetAngle % (2 * pi);
        final count = _items.length;
        final sliceAngle = (2 * pi) / count;
        // Pointer is at the top (-pi/2). Find which slice sits under it.
        final normalized = ((2 * pi) - (_currentAngle % (2 * pi))) % (2 * pi);
        final index = (normalized / sliceAngle).floor() % count;
        setState(() {
          _spinning = false;
          _selectedResult = _items[index];
          _resultColor = _colors[index % _colors.length];
        });
      });
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final colors = _colors;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('روليت التحدي')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceDark,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _modeButton(
                          label: 'اختيار لاعب',
                          selected: !_daresMode,
                          onTap: () {
                            if (_spinning) return;
                            setState(() {
                              _daresMode = false;
                              _selectedResult = null;
                            });
                          },
                        ),
                      ),
                      Expanded(
                        child: _modeButton(
                          label: 'أحكام وتحديات',
                          selected: _daresMode,
                          onTap: () {
                            if (_spinning) return;
                            setState(() {
                              _daresMode = true;
                              _selectedResult = null;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (_selectedResult != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: _resultColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _resultColor, width: 2),
                    ),
                    child: Column(
                      children: [
                        Text(
                          _daresMode ? 'الحكم المختار:' : 'الاختيار وقع على:',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _selectedResult!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: _resultColor,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  const SizedBox(
                    height: 68,
                    child: Center(
                      child: Text(
                        'اضغط على "لفّ العجلة" لبدء السحب العشوائي',
                        style: TextStyle(color: Colors.white60, fontSize: 15),
                      ),
                    ),
                  ),
                const Spacer(),
                Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: SizedBox(
                        width: 290,
                        height: 290,
                        child: AnimatedBuilder(
                          animation: _animation,
                          builder: (context, _) {
                            final angle =
                                _spinning ? _animation.value : _currentAngle;
                            return Transform.rotate(
                              angle: angle,
                              child: CustomPaint(
                                painter: _WheelPainter(
                                  items: items,
                                  colors: colors,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_drop_down_rounded,
                      size: 56,
                      color: AppTheme.accentGold,
                    ),
                  ],
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton.icon(
                    onPressed: _spinning ? null : _spin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentGold,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    icon: const Icon(Icons.casino_rounded, size: 28),
                    label: Text(
                      _spinning ? 'جاري اللف...' : 'لفّ العجلة!',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppTheme.accentGold : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: selected ? Colors.black : Colors.white70,
            ),
          ),
        ),
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  final List<String> items;
  final List<Color> colors;

  _WheelPainter({required this.items, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2;
    final count = items.length;
    if (count == 0) return;

    final sliceAngle = (2 * pi) / count;
    final paint = Paint()..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = Colors.white24
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (int i = 0; i < count; i++) {
      final startAngle = -pi / 2 + i * sliceAngle;
      paint.color = colors[i % colors.length];
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sliceAngle,
        true,
        paint,
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sliceAngle,
        true,
        borderPaint,
      );

      // Draw text
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(startAngle + sliceAngle / 2);
      final textPainter = TextPainter(
        text: TextSpan(
          text: items[i],
          style: TextStyle(
            color: Colors.white,
            fontSize: count > 6 ? 11 : 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.rtl,
        maxLines: 1,
      )..layout(maxWidth: radius * 0.62);
      textPainter.paint(
        canvas,
        Offset(radius * 0.25, -textPainter.height / 2),
      );
      canvas.restore();
    }

    // Center hub
    canvas.drawCircle(
      center,
      20,
      Paint()..color = AppTheme.bgDark,
    );
    canvas.drawCircle(
      center,
      20,
      Paint()
        ..color = AppTheme.accentGold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) {
    return oldDelegate.items != items || oldDelegate.colors != colors;
  }
}
