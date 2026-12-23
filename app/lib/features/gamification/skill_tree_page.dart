import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/tecla_theme.dart';
import '../../core/theme/tecla_widgets.dart';
import '../auth/auth_controller.dart';
import '../auth/auth_page.dart';
import '../onboarding/beginner_guide_dialog.dart';
import '../sync/sync_manager.dart';
import 'curriculum/initial_curriculum.dart';
import 'engine/gamification_controller.dart';
import 'models/gamification_models.dart';

class SkillTreePage extends StatefulWidget {
  const SkillTreePage({
    super.key,
    required this.controller,
    required this.onStartNode,
    this.syncManager,
    this.authController,
    this.bottomPadding = 32,
  });

  final GamificationController controller;
  final void Function(SkillNode node) onStartNode;
  final OfflineSyncManager? syncManager;
  final AuthController? authController;
  final double bottomPadding;

  @override
  State<SkillTreePage> createState() => _SkillTreePageState();
}

class _SkillTreePageState extends State<SkillTreePage> {
  final Map<TrackId, bool> _expandedOverrides = {};
  bool _missionsExpanded = false;

  SkillNode _pickNextNode() {
    for (final node in widget.controller.skillTree) {
      if (widget.controller.statusForNode(node.id) ==
          SkillNodeStatus.available) {
        return node;
      }
    }
    return widget.controller.skillTree.last;
  }

  bool _isTrackExpanded(TrackId track, bool isCompleted) {
    final override = _expandedOverrides[track];
    if (override != null) return override;
    return !isCompleted;
  }

  String _streakLabel(int days) => days == 1 ? '1 dia' : '$days dias';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = widget.controller;

