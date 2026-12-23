import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tecla_theme.dart';

/// Smooth slide + fade + subtle scale route transition for pushed pages.
class TeclaPageRoute<T> extends PageRouteBuilder<T> {
  TeclaPageRoute({
    required WidgetBuilder builder,
    super.settings,
  }) : super(
          transitionDuration: const Duration(milliseconds: 300),
          reverseTransitionDuration: const Duration(milliseconds: 240),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            final fade = CurvedAnimation(
              parent: animation,
              curve: const Interval(0.0, 0.85, curve: Curves.easeOut),
            );
            return FadeTransition(
              opacity: fade,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.06, 0.0),
                  end: Offset.zero,
                ).animate(curved),
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.985, end: 1.0).animate(curved),
                  child: child,
                ),
              ),
            );
          },
        );
}

/// Ambient deep-obsidian backdrop with a soft radial top glow.
class TeclaAmbientBackground extends StatelessWidget {
  const TeclaAmbientBackground({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: TeclaColors.ambientBgDecoration,
      child: child,
    );
  }
}

/// Elevated glass-like surface card with subtle vertical gradient and crisp border.
class TeclaGlassCard extends StatelessWidget {
  const TeclaGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 20,
    this.accentColor,
    this.gradient,
    this.onTap,
    this.enableGlow = false,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? accentColor;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final bool enableGlow;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final effectiveBorderColor = accentColor != null
        ? accentColor!.withValues(alpha: 0.42)
        : TeclaColors.borderSubtle;

    final decoration = BoxDecoration(
      borderRadius: radius,
      gradient: gradient ??
          LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: accentColor != null
                ? [
                    Color.lerp(TeclaColors.surface, accentColor, 0.10)!,
                    TeclaColors.bgElevated.withValues(alpha: 0.96),
                  ]
                : [
                    TeclaColors.surface.withValues(alpha: 0.95),
                    TeclaColors.bgElevated.withValues(alpha: 0.95),
                  ],
          ),
      border: Border.all(color: effectiveBorderColor),
      boxShadow: [
        if (enableGlow && accentColor != null)
          BoxShadow(
            color: accentColor!.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.28),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    );

    final content = Padding(padding: padding, child: child);

    return Container(
      clipBehavior: clipBehavior,
      decoration: decoration,
      child: onTap == null
          ? content
          : Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: radius,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
                splashColor: (accentColor ?? TeclaColors.cyan)
                    .withValues(alpha: 0.14),
                highlightColor: (accentColor ?? TeclaColors.cyan)
                    .withValues(alpha: 0.08),
                child: content,
              ),
            ),
    );
  }
}

/// Subtle tactile press-scale wrapper for interactive cards and buttons.
class TeclaPressScale extends StatefulWidget {
  const TeclaPressScale({
    super.key,
    required this.child,
    this.scale = 0.97,
    this.enabled = true,
  });

  final Widget child;
  final double scale;
  final bool enabled;

  @override
  State<TeclaPressScale> createState() => _TeclaPressScaleState();
}

class _TeclaPressScaleState extends State<TeclaPressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Finite entrance animation (fade + slight vertical slide) with optional stagger.
class TeclaEntrance extends StatelessWidget {
  const TeclaEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.offsetY = 12.0,
    this.duration = const Duration(milliseconds: 360),
  });

  final Widget child;
  final int index;
  final double offsetY;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final start = (index * 0.11).clamp(0.0, 0.45);
    final totalMs = duration.inMilliseconds + (index * 45).clamp(0, 140);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: totalMs),
      curve: Interval(start, 1.0, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, value, child) {
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1.0 - value) * offsetY),
            child: child,
          ),
        );
      },
    );
  }
}

/// Luminous primary gradient button with tactile press feedback.
class TeclaGradientButton extends StatelessWidget {
  const TeclaGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.gradient = TeclaColors.primaryGradient,
    this.foregroundColor = const Color(0xFF04111E),
    this.shadowColor,
    this.height = 48,
    this.borderRadius = 15,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Gradient gradient;
  final Color foregroundColor;
  final Color? shadowColor;
  final double height;
  final double borderRadius;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null;
    final radius = BorderRadius.circular(borderRadius);
    final effectiveGlow = shadowColor ??
        (gradient is LinearGradient
            ? (gradient as LinearGradient).colors.first
            : TeclaColors.cyan);

