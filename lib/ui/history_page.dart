import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../core/models.dart';
import '../theme/app_theme.dart';
import 'dashboard_page.dart';
import 'feed_timeline.dart';
import 'widgets.dart';

enum _Filter { all, breast, formula }

class HistoryPage extends StatefulWidget {
  const HistoryPage({
    required this.controller,
    required this.onNavigate,
    super.key,
  });
  final AppController controller;
  final ValueChanged<int> onNavigate;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  _Filter filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final all = widget.controller.activeFeeds;
    final feeds = all.where((f) {
      return switch (filter) {
        _Filter.all => true,
        _Filter.breast => f.method == FeedingMethod.breast,
        _Filter.formula => f.method == FeedingMethod.formula,
      };
    }).toList();
    final p = context.palette;
    return PageBody(
      maxWidth: 760,
      children: [
        Text(
          'Feeding history',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Times are shown in your local time zone.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            _FilterChip(
              label: 'All',
              icon: Icons.all_inclusive_rounded,
              selected: filter == _Filter.all,
              onTap: () => setState(() => filter = _Filter.all),
            ),
            _FilterChip(
              label: 'Breast milk',
              icon: Icons.favorite_rounded,
              selected: filter == _Filter.breast,
              onTap: () => setState(() => filter = _Filter.breast),
            ),
            _FilterChip(
              label: 'Formula',
              icon: Icons.water_drop_rounded,
              selected: filter == _Filter.formula,
              color: p.accent,
              onTap: () => setState(() => filter = _Filter.formula),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (feeds.isEmpty)
          EmptyState(
            icon: Icons.history_rounded,
            title: all.isEmpty
                ? 'No feeds recorded yet'
                : 'Nothing matches this filter',
            message: all.isEmpty
                ? 'Completed feeds will appear here as a timeline.'
                : 'Try another filter to see more feeds.',
            actionLabel: all.isEmpty ? 'Start a feed' : null,
            onAction: () => widget.onNavigate(Tabs.feed),
          )
        else
          FeedTimeline(feeds: feeds, groupByDay: true),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.color,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tone = color ?? p.primary;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Filter: $label',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: onTap,
        child: AnimatedContainer(
          duration: context.motion(180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? tone.withValues(alpha: 0.18) : Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: selected ? tone : p.soft,
              width: selected ? 1.8 : 1.2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: selected ? p.deep : tone),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected ? p.deep : AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