    return TeclaAmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          titleSpacing: 16,
          toolbarHeight: 62,
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TeclaIconBadge(
                icon: Icons.piano,
                color: TeclaColors.cyan,
                size: 36,
                iconSize: 19,
                useGradient: true,
              ),
              SizedBox(width: 10),
              Text(
                'TeclaViva',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 21,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          actions: [
            if (widget.authController != null)
              ListenableBuilder(
                listenable: widget.authController!,
                builder: (context, _) {
                  final loggedIn = widget.authController!.isAuthenticated;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: IconButton(
                      tooltip: loggedIn ? 'Conta' : 'Entrar',
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).push(
                          TeclaPageRoute<void>(
                            builder: (_) => AuthPage(
                              authController: widget.authController!,
                              syncManager: widget.syncManager,
                            ),
                          ),
                        );
                      },
                      style: IconButton.styleFrom(
                        backgroundColor: loggedIn
                            ? TeclaColors.emerald.withValues(alpha: 0.14)
                            : Colors.white.withValues(alpha: 0.06),
                        side: BorderSide(
                          color: loggedIn
                              ? TeclaColors.emerald.withValues(alpha: 0.45)
                              : TeclaColors.borderSubtle,
                        ),
                        foregroundColor: loggedIn
                            ? TeclaColors.emerald
                            : TeclaColors.textPrimary,
                      ),
                      icon: Icon(
                        loggedIn
                            ? Icons.person_rounded
                            : Icons.person_outline_rounded,
                        size: 20,
                      ),
                    ),
                  );
                },
              ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IconButton(
                tooltip: 'Guia Rápido',
                onPressed: () {
                  HapticFeedback.selectionClick();
                  showBeginnerGuideDialog(context);
                },
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.06),
                  side: const BorderSide(color: TeclaColors.borderSubtle),
                  foregroundColor: TeclaColors.textPrimary,
                ),
                icon: const Icon(Icons.help_outline_rounded, size: 20),
              ),
            ),
          ],
        ),
        body: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final nextNode = _pickNextNode();
            final completedMissions =
                controller.missions.where((m) => m.isCompleted).length;
            final totalMissions = controller.missions.length;
            final totalLessons = controller.skillTree.length;
            final completedLessons = controller.skillTree
                .where((n) =>
                    controller.statusForNode(n.id) == SkillNodeStatus.completed)
                .length;
            final levelPct = (controller.levelProgress * 100).round();

            return SafeArea(
              top: false,
              bottom: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final sidePadding = constraints.maxWidth > 792
                      ? (constraints.maxWidth - 760) / 2
                      : 16.0;
                  return ListView(
                    padding: EdgeInsets.fromLTRB(
                      sidePadding,
                      6,
                      sidePadding,
                      widget.bottomPadding,
                    ),
                    children: [
                // 1. Player Progression Header with animated circular level ring.
                TeclaEntrance(
                  index: 0,
                  child: TeclaGlassCard(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isCompact = constraints.maxWidth < 330;
                            final badges = Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              alignment: isCompact
                                  ? WrapAlignment.start
                                  : WrapAlignment.end,
                              children: [
                                _MetricBadge(
                                  icon: Icons.local_fire_department_rounded,
                                  iconColor: TeclaColors.amber,
                                  label: _streakLabel(
                                    controller.currentStreakDays,
                                  ),
                                ),
                                _MetricBadge(
                                  icon: Icons.calendar_today_rounded,
                                  iconColor: TeclaColors.cyan,
                                  label:
                                      '${controller.practicedDateKeys.length}/${controller.weeklyGoalDays} sem.',
                                ),
                              ],
                            );

                            final headerIdentity = Row(
                              children: [
                                _LevelProgressRing(
                                  level: controller.level,
                                  progress: controller.levelProgress,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Nível ${controller.level}',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        '${controller.totalXp} XP',
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: TeclaColors.cyan,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures:
                                              TeclaColors.tabularNumbers,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!isCompact) ...[
                                  const SizedBox(width: 8),
                                  badges,
                                ],
                              ],
                            );

                            if (!isCompact) return headerIdentity;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                headerIdentity,
                                const SizedBox(height: 10),
                                badges,
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        TeclaAnimatedProgressBar(
                          value: controller.levelProgress,
                          height: 7,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${controller.xpIntoCurrentLevel} / ${controller.xpRequiredForNextLevel} XP para o Nível ${controller.level + 1}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: TeclaColors.textSecondary,
                                  fontFeatures: TeclaColors.tabularNumbers,
                                ),
                              ),
                            ),
                            Text(
                              '$levelPct%',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: TeclaColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontFeatures: TeclaColors.tabularNumbers,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 2. Hero "Continuar praticando" card.
                TeclaEntrance(
                  index: 1,
                  child: _NextLessonHeroCard(
                    node: nextNode,
                    onStart: () => widget.onStartNode(nextNode),
                  ),
                ),
                const SizedBox(height: 14),

                // 3. Smooth Collapsible Missões Curtas card.
                TeclaEntrance(
                  index: 2,
                  child: _MissionsCard(
                    missions: controller.missions,
                    completedCount: completedMissions,
                    totalCount: totalMissions,
                    expanded: _missionsExpanded,
                    onToggle: () {
                      HapticFeedback.selectionClick();
                      setState(() => _missionsExpanded = !_missionsExpanded);
                    },
                  ),
                ),
                const SizedBox(height: 22),

                // 4. Visual Skill Tree section header.
                TeclaEntrance(
                  index: 3,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Árvore de Habilidades',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: TeclaColors.borderSubtle),
                        ),
                        child: Text(
                          '$completedLessons/$totalLessons concluídas',
                          style: const TextStyle(
                            color: TeclaColors.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            fontFeatures: TeclaColors.tabularNumbers,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                for (final track in TrackId.values) ...[
                  _buildTrackSection(context, track),
                  const SizedBox(height: 14),
                ],
              ],
            );
          },
        ),
      );
          },
        ),
      ),
    );
  }

  IconData _iconForTrack(TrackId track) => switch (track) {
        TrackId.postureAndNotes => Icons.piano,
        TrackId.rightHand => Icons.pan_tool_alt_rounded,
        TrackId.leftHand => Icons.music_note_rounded,
      };

  Widget _buildTrackSection(BuildContext context, TrackId track) {
    final theme = Theme.of(context);
    final controller = widget.controller;
    final nodes = controller.nodesForTrack(track);
    final unlocked = controller.isTrackUnlocked(track);
    final completedCount = nodes
        .where((n) => controller.statusForNode(n.id) == SkillNodeStatus.completed)
        .length;
    final isTrackCompleted = nodes.isNotEmpty && completedCount == nodes.length;
    final isExpanded = _isTrackExpanded(track, isTrackCompleted);
    final progress = nodes.isEmpty ? 0.0 : completedCount / nodes.length;

    final statusLabel = isTrackCompleted
        ? 'Concluída'
        : (unlocked ? 'Ativa' : 'Bloqueada');
    final statusColor = isTrackCompleted
        ? TeclaColors.emerald
        : (unlocked ? track.accentColor : TeclaColors.textMuted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TeclaGlassCard(
          borderRadius: 16,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          accentColor: unlocked ? track.accentColor : null,
          onTap: () {
            setState(() {
              _expandedOverrides[track] = !isExpanded;
            });
          },
          child: Row(
            children: [
              Container(
                width: 4,
                height: 40,
                decoration: BoxDecoration(
                  gradient: unlocked
                      ? LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color.lerp(track.accentColor, Colors.white, 0.25)!,
                            track.accentColor,
                          ],
                        )
                      : null,
                  color: unlocked ? null : Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: unlocked
                      ? [
                          BoxShadow(
                            color: track.accentColor.withValues(alpha: 0.5),
                            blurRadius: 8,
                          ),
                        ]
                      : null,
                ),
              ),
              const SizedBox(width: 10),
              TeclaIconBadge(
                icon: _iconForTrack(track),
                color: unlocked ? track.accentColor : TeclaColors.textMuted,
                size: 36,
                iconSize: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            track.titlePt,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: unlocked
                                  ? TeclaColors.textPrimary
                                  : TeclaColors.textSecondary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          '$completedCount/${nodes.length}',
                          style: const TextStyle(
                            color: TeclaColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFeatures: TeclaColors.tabularNumbers,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      track.subtitlePt,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: TeclaColors.textSecondary,
                        fontSize: 11.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    TeclaAnimatedProgressBar(
                      value: progress,
                      height: 4,
                      gradient: LinearGradient(
                        colors: [
                          Color.lerp(statusColor, Colors.white, 0.2)!,
                          statusColor,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: TeclaColors.textSecondary,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: isExpanded
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    children: [
                      for (var i = 0; i < nodes.length; i++)
                        _TimelineSkillNodeRow(
                          node: nodes[i],
                          status: controller.statusForNode(nodes[i].id),
                          record: controller.completions[nodes[i].id],
                          isFirst: i == 0,
                          isLast: i == nodes.length - 1,
                          topConnectorCompleted: i > 0 &&
                              controller.statusForNode(nodes[i - 1].id) ==
                                  SkillNodeStatus.completed,
                          bottomConnectorCompleted:
                              controller.statusForNode(nodes[i].id) ==
                                  SkillNodeStatus.completed,
                          onTap: () {
                            final status =
                                controller.statusForNode(nodes[i].id);
                            if (status == SkillNodeStatus.locked) {
                              HapticFeedback.lightImpact();
                              final missingNames = nodes[i]
                                  .prerequisiteIds
                                  .map((id) =>
                                      findSkillNodeById(id)?.title ?? id)
                                  .join(', ');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Conclua antes: $missingNames'),
                                ),
                              );
                              return;
                            }
                            HapticFeedback.selectionClick();
                            widget.onStartNode(nodes[i]);
                          },
                        ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _LevelProgressRing extends StatelessWidget {
  const _LevelProgressRing({
    required this.level,
    required this.progress,
  });

  final int level;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: progress.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 560),
        curve: Curves.easeOutCubic,
        builder: (context, animatedProgress, child) {
          return CustomPaint(
            painter: _RingPainter(progress: animatedProgress),
            child: child,
          );
        },
        child: Center(
          child: Text(
            '$level',
            style: const TextStyle(
              color: TeclaColors.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 17,
              fontFeatures: TeclaColors.tabularNumbers,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 3.5;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Subtle inner disk.
    canvas.drawCircle(
      center,
      radius - 2,
      Paint()..color = TeclaColors.surfaceHigh.withValues(alpha: 0.7),
    );

    // Background track.
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.10)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8,
    );

    if (progress <= 0.005) return;

    final sweep = math.pi * 2 * progress.clamp(0.0, 1.0);
    final gradient = SweepGradient(
      startAngle: -math.pi / 2,
      endAngle: -math.pi / 2 + math.pi * 2,
      colors: const [
        TeclaColors.cyan,
        TeclaColors.indigo,
        TeclaColors.violet,
        TeclaColors.cyan,
      ],
    ).createShader(rect);

    // Soft glow.
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = TeclaColors.cyan.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 7.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Main progress arc.
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..shader = gradient
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3.8,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _MetricBadge extends StatelessWidget {
  const _MetricBadge({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: iconColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: iconColor.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: TeclaColors.textPrimary,
              fontFeatures: TeclaColors.tabularNumbers,
            ),
          ),
        ],
      ),
    );
  }
}

class _NextLessonHeroCard extends StatelessWidget {
  const _NextLessonHeroCard({
    required this.node,
    required this.onStart,
  });

  final SkillNode node;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = node.isBoss ? TeclaColors.gold : node.track.accentColor;
    final buttonGradient =
        node.isBoss ? TeclaColors.bossGradient : TeclaColors.primaryGradient;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(TeclaColors.surfaceHigh, accent, 0.28)!,
            const Color(0xFF0E1B33),
            TeclaColors.bgElevated,
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.48), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.18),
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Subtle decorative piano keys watermark on top right.
          Positioned(
            top: -4,
            right: -6,
            width: 148,
            height: 86,
            child: IgnorePointer(
              child: CustomPaint(
                painter: _PianoWatermarkPainter(accent: accent),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                        border:
                            Border.all(color: accent.withValues(alpha: 0.42)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            node.isBoss
                                ? Icons.emoji_events_rounded
                                : Icons.play_arrow_rounded,
                            size: 13,
                            color: accent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            node.isBoss ? 'DESAFIO CHEFÃO' : 'PRÓXIMA LIÇÃO',
                            style: TextStyle(
                              color: accent,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        node.track.titlePt,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: TeclaColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.30),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                      child: Text(
                        '+${node.baseXp} XP',
                        style: const TextStyle(
                          color: TeclaColors.emerald,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          fontFeatures: TeclaColors.tabularNumbers,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  node.title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    fontSize: 19,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  node.description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: TeclaColors.textSecondary,
                    height: 1.38,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),
                TeclaGradientButton(
                  label: 'Continuar praticando',
                  icon: Icons.play_arrow_rounded,
                  gradient: buttonGradient,
                  shadowColor: accent,
                  onPressed: onStart,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PianoWatermarkPainter extends CustomPainter {
  _PianoWatermarkPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    const keyCount = 7;
    final keyW = size.width / keyCount;
    final whitePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = accent.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    final blackPaint = Paint()
      ..color = accent.withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;

    canvas.save();
    canvas.rotate(0.14);
    for (var i = 0; i < keyCount; i++) {
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(i * keyW + 1, 0, keyW - 2, size.height),
        bottomLeft: const Radius.circular(4),
        bottomRight: const Radius.circular(4),
      );
      canvas.drawRRect(rect, whitePaint);
      canvas.drawRRect(rect, strokePaint);
    }
    const blackIndices = [0, 1, 3, 4, 5];
    for (final i in blackIndices) {
      final bx = (i + 1) * keyW - keyW * 0.28;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(bx, 0, keyW * 0.56, size.height * 0.58),
          bottomLeft: const Radius.circular(3),
          bottomRight: const Radius.circular(3),
        ),
        blackPaint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PianoWatermarkPainter oldDelegate) =>
      oldDelegate.accent != accent;
}

class _MissionsCard extends StatelessWidget {
  const _MissionsCard({
    required this.missions,
    required this.completedCount,
    required this.totalCount,
    required this.expanded,
    required this.onToggle,
  });

  final List<Mission> missions;
  final int completedCount;
  final int totalCount;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final allDone = totalCount > 0 && completedCount == totalCount;
    final accent = allDone ? TeclaColors.emerald : TeclaColors.cyan;
    final progress = totalCount == 0 ? 0.0 : completedCount / totalCount;

    return TeclaGlassCard(
      padding: EdgeInsets.zero,
      accentColor: allDone ? TeclaColors.emerald : null,
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onToggle,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
                child: Row(
                  children: [
                    TeclaIconBadge(
                      icon: allDone
                          ? Icons.check_circle_rounded
                          : Icons.flag_rounded,
                      color: accent,
                      size: 38,
                      iconSize: 19,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Missões Curtas',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              Text(
                                '$completedCount/$totalCount concluídas',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: TeclaColors.textSecondary,
                                  fontFeatures: TeclaColors.tabularNumbers,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TeclaAnimatedProgressBar(
                            value: progress,
                            height: 5.5,
                            gradient: allDone
                                ? TeclaColors.emeraldGradient
                                : TeclaColors.primaryGradient,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: TeclaColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: expanded
                ? AnimatedOpacity(
                    duration: const Duration(milliseconds: 220),
                    opacity: expanded ? 1.0 : 0.0,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      child: Column(
                        children: [
                          const Divider(height: 1),
                          for (final mission in missions) ...[
                            const SizedBox(height: 11),
                            _MissionRow(mission: mission),
                          ],
                        ],
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _MissionRow extends StatelessWidget {
  const _MissionRow({required this.mission});

  final Mission mission;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = mission.isCompleted;
    final ratio =
        mission.target == 0 ? 0.0 : (mission.progress / mission.target);
    final color = done ? TeclaColors.emerald : TeclaColors.cyan;

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: done
            ? TeclaColors.emerald.withValues(alpha: 0.07)
            : Colors.white.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: done
              ? TeclaColors.emerald.withValues(alpha: 0.25)
              : TeclaColors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                done
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: done ? TeclaColors.emerald : TeclaColors.textMuted,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  mission.title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '+${mission.xpReward} XP',
                  style: TextStyle(
                    color: color,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    fontFeatures: TeclaColors.tabularNumbers,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const SizedBox(width: 26),
              Expanded(
                child: TeclaAnimatedProgressBar(
                  value: ratio,
                  height: 4.5,
                  gradient: done
                      ? TeclaColors.emeraldGradient
                      : TeclaColors.primaryGradient,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${mission.progress}/${mission.target}',
                style: const TextStyle(
                  color: TeclaColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  fontFeatures: TeclaColors.tabularNumbers,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimelineSkillNodeRow extends StatelessWidget {
  const _TimelineSkillNodeRow({
    required this.node,
    required this.status,
    required this.record,
    required this.isFirst,
    required this.isLast,
    required this.topConnectorCompleted,
    required this.bottomConnectorCompleted,
    required this.onTap,
  });

  final SkillNode node;
  final SkillNodeStatus status;
  final LessonCompletionRecord? record;
  final bool isFirst;
  final bool isLast;
  final bool topConnectorCompleted;
  final bool bottomConnectorCompleted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLocked = status == SkillNodeStatus.locked;
    final isCompleted = status == SkillNodeStatus.completed;
    final isAvailable = status == SkillNodeStatus.available;
    final isBoss = node.isBoss;

    final badgeColor = switch (status) {
      SkillNodeStatus.completed => TeclaColors.emerald,
      SkillNodeStatus.locked => Colors.white24,
      SkillNodeStatus.available =>
        isBoss ? TeclaColors.gold : node.track.accentColor,
    };
    final badgeIcon = switch (status) {
      SkillNodeStatus.completed => Icons.check_rounded,
      SkillNodeStatus.locked => Icons.lock_outline_rounded,
      SkillNodeStatus.available =>
        isBoss ? Icons.emoji_events_rounded : Icons.play_arrow_rounded,
    };

    final borderColor = isBoss
        ? TeclaColors.gold.withValues(alpha: isLocked ? 0.25 : 0.62)
        : (isCompleted
            ? TeclaColors.emerald.withValues(alpha: 0.35)
            : (isAvailable
                ? node.track.accentColor.withValues(alpha: 0.40)
                : TeclaColors.borderSubtle));

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left timeline rail + status node.
          SizedBox(
            width: 36,
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: 2.5,
                    decoration: BoxDecoration(
                      color: isFirst
                          ? Colors.transparent
                          : (topConnectorCompleted
                              ? TeclaColors.emerald
                              : Colors.white.withValues(alpha: 0.12)),
                      boxShadow: (!isFirst && topConnectorCompleted)
                          ? [
                              BoxShadow(
                                color:
                                    TeclaColors.emerald.withValues(alpha: 0.45),
                                blurRadius: 6,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: badgeColor.withValues(alpha: isLocked ? 0.10 : 0.22),
                    border: Border.all(
                      color: badgeColor,
                      width: isAvailable ? 2.2 : 1.7,
                    ),
                    boxShadow: isAvailable
                        ? [
                            BoxShadow(
                              color: badgeColor.withValues(alpha: 0.42),
                              blurRadius: 12,
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    badgeIcon,
                    size: 16,
                    color: isLocked ? Colors.white38 : badgeColor,
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2.5,
                    decoration: BoxDecoration(
                      color: isLast
                          ? Colors.transparent
                          : (bottomConnectorCompleted
                              ? TeclaColors.emerald
                              : Colors.white.withValues(alpha: 0.12)),
                      boxShadow: (!isLast && bottomConnectorCompleted)
                          ? [
                              BoxShadow(
                                color:
                                    TeclaColors.emerald.withValues(alpha: 0.45),
                                blurRadius: 6,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Right lesson card.
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TeclaPressScale(
                enabled: !isLocked,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: isLocked
                        ? const LinearGradient(
                            colors: [
                              Color(0xFF0A101D),
                              Color(0xFF080D18),
                            ],
                          )
                        : LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: isBoss
                                ? [
                                    Color.lerp(TeclaColors.surfaceHigh,
                                        TeclaColors.gold, 0.12)!,
                                    TeclaColors.bgElevated,
                                  ]
                                : isAvailable
                                    ? [
                                        Color.lerp(TeclaColors.surfaceHigh,
                                            node.track.accentColor, 0.12)!,
                                        TeclaColors.bgElevated,
                                      ]
                                    : [
                                        TeclaColors.surface,
                                        TeclaColors.bgElevated,
                                      ],
                          ),
                    border: Border.all(color: borderColor),
                    boxShadow: isAvailable
                        ? [
                            BoxShadow(
                              color: badgeColor.withValues(alpha: 0.12),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: onTap,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (isBoss)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 5),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: TeclaColors.gold
                                              .withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.emoji_events_rounded,
                                              size: 12,
                                              color: isLocked
                                                  ? TeclaColors.gold
                                                      .withValues(alpha: 0.55)
                                                  : TeclaColors.gold,
                                            ),
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                'CHEFÃO • Mín. 80%',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: isLocked
                                                      ? TeclaColors.gold
                                                          .withValues(
                                                              alpha: 0.55)
                                                      : TeclaColors.gold,
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: 0.4,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  Text(
                                    node.title,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: isLocked
                                          ? TeclaColors.textMuted
                                          : TeclaColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    record != null
                                        ? 'Melhor precisão: ${record!.bestAccuracy.round()}%'
                                        : node.description,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: isLocked
                                          ? Colors.white30
                                          : TeclaColors.textSecondary,
                                      fontSize: 12,
                                      fontFeatures: TeclaColors.tabularNumbers,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isCompleted
                                        ? TeclaColors.emerald
                                            .withValues(alpha: 0.14)
                                        : Colors.white.withValues(alpha: 0.06),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '+${node.baseXp} XP',
                                    style: TextStyle(
                                      color: isCompleted
                                          ? TeclaColors.emerald
                                          : (isLocked
                                              ? TeclaColors.textMuted
                                              : TeclaColors.textPrimary),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: TeclaColors.tabularNumbers,
                                    ),
                                  ),
                                ),
                                if (!isLocked) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    isCompleted ? 'Rejogar' : 'Tocar',
                                    style: TextStyle(
                                      color: isAvailable
                                          ? badgeColor
                                          : TeclaColors.textSecondary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
