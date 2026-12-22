import 'dart:math';
import 'package:flutter/material.dart';
import '../models/player.dart';
import '../widgets/common_widgets.dart';

enum _MafiaRole { mafia, doctor, detective, citizen }

enum _MafiaPhase {
  needMorePlayers,
  passReveal,
  showRole,
  nightPass,
  nightAction,
  morningReport,
  dayVote,
  voteResult,
  gameOver,
}

class MafiaGame extends StatefulWidget {
  final List<Player> players;
  final VoidCallback onScoresUpdated;

  const MafiaGame({
    super.key,
    required this.players,
    required this.onScoresUpdated,
  });

  @override
  State<MafiaGame> createState() => _MafiaGameState();
}

class _MafiaGameState extends State<MafiaGame> {
  final Random _random = Random();

  late Map<int, _MafiaRole> _roles;
  late Set<int> _aliveIds;

  _MafiaPhase _phase = _MafiaPhase.passReveal;
  int _revealIndex = 0;
  int _nightTurnPointer = 0;
  List<int> _nightActors = [];

  int? _mafiaTargetId;
  int? _doctorSaveId;
  int? _detectiveCheckedId;
  bool? _detectiveFoundMafia;
  int _dayCount = 1;
  String _morningMessage = '';
  String _voteMessage = '';
  bool _citizensWon = true;

  @override
  void initState() {
    super.initState();
    _initGame();
  }

  void _initGame() {
    if (widget.players.length < 4) {
      _phase = _MafiaPhase.needMorePlayers;
      return;
    }

    final count = widget.players.length;
    final mafiaCount = count >= 7 ? 2 : 1;
    final rolePool = <_MafiaRole>[
      ...List.filled(mafiaCount, _MafiaRole.mafia),
      _MafiaRole.doctor,
      _MafiaRole.detective,
    ];
    while (rolePool.length < count) {
      rolePool.add(_MafiaRole.citizen);
    }
    rolePool.shuffle(_random);

    _roles = {};
    _aliveIds = {};
    for (int i = 0; i < count; i++) {
      final p = widget.players[i];
      _roles[p.id] = rolePool[i];
      _aliveIds.add(p.id);
    }

    _revealIndex = 0;
    _dayCount = 1;
    _mafiaTargetId = null;
    _doctorSaveId = null;
    _detectiveCheckedId = null;
    _detectiveFoundMafia = null;
    _morningMessage = '';
    _voteMessage = '';
    _phase = _MafiaPhase.passReveal;
  }

  String _roleName(_MafiaRole role) {
    switch (role) {
      case _MafiaRole.mafia:
        return 'مافيا';
      case _MafiaRole.doctor:
        return 'طبيب';
      case _MafiaRole.detective:
        return 'محقق';
      case _MafiaRole.citizen:
        return 'مواطن';
    }
  }

  String _roleDesc(_MafiaRole role) {
    switch (role) {
      case _MafiaRole.mafia:
        return 'مهمتك: اختَر لاعبًا لإقصائه في الليل وحاول أن لا تنكشف في النهار!';
      case _MafiaRole.doctor:
        return 'مهمتك: اختَر لاعبًا واحدًا لحمايته في الليل من هجوم المافيا.';
      case _MafiaRole.detective:
        return 'مهمتك: افحص لاعبًا واحدًا كل ليلة لتعرف إن كان مافيا أم لا.';
      case _MafiaRole.citizen:
        return 'مهمتك: ركّز في النقاش وصوّت لإخراج المافيا خلال النهار.';
    }
  }

  Color _roleColor(_MafiaRole role) {
    switch (role) {
      case _MafiaRole.mafia:
        return const Color(0xFFEF4444);
      case _MafiaRole.doctor:
        return const Color(0xFF22C55E);
      case _MafiaRole.detective:
        return const Color(0xFF3B82F6);
      case _MafiaRole.citizen:
        return const Color(0xFFF59E0B);
    }
  }