    final button = TeclaPressScale(
      enabled: isEnabled,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: isEnabled ? 1.0 : 0.48,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: isEnabled
                ? gradient
                : LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.14),
                      Colors.white.withValues(alpha: 0.08),
                    ],
                  ),
            border: Border.all(
              color: isEnabled
                  ? Colors.white.withValues(alpha: 0.28)
                  : Colors.white.withValues(alpha: 0.08),
              width: 0.8,
            ),
            boxShadow: isEnabled
                ? [
                    BoxShadow(
                      color: effectiveGlow.withValues(alpha: 0.30),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: radius,
              onTap: isEnabled
                  ? () {
                      HapticFeedback.lightImpact();
                      onPressed!();
                    }
                  : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(
                        icon,
                        size: 20,
                        color: isEnabled
                            ? foregroundColor
                            : TeclaColors.textSecondary,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isEnabled
                              ? foregroundColor
                              : TeclaColors.textSecondary,
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Animated capsule progress bar with gradient fill and subtle tip glow.
class TeclaAnimatedProgressBar extends StatelessWidget {
  const TeclaAnimatedProgressBar({
    super.key,
    required this.value,
    this.height = 8,
    this.gradient = TeclaColors.primaryGradient,
    this.trackColor,
    this.duration = const Duration(milliseconds: 520),
  });

  final double value;
  final double height;
  final Gradient gradient;
  final Color? trackColor;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final target = value.clamp(0.0, 1.0);
    final glowColor = gradient is LinearGradient
        ? (gradient as LinearGradient).colors.first
        : TeclaColors.cyan;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: target),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) {
        return Container(
          height: height,
          decoration: BoxDecoration(
            color: trackColor ?? Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(height),
          ),
          clipBehavior: Clip.antiAlias,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: animatedValue,
              heightFactor: 1.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: gradient,
                  borderRadius: BorderRadius.circular(height),
                  boxShadow: animatedValue > 0.02
                      ? [
                          BoxShadow(
                            color: glowColor.withValues(alpha: 0.45),
                            blurRadius: 8,
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Small icon badge used across headers, cards, and guide items.
class TeclaIconBadge extends StatelessWidget {
  const TeclaIconBadge({
    super.key,
    required this.icon,
    this.color = TeclaColors.cyan,
    this.size = 38,
    this.iconSize = 20,
    this.useGradient = false,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final bool useGradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.32),
        gradient: useGradient
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  color,
                  Color.lerp(color, TeclaColors.indigo, 0.55)!,
                ],
              )
            : null,
        color: useGradient ? null : color.withValues(alpha: 0.14),
        border: Border.all(
          color: useGradient
              ? Colors.white.withValues(alpha: 0.25)
              : color.withValues(alpha: 0.32),
        ),
        boxShadow: useGradient
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.30),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: useGradient ? Colors.white : color,
      ),
    );
  }
}

/// Keeps all tab children mounted while performing a crisp directional
/// slide + fade + subtle scale transition when switching tabs.
class TeclaTabTransitionStack extends StatefulWidget {
  const TeclaTabTransitionStack({
    super.key,
    required this.currentIndex,
    required this.children,
    this.duration = const Duration(milliseconds: 260),
  });

  final int currentIndex;
  final List<Widget> children;
  final Duration duration;

  @override
  State<TeclaTabTransitionStack> createState() =>
      _TeclaTabTransitionStackState();
}

class _TeclaTabTransitionStackState extends State<TeclaTabTransitionStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curved;
  int? _previousIndex;
  int _direction = 1;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1.0,
    );
    _curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _previousIndex = null);
      }
    });
  }

  @override
  void didUpdateWidget(covariant TeclaTabTransitionStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _previousIndex = oldWidget.currentIndex;
      _direction = widget.currentIndex > oldWidget.currentIndex ? 1 : -1;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curved,
      builder: (context, _) {
        final t = _curved.value;
        return Stack(
          fit: StackFit.expand,
          children: [
            for (var i = 0; i < widget.children.length; i++)
              _buildChild(i, t),
          ],
        );
      },
    );
  }

  Widget _buildChild(int index, double t) {
    final isCurrent = index == widget.currentIndex;
    final isPrevious = index == _previousIndex && t < 1.0;
    final isVisible = isCurrent || isPrevious;

    Widget child = TickerMode(
      enabled: isVisible,
      child: widget.children[index],
    );

    if (!isVisible) {
      return Offstage(offstage: true, child: child);
    }

    if (isPrevious) {
      final opacity = (1.0 - t).clamp(0.0, 1.0);
      final slideX = -_direction * 0.04 * t;
      return IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: FractionalTranslation(
            translation: Offset(slideX, 0),
            child: Transform.scale(
              scale: 1.0 - (0.015 * t),
              child: child,
            ),
          ),
        ),
      );
    }

    // Current tab entering (or resting at t == 1.0).
    if (t >= 1.0 || _previousIndex == null) {
      return child;
    }

    final slideX = _direction * 0.045 * (1.0 - t);
    final scale = 0.98 + (0.02 * t);
    return Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: FractionalTranslation(
        translation: Offset(slideX, 0),
        child: Transform.scale(
          scale: scale,
          child: child,
        ),
      ),
    );
  }
}

