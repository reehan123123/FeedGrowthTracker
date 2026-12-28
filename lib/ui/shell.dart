import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../core/models.dart';
import '../theme/app_theme.dart';
import 'admin_page.dart';
import 'baby_dialog.dart';
import 'dashboard_page.dart';
import 'feeding_page.dart';
import 'format.dart';
import 'history_page.dart';
import 'insights_page.dart';
import 'measurements_page.dart';
import 'widgets.dart';

class _Dest {
  const _Dest(this.index, this.icon, this.selectedIcon, this.label);
  final int index;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

const _destinations = [
  _Dest(Tabs.today, Icons.home_outlined, Icons.home_rounded, 'Today'),
  _Dest(Tabs.feed, Icons.timer_outlined, Icons.timer_rounded, 'Feed'),
  _Dest(
    Tabs.history,
    Icons.timeline_rounded,
    Icons.timeline_rounded,
    'History',
  ),
  _Dest(
    Tabs.insights,
    Icons.show_chart_rounded,
    Icons.show_chart_rounded,
    'Insights',
  ),
  _Dest(
    Tabs.measure,
    Icons.straighten_outlined,
    Icons.straighten_rounded,
    'Measure',
  ),
];
const _adminDest = _Dest(
  Tabs.admin,
  Icons.insights_outlined,
  Icons.insights_rounded,
  'Admin',
);

class MainShell extends StatefulWidget {
  const MainShell({required this.controller, super.key});
  final AppController controller;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int page = Tabs.today;
  Timer? alarmTicker;

  AppController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    // Runs on every tab so the target alarm rings wherever the parent is.
    alarmTicker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => c.alarm.check(c, DateTime.now()),
    );
  }

  @override
  void dispose() {
    alarmTicker?.cancel();
    super.dispose();
  }

  void go(int i) {
    if (i == page) return;
    HapticFeedback.selectionClick();
    setState(() => page = i);
  }

  Widget buildPage(int i) => switch (i) {
    Tabs.feed => FeedingPage(controller: c),
    Tabs.history => HistoryPage(controller: c, onNavigate: go),
    Tabs.insights => InsightsPage(controller: c, onNavigate: go),
    Tabs.measure => MeasurementsPage(controller: c),
    Tabs.admin when c.isAdmin => AdminPage(controller: c),
    _ => DashboardPage(controller: c, onNavigate: go),
  };

  @override
  Widget build(BuildContext context) {
    if (c.babies.isEmpty) return OnboardingPage(controller: c);
    final dests = [..._destinations, if (c.isAdmin) _adminDest];
    if (page == Tabs.admin && !c.isAdmin) page = Tabs.today;

    final content = AnimatedSwitcher(
      duration: context.motion(160),
      switchInCurve: Curves.easeOut,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: KeyedSubtree(key: ValueKey(page), child: buildPage(page)),
    );

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: AppBackdrop(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            if (w >= 1000) {
              return SafeArea(
                child: Row(
                  children: [
                    _Sidebar(
                      controller: c,
                      dests: dests,
                      page: page,
                      onSelect: go,
                      compact: false,
                    ),
                    Expanded(child: content),
                  ],
                ),
              );
            }
            if (w >= 700) {
              return SafeArea(
                child: Row(
                  children: [
                    _Sidebar(
                      controller: c,
                      dests: dests,
                      page: page,
                      onSelect: go,
                      compact: true,
                    ),
                    Expanded(child: content),
                  ],
                ),
              );
            }
            return Column(
              children: [
                SafeArea(bottom: false, child: _MobileHeader(controller: c)),
                Expanded(child: content),
                _BottomNav(dests: dests, page: page, onSelect: go),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.controller,
    required this.dests,
    required this.page,
    required this.onSelect,
    required this.compact,
  });
  final AppController controller;
  final List<_Dest> dests;
  final int page;
  final ValueChanged<int> onSelect;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: compact ? 88 : 264,
      margin: const EdgeInsets.fromLTRB(16, 16, 0, 16),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 16,
        vertical: 18,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: p.deep.withValues(alpha: 0.10),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: compact
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.stretch,
        children: [
          BrandMark(size: compact ? 44 : 40, showName: !compact),
          const SizedBox(height: 18),
          BabySwitcher(
            controller: controller,
            mode: compact ? SwitcherMode.avatar : SwitcherMode.card,
          ),
          const SizedBox(height: 18),
          for (final d in dests)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _NavItem(
                dest: d,
                selected: d.index == page,
                compact: compact,
                onTap: () => onSelect(d.index),
              ),
            ),
          const Spacer(),
          if (controller.demoMode && !compact) const _DemoChip(),
          const SizedBox(height: 8),
          if (compact)
            IconButton(
              tooltip: 'Sign out',
              onPressed: controller.signOut,
              icon: const Icon(Icons.logout_rounded),
            )
          else
            TextButton.icon(
              onPressed: controller.signOut,
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sign out'),
            ),
        ],
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.dest,
    required this.selected,
    required this.compact,
    required this.onTap,
  });
  final _Dest dest;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool hover = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final selected = widget.selected;
    final fg = selected ? p.deep : AppColors.muted;
    final icon = Icon(
      selected ? widget.dest.selectedIcon : widget.dest.icon,
      color: fg,
      size: 24,
    );
    return Semantics(
      button: true,
      selected: selected,
      label: widget.dest.label,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => hover = true),
        onExit: (_) => setState(() => hover = false),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: context.motion(200),
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: 52),
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 0 : 14,
              vertical: widget.compact ? 8 : 0,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? p.soft
                  : hover
                  ? p.soft.withValues(alpha: 0.45)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: widget.compact
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      icon,
                      const SizedBox(height: 2),
                      Text(
                        widget.dest.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      AnimatedContainer(
                        duration: context.motion(200),
                        width: 4,
                        height: selected ? 24 : 0,
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          color: p.primary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      icon,
                      const SizedBox(width: 12),
                      Text(
                        widget.dest.label,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w600,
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

class _MobileHeader extends StatelessWidget {
  const _MobileHeader({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
    child: Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: BabySwitcher(
              controller: controller,
              mode: SwitcherMode.chip,
            ),
          ),
        ),
        if (controller.demoMode) const _DemoChip(short: true),
        IconButton(
          tooltip: 'Sign out',
          iconSize: 24,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: controller.signOut,
          icon: const Icon(Icons.logout_rounded),
        ),
      ],
    ),
  );
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.dests,
    required this.page,
    required this.onSelect,
  });
  final List<_Dest> dests;
  final int page;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 4, 12, bottom > 0 ? bottom : 12),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: p.deep.withValues(alpha: 0.16),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            for (final d in dests)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: d.index == page,
                  label: d.label,
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => onSelect(d.index),
                    child: AnimatedContainer(
                      duration: context.motion(220),
                      curve: Curves.easeOut,
                      constraints: const BoxConstraints(minHeight: 56),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: d.index == page ? p.soft : Colors.transparent,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            d.index == page ? d.selectedIcon : d.icon,
                            size: 24,
                            color: d.index == page ? p.deep : AppColors.muted,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            d.label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: d.index == page
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: d.index == page ? p.deep : AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DemoChip extends StatelessWidget {
  const _DemoChip({this.short = false});
  final bool short;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Data stays in this browser only',
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.amber.shade100,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        short ? 'Demo' : 'Local demo mode',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: Colors.amber.shade900,
        ),
      ),
    ),
  );
}