  IconData _roleIcon(_MafiaRole role) {
    switch (role) {
      case _MafiaRole.mafia:
        return Icons.masks_rounded;
      case _MafiaRole.doctor:
        return Icons.medical_services_rounded;
      case _MafiaRole.detective:
        return Icons.search_rounded;
      case _MafiaRole.citizen:
        return Icons.person_rounded;
    }
  }

  Player _playerById(int id) => widget.players.firstWhere((p) => p.id == id);

  List<Player> get _alivePlayers =>
      widget.players.where((p) => _aliveIds.contains(p.id)).toList();

  void _startNight() {
    _mafiaTargetId = null;
    _doctorSaveId = null;
    _detectiveCheckedId = null;
    _detectiveFoundMafia = null;
    _nightActors = _alivePlayers
        .where((p) => _roles[p.id] != _MafiaRole.citizen)
        .map((p) => p.id)
        .toList();
    // Put only the first alive mafia to pick the target so team acts once per night
    bool mafiaAdded = false;
    final filtered = <int>[];
    for (final id in _nightActors) {
      if (_roles[id] == _MafiaRole.mafia) {
        if (!mafiaAdded) {
          filtered.add(id);
          mafiaAdded = true;
        }
      } else {
        filtered.add(id);
      }
    }
    _nightActors = filtered;
    _nightTurnPointer = 0;

    if (_nightActors.isEmpty) {
      _resolveNight();
    } else {
      setState(() => _phase = _MafiaPhase.nightPass);
    }
  }

  void _performNightAction(int targetId) {
    final actorId = _nightActors[_nightTurnPointer];
    final role = _roles[actorId]!;

    if (role == _MafiaRole.mafia) {
      _mafiaTargetId = targetId;
    } else if (role == _MafiaRole.doctor) {
      _doctorSaveId = targetId;
    } else if (role == _MafiaRole.detective) {
      _detectiveCheckedId = targetId;
      _detectiveFoundMafia = _roles[targetId] == _MafiaRole.mafia;
      setState(() {});
      return;
    }

    _advanceNightTurn();
  }

  void _advanceNightTurn() {
    _detectiveCheckedId = null;
    _detectiveFoundMafia = null;
    if (_nightTurnPointer + 1 < _nightActors.length) {
      setState(() {
        _nightTurnPointer++;
        _phase = _MafiaPhase.nightPass;
      });
    } else {
      _resolveNight();
    }
  }

  void _resolveNight() {
    if (_mafiaTargetId != null) {
      if (_mafiaTargetId == _doctorSaveId) {
        _morningMessage =
            'أشرقت الشمس بسلام! هاجمت المافيا الليلة لكن الطبيب أنقذ الضحية في اللحظة الأخيرة.';
      } else {
        final victim = _playerById(_mafiaTargetId!);
        _aliveIds.remove(victim.id);
        _morningMessage =
            'للأسف! تم إقصاء ${victim.name} الليلة على يد المافيا.';
      }
    } else {
      _morningMessage = 'مرّت الليلة بهدوء ولم يُقصَ أحد.';
    }

    if (_checkGameOver()) return;
    setState(() => _phase = _MafiaPhase.morningReport);
  }

  void _voteOut(int? targetId) {
    if (targetId == null) {
      _voteMessage = 'تجاوز اللاعبون التصويت في هذه الجولة ولم يُخرج أحد.';
    } else {
      final outPlayer = _playerById(targetId);
      final role = _roles[outPlayer.id]!;
      _aliveIds.remove(targetId);
      _voteMessage =
          'تم التصويت على إخراج ${outPlayer.name}. دوره كان: ${_roleName(role)}.';
    }

    if (_checkGameOver()) return;
    setState(() => _phase = _MafiaPhase.voteResult);
  }