class TeclaNavDestination {
  const TeclaNavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Floating frosted-obsidian bottom dock with sliding luminous active indicator.
class TeclaFloatingNavBar extends StatelessWidget {
  const TeclaFloatingNavBar({
    super.key,
    required this.currentIndex,
    required this.onSelected,
    required this.destinations,
    this.visible = true,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;
  final List<TeclaNavDestination> destinations;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isLandscape =
        media.orientation == Orientation.landscape || media.size.height < 500;
    final bottomInset = media.padding.bottom;
    final barHeight = isLandscape ? 50.0 : 68.0;
    final outerRadius = isLandscape ? 25.0 : 28.0;
    final innerRadius = isLandscape ? 20.0 : 22.0;
    final alignX = destinations.length <= 1
        ? 0.0
        : -1.0 + (2.0 * currentIndex / (destinations.length - 1));

    final dock = ClipRRect(
      borderRadius: BorderRadius.circular(outerRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: barHeight,
          padding: EdgeInsets.all(isLandscape ? 5 : 6),
          decoration: BoxDecoration(
            color: const Color(0xCC0D1526),
            borderRadius: BorderRadius.circular(outerRadius),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Sliding active pill indicator.
              AnimatedAlign(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                alignment: Alignment(alignX, 0),
                child: FractionallySizedBox(
                  widthFactor: 1.0 / destinations.length,
                  heightFactor: 1.0,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(innerRadius),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          TeclaColors.cyan.withValues(alpha: 0.24),
                          TeclaColors.indigo.withValues(alpha: 0.16),
                        ],
                      ),
                      border: Border.all(
                        color: TeclaColors.cyan.withValues(alpha: 0.42),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: TeclaColors.cyan.withValues(alpha: 0.16),
                          blurRadius: 14,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Destination buttons.
              Row(
                children: [
                  for (var i = 0; i < destinations.length; i++)
                    Expanded(
                      child: _NavBarItem(
                        destination: destinations[i],
                        selected: i == currentIndex,
                        compact: isLandscape,
                        onTap: () {
                          if (i != currentIndex) {
                            HapticFeedback.selectionClick();
                            onSelected(i);
                          }
                        },
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        offset: visible ? Offset.zero : const Offset(0, 1.35),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          opacity: visible ? 1.0 : 0.0,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              0,
              18,
              isLandscape
                  ? (bottomInset > 0 ? bottomInset : 8)
                  : (bottomInset > 0 ? bottomInset : 12) + 6,
            ),
            child: isLandscape
                ? Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: dock,
                    ),
                  )
                : dock,
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  const _NavBarItem({
    required this.destination,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final TeclaNavDestination destination;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = selected ? TeclaColors.cyan : TeclaColors.textSecondary;
    final iconWidget = AnimatedScale(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      scale: selected ? 1.12 : 1.0,
      child: Icon(
        selected ? destination.selectedIcon : destination.icon,
        color: color,
        size: compact ? 18 : 22,
      ),
    );
    final labelWidget = AnimatedDefaultTextStyle(
      duration: const Duration(milliseconds: 200),
      style: TextStyle(
        color: selected ? TeclaColors.textPrimary : TeclaColors.textMuted,
        fontSize: compact ? 11.5 : 11,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        letterSpacing: -0.1,
      ),
      child: Text(
        destination.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: compact
            ? Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    iconWidget,
                    const SizedBox(width: 6),
                    Flexible(child: labelWidget),
                  ],
                ),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  iconWidget,
                  const SizedBox(height: 3),
                  labelWidget,
                ],
              ),
      ),
    );
  }
}
