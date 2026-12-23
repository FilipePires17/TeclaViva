import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/tecla_theme.dart';
import '../../core/theme/tecla_widgets.dart';

Future<void> showBeginnerGuideDialog(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fechar guia rápido',
    barrierColor: Colors.black.withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, animation, secondaryAnimation) {
      return const _BeginnerGuideDialog();
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 8 * curved.value,
          sigmaY: 8 * curved.value,
        ),
        child: FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(curved),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
              child: child,
            ),
          ),
        ),
      );
    },
  );
}

class _BeginnerGuideDialog extends StatelessWidget {
  const _BeginnerGuideDialog();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final media = MediaQuery.of(context);
    final isLandscape =
        media.orientation == Orientation.landscape || media.size.height < 500;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isLandscape ? 24 : 18,
          vertical: isLandscape ? 12 : 20,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isLandscape ? 560 : 420),
          child: Material(
            color: Colors.transparent,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF15223D),
                    TeclaColors.bgElevated,
                  ],
                ),
                border: Border.all(
                  color: TeclaColors.cyan.withValues(alpha: 0.28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: TeclaColors.cyan.withValues(alpha: 0.14),
                    blurRadius: 36,
                    offset: const Offset(0, 14),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.55),
                    blurRadius: 28,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const TeclaIconBadge(
                          icon: Icons.piano,
                          color: TeclaColors.cyan,
                          size: 40,
                          iconSize: 20,
                          useGradient: true,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Guia Rápido — TeclaViva Beta',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                  height: 1.18,
                                ),
                              ),
                              const SizedBox(height: 1),
                              const Text(
                                'Comece em menos de 1 minuto',
                                style: TextStyle(
                                  color: TeclaColors.textSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Fechar',
                          onPressed: () => Navigator.of(context).pop(),
                          visualDensity: VisualDensity.compact,
                          style: IconButton.styleFrom(
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.06),
                            foregroundColor: TeclaColors.textSecondary,
                          ),
                          icon: const Icon(Icons.close, size: 18),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const _GuideItem(
                      icon: Icons.piano,
                      accent: TeclaColors.cyan,
                      title: '1. Escolha como tocar',
                      body:
                          'Use o teclado virtual na tela, conecte um cabo/Bluetooth MIDI para máxima precisão ou ative o microfone.',
                    ),
                    const SizedBox(height: 8),
                    const _GuideItem(
                      icon: Icons.hourglass_bottom_rounded,
                      accent: TeclaColors.amber,
                      title: '2. Modo Espera e velocidade',
                      body:
                          'Comece com o Modo Espera ativado e velocidade entre 50% e 75%. Quando estiver confortável, toque no tempo real.',
                    ),
                    const SizedBox(height: 8),
                    const _GuideItem(
                      icon: Icons.local_fire_department_rounded,
                      accent: TeclaColors.rose,
                      title: '3. Hábito diário e Chefões',
                      body:
                          'Pratique de 5 a 15 minutos por dia para manter sua sequência. Vença o Chefão (≥80%) para liberar as próximas trilhas.',
                    ),
                    const SizedBox(height: 16),
                    TeclaGradientButton(
                      label: 'Entendi',
                      icon: Icons.check_rounded,
                      height: 46,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GuideItem extends StatelessWidget {
  const _GuideItem({
    required this.icon,
    required this.accent,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent.withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TeclaIconBadge(
            icon: icon,
            color: accent,
            size: 32,
            iconSize: 16,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: TeclaColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: TeclaColors.textSecondary,
                    fontSize: 11.5,
                    height: 1.32,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