  bool _checkGameOver() {
    final aliveMafia =
        _aliveIds.where((id) => _roles[id] == _MafiaRole.mafia).length;
    final aliveOthers = _aliveIds.length - aliveMafia;

    if (aliveMafia == 0) {
      _citizensWon = true;
      for (final p in widget.players) {
        if (_roles[p.id] != _MafiaRole.mafia) {
          p.score += 5;
          p.wins += 1;
        }
      }
      widget.onScoresUpdated();
      setState(() => _phase = _MafiaPhase.gameOver);
      return true;
    }

    if (aliveMafia >= aliveOthers) {
      _citizensWon = false;
      for (final p in widget.players) {
        if (_roles[p.id] == _MafiaRole.mafia) {
          p.score += 6;
          p.wins += 1;
        }
      }
      widget.onScoresUpdated();
      setState(() => _phase = _MafiaPhase.gameOver);
      return true;
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text('مافيا • اليوم $_dayCount')),
        body: SafeArea(child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    switch (_phase) {
      case _MafiaPhase.needMorePlayers:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.redAccent),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.groups_rounded, size: 60, color: Colors.redAccent),
                  const SizedBox(height: 12),
                  const Text(
                    'لعبة مافيا تحتاج 4 لاعبين على الأقل',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'ارجع للقائمة الرئيسية وزد عدد اللاعبين إلى 4 أو أكثر لتوزيع الأدوار.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('رجوع'),
                  ),
                ],
              ),
            ),
          ),
        );

      case _MafiaPhase.passReveal:
        final p = widget.players[_revealIndex];
        return PassDevicePrompt(
          player: p,
          instruction: 'خذ الجهاز سرًا لتشاهد دورك. لا تخلّ أحد يبصّ!',
          buttonText: 'اكشف دوري',
          onReady: () => setState(() => _phase = _MafiaPhase.showRole),
        );

      case _MafiaPhase.showRole:
        final p = widget.players[_revealIndex];
        final role = _roles[p.id]!;
        final color = _roleColor(role);
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: color, width: 2.5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PlayerBadge(player: p, highlighted: true),
                  const SizedBox(height: 20),
                  CircleAvatar(
                    radius: 44,
                    backgroundColor: color.withOpacity(0.22),
                    child: Icon(_roleIcon(role), size: 48, color: color),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'دورك: ${_roleName(role)}',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _roleDesc(role),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, color: Colors.white70, height: 1.5),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        if (_revealIndex + 1 < widget.players.length) {
                          setState(() {
                            _revealIndex++;
                            _phase = _MafiaPhase.passReveal;
                          });
                        } else {
                          _startNight();
                        }
                      },
                      icon: const Icon(Icons.visibility_off_rounded),
                      label: Text(
                        _revealIndex + 1 < widget.players.length
                            ? 'أخفِ الدور ومرّر التالي'
                            : 'ابدأ الليلة الأولى',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

      case _MafiaPhase.nightPass:
        final actor = _playerById(_nightActors[_nightTurnPointer]);
        return PassDevicePrompt(
          player: actor,
          instruction: 'حان وقت الليل! مرّر الجهاز إلى ${actor.name} لتنفيذ دوره بسرّية.',
          buttonText: 'ابدأ دوري الليلي',
          onReady: () => setState(() => _phase = _MafiaPhase.nightAction),
        );

      case _MafiaPhase.nightAction:
        final actor = _playerById(_nightActors[_nightTurnPointer]);
        final role = _roles[actor.id]!;
        final color = _roleColor(role);
        final targets = _alivePlayers.where((p) {
          if (role == _MafiaRole.doctor) return true;
          return p.id != actor.id;
        }).toList();

        if (role == _MafiaRole.detective && _detectiveCheckedId != null) {
          final checked = _playerById(_detectiveCheckedId!);
          final isMafia = _detectiveFoundMafia ?? false;
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceDark,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isMafia ? Colors.redAccent : Colors.greenAccent,
                    width: 2,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isMafia ? Icons.warning_rounded : Icons.verified_user_rounded,
                      size: 62,
                      color: isMafia ? Colors.redAccent : Colors.greenAccent,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isMafia
                          ? '${checked.name} هو مافيا!'
                          : '${checked.name} بريء (ليس مافيا)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: isMafia ? Colors.redAccent : Colors.greenAccent,
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.accentTeal,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _advanceNightTurn,
                        child: const Text('فهمت، أكمل'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final prompt = role == _MafiaRole.mafia
            ? 'اختر ضحية الليلة:'
            : role == _MafiaRole.doctor
                ? 'اختر لاعبًا لحمايته الليلة:'
                : 'اختر لاعبًا لفحص هويته:';

        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              PlayerBadge(
                player: actor,
                highlighted: true,
                trailingText: _roleName(role),
              ),
              const SizedBox(height: 16),
              Text(
                prompt,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: ListView.builder(
                  itemCount: targets.length,
                  itemBuilder: (context, i) {
                    final target = targets[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.surfaceDark,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: target.color.withOpacity(0.5)),
                          ),
                        ),
                        onPressed: () => _performNightAction(target.id),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: target.color,
                              child: Icon(target.icon, size: 18, color: Colors.white),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              target.name,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );

      case _MafiaPhase.morningReport:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: AppTheme.accentGold, width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wb_sunny_rounded, size: 64, color: AppTheme.accentGold),
                  const SizedBox(height: 12),
                  const Text(
                    'تقرير الصباح',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _morningMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, color: Colors.white70, height: 1.5),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'المتبقون على قيد الحياة: ${_alivePlayers.length}',
                    style: const TextStyle(color: AppTheme.accentTeal, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentGold,
                        foregroundColor: Colors.black,
                      ),
                      onPressed: () => setState(() => _phase = _MafiaPhase.dayVote),
                      icon: const Icon(Icons.how_to_vote_rounded),
                      label: const Text('انتقل للتصويت'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

      case _MafiaPhase.dayVote:
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Icon(Icons.how_to_vote_rounded, size: 46, color: AppTheme.accentGold),
              const SizedBox(height: 8),
              const Text(
                'وقت النقاش والتصويت',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                'ناقشوا معًا ثم اختاروا اللاعب الذي اتفقتم على إخراجه:',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  itemCount: _alivePlayers.length,
                  itemBuilder: (context, i) {
                    final target = _alivePlayers[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.surfaceDark,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: const BorderSide(color: Colors.white12),
                          ),
                        ),
                        onPressed: () => _voteOut(target.id),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: target.color,
                              child: Icon(target.icon, size: 18, color: Colors.white),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              target.name,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const Spacer(),
                            const Text(
                              'إقصاء',
                              style: TextStyle(color: Colors.redAccent),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    side: const BorderSide(color: Colors.white24),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => _voteOut(null),
                  child: const Text('تخطي التصويت هذه الجولة'),
                ),
              ),
            ],
          ),
        );

      case _MafiaPhase.voteResult:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.accentTeal, width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.nights_stay_rounded, size: 60, color: AppTheme.accentTeal),
                  const SizedBox(height: 12),
                  const Text(
                    'نتيجة التصويت',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _voteMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, color: Colors.white70, height: 1.5),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentTeal,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        setState(() => _dayCount++);
                        _startNight();
                      },
                      icon: const Icon(Icons.bedtime_rounded),
                      label: const Text('ابدأ الليلة التالية'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

      case _MafiaPhase.gameOver:
        return SingleChildScrollView(
          child: RoundResultCard(
            title: _citizensWon ? 'فاز المواطنون!' : 'فازت المافيا!',
            subtitle: _citizensWon
                ? 'تم كشف وإخراج جميع المافيا (+5 نقاط لفريق المواطنين)'
                : 'سيطرت المافيا على المدينة (+6 نقاط لفريق المافيا)',
            winner: null,
            details: widget.players.map((p) {
              final role = _roles[p.id]!;
              final color = _roleColor(role);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 13,
                      backgroundColor: p.color,
                      child: Icon(p.icon, size: 14, color: Colors.white),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        p.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Text(
                      _roleName(role),
                      style: TextStyle(color: color, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              );
            }).toList(),
            onPlayAgain: () => setState(_initGame),
            onExit: () => Navigator.pop(context),
          ),
        );
    }
  }
}
