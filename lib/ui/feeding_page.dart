import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../core/models.dart';
import '../core/timer_engine.dart';
import '../core/validation.dart';
import '../theme/app_theme.dart';
import 'feed_timeline.dart';
import 'format.dart';
import 'unit_toggle.dart';
import 'widgets.dart';

class FeedingPage extends StatefulWidget {
  const FeedingPage({required this.controller, super.key});
  final AppController controller;

  @override
  State<FeedingPage> createState() => _FeedingPageState();
}

class _FeedingPageState extends State<FeedingPage> {
  Timer? ticker;
  DateTime now = DateTime.now();
  final amount = TextEditingController();
  final notes = TextEditingController();
  String unit = 'ml';
  String? error;
  bool saving = false;

  AppController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    // Breast milk is always the default when the page opens, unless a feed is
    // already running in this session.
    if (!c.hasActiveFeed) c.activeMethod = FeedingMethod.breast;
    c.activeSide ??= BreastSide.left;
    c.restoreActive().then((_) {
      if (mounted) setState(() {});
    });
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => now = DateTime.now());
    });
  }

  @override
  void dispose() {
    ticker?.cancel();
    amount.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> stop() async {
    final err = validateFeed(c.activeMethod, c.activeSide, amount.text);
    if (err != null) {
      setState(() => error = err);
      return;
    }
    double? ml;
    if (c.activeMethod == FeedingMethod.formula) {
      final v = double.parse(amount.text.trim());
      ml = double.parse((unit == 'oz' ? ouncesToMl(v) : v).toStringAsFixed(2));
    }
    setState(() {
      saving = true;
      error = null;
    });
    c.alarm.silence();
    try {
      await c.stopFeed(
        amountMl: ml,
        notes: notes.text.trim().isEmpty ? null : notes.text.trim(),
      );
      amount.clear();
      notes.clear();
      if (mounted) showNotice(context, 'Feed saved. Well done!');
    } catch (_) {
      if (mounted) {
        showNotice(
          context,
          'We could not save this feed. Your timer is still running — please try again.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = c.hasActiveFeed
        ? c.timer.elapsed(c.activeStartedAt!, now)
        : Duration.zero;
    final target = c.timer.target(c.activeExtensions);
    final reached = c.hasActiveFeed && elapsed >= target;
    final progress = c.hasActiveFeed
        ? (elapsed.inMilliseconds / target.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;
    final baby = c.activeBaby;

    final ring = _RingCard(
      elapsed: elapsed,
      target: target,
      progress: progress,
      reached: reached,
      active: c.hasActiveFeed,
      extensions: c.activeExtensions,
    );
    final controls = _Controls(
      controller: c,
      amount: amount,
      notes: notes,
      unit: unit,
      error: error,
      saving: saving,
      onUnit: (v) => setState(() => unit = v),
      onChanged: () => setState(() => error = null),
      onStop: stop,
    );

    return PageBody(
      maxWidth: 1040,
      children: [
        Row(
          children: [
            BabyAvatar(baby: baby, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    baby == null ? 'Feeding' : "${baby.name}'s feed",
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text(
                    c.hasActiveFeed
                        ? 'Timer is saved — safe to refresh or close this tab'
                        : 'Choose a method, then start when you are ready',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 820) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: ring),
                  const SizedBox(width: 24),
                  SizedBox(width: 400, child: controls),
                ],
              );
            }
            return Column(
              children: [ring, const SizedBox(height: 18), controls],
            );
          },
        ),
        const SizedBox(height: 8),
        const DisclaimerNote(),
      ],
    );
  }
}

class _RingCard extends StatelessWidget {
  const _RingCard({
    required this.elapsed,
    required this.target,
    required this.progress,
    required this.reached,
    required this.active,
    required this.extensions,
  });
  final Duration elapsed;
  final Duration target;
  final double progress;
  final bool reached;
  final bool active;
  final int extensions;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final status = !active
        ? 'Ready when you are'
        : reached
        ? 'Target reached'
        : 'Feeding in progress';
    final statusIcon = !active
        ? Icons.spa_rounded
        : reached
        ? Icons.check_circle_rounded
        : Icons.favorite_rounded;
    final over = elapsed - target;
    final caption = reached
        ? '+${formatDuration(over)} past target'
        : 'of ${formatDuration(target)} target';
    return SoftCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white, p.tint],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = math.min(constraints.maxWidth, 320.0);
          return Column(
            children: [
              Semantics(
                label:
                    'Elapsed ${formatDuration(elapsed)} of ${formatDuration(target)} target. $status',
                child: StopwatchRing(
                  size: size,
                  progress: progress,
                  reached: reached,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: context.motion(250),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: reached ? p.accentSoft : p.soft,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon, size: 16, color: p.deep),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                status,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: p.deep,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          formatDuration(elapsed),
                          style: textTheme.displayLarge?.copyWith(
                            fontSize: size * 0.2,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      Text(
                        caption,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              AnimatedSwitcher(
                duration: context.motion(250),
                child: reached
                    ? Text(
                        'Lovely — stop whenever you and baby are ready.',
                        key: const ValueKey('reached'),
                        textAlign: TextAlign.center,
                        style: textTheme.bodyLarge?.copyWith(
                          color: p.deep,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : Text(
                        extensions > 0
                            ? 'Extended by ${extensions * 2} min so far'
                            : 'Starting target is 10 minutes — stop any time.',
                        key: const ValueKey('normal'),
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class StopwatchRing extends StatefulWidget {
  const StopwatchRing({
    required this.size,
    required this.progress,
    required this.reached,
    required this.child,
    super.key,
  });
  final double size;
  final double progress;
  final bool reached;
  final Widget child;

  @override
  State<StopwatchRing> createState() => _StopwatchRingState();
}

class _StopwatchRingState extends State<StopwatchRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  void _sync() {
    final animate = widget.reached && !context.reduceMotion;
    if (animate && !pulse.isAnimating) {
      pulse.repeat(reverse: true);
    } else if (!animate && pulse.isAnimating) {
      pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant StopwatchRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AnimatedBuilder(
      animation: pulse,
      builder: (context, _) => Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: (widget.reached ? p.accent : p.primary).withValues(
                alpha: 0.16 + 0.22 * pulse.value,
              ),
              blurRadius: 28 + 22 * pulse.value,
              spreadRadius: 1 + 6 * pulse.value,
            ),
          ],
        ),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: widget.progress),
          duration: context.motion(900),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) => CustomPaint(
            painter: _RingPainter(
              progress: value,
              track: p.soft.withValues(alpha: 0.7),
              start: p.accent,
              end: p.primary,
            ),
            child: child,
          ),
          child: Padding(
            padding: EdgeInsets.all(widget.size * 0.14),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.track,
    required this.start,
    required this.end,
  });
  final double progress;
  final Color track;
  final Color start;
  final Color end;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.07;
    final rect = (Offset.zero & size).deflate(stroke / 2 + 4);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    if (progress <= 0) return;
    final sweep = math.pi * 2 * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: math.pi * 2,
          colors: [start, end, start],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect),
    );
    final angle = -math.pi / 2 + sweep;
    final center =
        rect.center +
        Offset(math.cos(angle), math.sin(angle)) * (rect.width / 2);
    canvas.drawCircle(
      center,
      stroke * 0.8,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(center, stroke * 0.72, Paint()..color = Colors.white);
    canvas.drawCircle(center, stroke * 0.36, Paint()..color = end);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.track != track ||
      old.start != start ||
      old.end != end;
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.controller,
    required this.amount,
    required this.notes,
    required this.unit,
    required this.error,
    required this.saving,
    required this.onUnit,
    required this.onChanged,
    required this.onStop,
  });
  final AppController controller;
  final TextEditingController amount;
  final TextEditingController notes;
  final String unit;
  final String? error;
  final bool saving;
  final ValueChanged<String> onUnit;
  final VoidCallback onChanged;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final locked = c.hasActiveFeed;
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final last = c.activeFeeds.isEmpty
        ? null
        : (c.activeFeeds..sort((a, b) => b.startedAt.compareTo(a.startedAt)))
              .first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MethodSelector(
          method: c.activeMethod,
          locked: locked,
          onChanged: (m) {
            c.activeMethod = m;
            c.activeSide = BreastSide.left;
            onChanged();
          },
        ),
        const SizedBox(height: 16),
        AnimatedSize(
          duration: context.motion(250),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: c.activeMethod == FeedingMethod.breast
              ? _SideSelector(
                  side: c.activeSide ?? BreastSide.left,
                  locked: locked,
                  onChanged: (s) {
                    c.activeSide = s;
                    onChanged();
                  },
                )
              : _FormulaInputs(
                  amount: amount,
                  unit: unit,
                  error: error,
                  onUnit: onUnit,
                  onChanged: onChanged,
                ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: notes,
          maxLines: 1,
          decoration: const InputDecoration(
            labelText: 'Note (optional)',
            prefixIcon: Icon(Icons.edit_note_rounded),
          ),
        ),
        const SizedBox(height: 20),
        if (!locked)
          GradientButton(
            icon: Icons.play_arrow_rounded,
            label: 'Start feed',
            height: 68,
            onPressed: () {
              c.alarm.prime();
              c.startFeed();
            },
          )
        else ...[
          if (c.alarm.ringing) ...[
            GradientButton(
              icon: Icons.volume_off_rounded,
              label: 'Silence alarm',
              height: 60,
              colors: [context.palette.accent, context.palette.deep],
              onPressed: c.alarm.silence,
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: GradientButton(
                  icon: Icons.add_circle_outline_rounded,
                  label: '+2 min',
                  tonal: true,
                  height: 64,
                  onPressed: saving
                      ? null
                      : () {
                          c.alarm.silence();
                          c.extendFeed();
                        },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GradientButton(
                  icon: Icons.stop_rounded,
                  label: saving ? 'Saving…' : 'Stop & save',
                  height: 64,
                  colors: const [AppColors.dangerSoft, AppColors.danger],
                  onPressed: saving ? null : onStop,
                ),
              ),
            ],
          ),
        ],
        if (c.activeMethod == FeedingMethod.breast && error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              error!,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.danger),
            ),
          ),
        if (last != null) ...[
          const SizedBox(height: 18),
          SoftCard(
            padding: const EdgeInsets.all(14),
            radius: 18,
            child: Row(
              children: [
                Icon(feedIcon(last.method), color: p.deep, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Last feed ${timeAgo(last.startedAt)} · ${feedDetail(last)} · '
                    '${friendlyDuration(last.duration)}',
                    style: textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _MethodSelector extends StatelessWidget {
  const _MethodSelector({
    required this.method,
    required this.locked,
    required this.onChanged,
  });
  final FeedingMethod method;
  final bool locked;
  final ValueChanged<FeedingMethod> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _ChoiceTile(
          icon: Icons.favorite_rounded,
          label: 'Breast milk',
          selected: method == FeedingMethod.breast,
          locked: locked,
          onTap: () => onChanged(FeedingMethod.breast),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: _ChoiceTile(
          icon: Icons.water_drop_rounded,
          label: 'Formula milk',
          selected: method == FeedingMethod.formula,
          locked: locked,
          accent: true,
          onTap: () => onChanged(FeedingMethod.formula),
        ),
      ),
    ],
  );
}

class _SideSelector extends StatelessWidget {
  const _SideSelector({
    required this.side,
    required this.locked,
    required this.onChanged,
  });
  final BreastSide side;
  final bool locked;
  final ValueChanged<BreastSide> onChanged;

  @override
  Widget build(BuildContext context) {
    const icons = {
      BreastSide.left: Icons.keyboard_double_arrow_left_rounded,
      BreastSide.right: Icons.keyboard_double_arrow_right_rounded,
      BreastSide.both: Icons.swap_horiz_rounded,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Which side?', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final s in BreastSide.values) ...[
              Expanded(
                child: _ChoiceTile(
                  icon: icons[s]!,
                  label: sideLabel(s),
                  selected: s == side,
                  locked: locked,
                  compact: true,
                  onTap: () => onChanged(s),
                ),
              ),
              if (s != BreastSide.values.last) const SizedBox(width: 10),
            ],
          ],
        ),
      ],
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.locked,
    required this.onTap,
    this.accent = false,
    this.compact = false,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;
  final bool accent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = accent ? p.accent : p.primary;
    final soft = accent ? p.accentSoft : p.soft;
    final enabled = !locked || selected;
    return Semantics(
      button: true,
      selected: selected,
      enabled: !locked,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: locked ? null : onTap,
          child: AnimatedContainer(
            duration: context.motion(200),
            curve: Curves.easeOut,
            padding: EdgeInsets.symmetric(vertical: compact ? 14 : 18),
            decoration: BoxDecoration(
              color: selected ? soft : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? color : p.soft,
                width: selected ? 2 : 1.2,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(icon, size: compact ? 24 : 30, color: color),
                    if (selected)
                      Positioned(
                        right: -10,
                        top: -6,
                        child: Icon(
                          Icons.check_circle_rounded,
                          size: 15,
                          color: p.deep,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    fontSize: compact ? 14 : 15.5,
                    color: selected ? p.deep : AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FormulaInputs extends StatelessWidget {
  const _FormulaInputs({
    required this.amount,
    required this.unit,
    required this.error,
    required this.onUnit,
    required this.onChanged,
  });
  final TextEditingController amount;
  final String unit;
  final String? error;
  final ValueChanged<String> onUnit;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'How much was consumed?',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 10),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => onChanged(),
              decoration: InputDecoration(
                labelText: 'Amount consumed',
                prefixIcon: const Icon(Icons.water_drop_outlined),
                suffixText: unit,
                errorText: error,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: UnitToggle(
              options: const ['ml', 'oz'],
              value: unit,
              onChanged: onUnit,
            ),
          ),
        ],
      ),
    ],
  );
}
