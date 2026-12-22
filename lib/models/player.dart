import 'package:flutter/material.dart';

class Player {
  final int id;
  String name;
  final Color color;
  final IconData icon;
  int score;
  int wins;

  Player({
    required this.id,
    required this.name,
    required this.color,
    required this.icon,
    this.score = 0,
    this.wins = 0,
  });

  static const List<Color> defaultColors = [
    Color(0xFFE53935),
    Color(0xFF1E88E5),
    Color(0xFF43A047),
    Color(0xFFFB8C00),
    Color(0xFF8E24AA),
    Color(0xFF00ACC1),
    Color(0xFFEC4899),
    Color(0xFFEAB308),
    Color(0xFF14B8A6),
    Color(0xFF6366F1),
  ];

  static const List<IconData> defaultIcons = [
    Icons.rocket_launch_rounded,
    Icons.bolt_rounded,
    Icons.local_fire_department_rounded,
    Icons.star_rounded,
    Icons.diamond_rounded,
    Icons.pets_rounded,
    Icons.sports_esports_rounded,
    Icons.psychology_rounded,
    Icons.music_note_rounded,
    Icons.shield_rounded,
  ];

  static List<Player> createDefaultPlayers(int count) {
    final safeCount = count.clamp(2, 10);
    return List.generate(
      safeCount,
      (index) => Player(
        id: index,
        name: 'لاعب ${index + 1}',
        color: defaultColors[index % defaultColors.length],
        icon: defaultIcons[index % defaultIcons.length],
      ),
    );
  }
}
