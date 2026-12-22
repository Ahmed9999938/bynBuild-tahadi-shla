import 'package:flutter/material.dart';
import '../models/player.dart';
import '../widgets/common_widgets.dart';

class ScoreboardScreen extends StatelessWidget {
  final List<Player> players;
  final VoidCallback onResetScores;

  const ScoreboardScreen({
    super.key,
    required this.players,
    required this.onResetScores,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = List<Player>.from(players)
      ..sort((a, b) => b.score.compareTo(a.score));

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('لوحة الترتيب'),
          actions: [
            IconButton(
              tooltip: 'تصفير النقاط',
              icon: const Icon(Icons.restart_alt_rounded),
              onPressed: () {
                showDialog<void>(
                  context: context,
                  builder: (ctx) => Directionality(
                    textDirection: TextDirection.rtl,
                    child: AlertDialog(
                      backgroundColor: AppTheme.surfaceDark,
                      title: const Text('تصفير النقاط؟'),
                      content: const Text(
                        'سيتم إعادة نقاط وفوز جميع اللاعبين إلى صفر.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('إلغاء'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            onResetScores();
                            Navigator.pop(ctx);
                          },
                          child: const Text('تصفير'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        body: SafeArea(
          child: sorted.isEmpty
              ? const Center(child: Text('لا يوجد لاعبون'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: sorted.length,
                  itemBuilder: (context, index) {
                    final p = sorted[index];
                    final isTop = index == 0 && p.score > 0;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isTop
                            ? AppTheme.accentGold.withOpacity(0.15)
                            : AppTheme.surfaceDark,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isTop ? AppTheme.accentGold : Colors.white12,
                          width: isTop ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 36,
                            child: Center(
                              child: isTop
                                  ? const Icon(
                                      Icons.emoji_events_rounded,
                                      color: AppTheme.accentGold,
                                      size: 28,
                                    )
                                  : Text(
                                      '#${index + 1}',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white70,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: p.color,
                            child: Icon(p.icon, color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'عدد الانتصارات: ${p.wins}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.white60,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: p.color.withOpacity(0.25),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              '${p.score} نقطة',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