enum SwitcherMode { card, chip, avatar }

class BabySwitcher extends StatelessWidget {
  const BabySwitcher({
    required this.controller,
    this.mode = SwitcherMode.card,
    super.key,
  });
  final AppController controller;
  final SwitcherMode mode;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final baby = controller.activeBaby;
    final child = switch (mode) {
      SwitcherMode.avatar => BabyAvatar(baby: baby, size: 48),
      SwitcherMode.chip => Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.fromLTRB(6, 4, 12, 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: p.deep.withValues(alpha: 0.10),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BabyAvatar(baby: baby, size: 36),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                baby?.name ?? 'Baby',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.unfold_more_rounded, size: 20, color: p.deep),
          ],
        ),
      ),
      SwitcherMode.card => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [p.soft, p.accentSoft]),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            BabyAvatar(baby: baby, size: 44),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    baby?.name ?? 'Baby',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    baby == null ? '' : ageText(baby.dateOfBirth),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.unfold_more_rounded, color: p.deep),
          ],
        ),
      ),
    };

    return PopupMenuButton<String>(
      tooltip: 'Switch baby',
      offset: const Offset(0, 8),
      onSelected: (v) {
        if (v == '__add') {
          showBabyDialog(context, controller);
        } else {
          controller.selectBaby(v);
        }
      },
      itemBuilder: (_) => [
        for (final b in controller.babies)
          PopupMenuItem<String>(
            value: b.id,
            child: Row(
              children: [
                BabyAvatar(baby: b, size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${sexLabel(b.sex)} · ${ageText(b.dateOfBirth)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (b.id == controller.activeBabyId)
                  Icon(Icons.check_circle_rounded, color: p.primary, size: 20),
              ],
            ),
          ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: '__add',
          child: Row(
            children: [
              Icon(Icons.add_circle_outline_rounded),
              SizedBox(width: 10),
              Text('Add a baby'),
            ],
          ),
        ),
      ],
      child: child,
    );
  }
}

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({required this.controller, super.key});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      body: AppBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const BrandMark(),
                    const SizedBox(height: 24),
                    SoftCard(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        children: [
                          Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [p.soft, p.accentSoft],
                              ),
                            ),
                            child: Icon(
                              Icons.child_care_rounded,
                              size: 52,
                              color: p.deep,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Welcome! Let’s add your baby',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Create a profile to start tracking feeds and growth in one calm, private place.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(color: AppColors.muted),
                          ),
                          const SizedBox(height: 24),
                          GradientButton(
                            icon: Icons.add_rounded,
                            label: 'Add baby profile',
                            onPressed: () =>
                                showBabyDialog(context, controller),
                          ),
                          const SizedBox(height: 8),
                          if (controller.isAdmin)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: GradientButton(
                                icon: Icons.shield_rounded,
                                label: 'Open Super Admin',
                                height: 54,
                                tonal: true,
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => Scaffold(
                                      appBar: AppBar(
                                        title: const Text('Super Admin'),
                                      ),
                                      body: AppBackdrop(
                                        child: AdminPage(
                                          controller: controller,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          TextButton(
                            onPressed: controller.signOut,
                            child: const Text('Sign out'),
                          ),
                        ],
                      ),
                    ),
                    const DisclaimerNote(),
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
