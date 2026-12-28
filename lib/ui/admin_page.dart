import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_controller.dart';
import '../core/models.dart';
import '../theme/app_theme.dart';
import 'feed_timeline.dart';
import 'format.dart';
import 'measurements_page.dart';
import 'widgets.dart';

/// Super Admin tools. Only reachable when the user has an `admins/{uid}`
/// document; the Firestore rules are the real security boundary.
class AdminPage extends StatefulWidget {
  const AdminPage({required this.controller, super.key});
  final AppController controller;

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  AppController get c => widget.controller;
  bool working = false;

  @override
  void initState() {
    super.initState();
    c.loadAdmin(force: false);
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
    String? typeToConfirm,
  }) async {
    final input = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final ready =
              typeToConfirm == null || input.text.trim() == typeToConfirm;
          return AlertDialog(
            insetPadding: const EdgeInsets.symmetric(horizontal: 16),
            title: Text(title),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message),
                if (typeToConfirm != null) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: input,
                    autofocus: true,
                    onChanged: (_) => setLocal(() {}),
                    decoration: InputDecoration(
                      labelText: 'Type $typeToConfirm to confirm',
                    ),
                  ),
                ],
              ],
            ),
            actionsOverflowDirection: VerticalDirection.down,
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.danger,
                ),
                onPressed: ready ? () => Navigator.pop(ctx, true) : null,
                child: Text(action),
              ),
            ],
          );
        },
      ),
    );
    input.dispose();
    return ok ?? false;
  }

  Future<void> _run(Future<String> Function() job) async {
    setState(() => working = true);
    // Blocking progress dialog: large deletes can take a while.
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (_) => const PopScope(
        canPop: false,
        child: Dialog(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
                SizedBox(width: 18),
                Flexible(child: Text('Working… this can take a minute.')),
              ],
            ),
          ),
        ),
      ),
    );
    String? message;
    var failed = false;
    try {
      message = await job();
    } catch (_) {
      failed = true;
    }
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    setState(() => working = false);
    showNotice(
      context,
      failed
          ? 'That action could not be completed. Please try again.'
          : message!,
      error: failed,
    );
  }

  Future<void> _toggleRestrict(AppUser u) async {
    final restrict = !u.disabled;
    final ok = await _confirm(
      title: restrict ? 'Restrict ${u.email}?' : 'Restore ${u.email}?',
      message: restrict
          ? 'They will be signed out and lose access to all their data until restored. Nothing is deleted.'
          : 'They will be able to sign in and see their data again.',
      action: restrict ? 'Restrict' : 'Restore',
    );
    if (!ok) return;
    await _run(() async {
      await c.setUserRestricted(u, restrict);
      return restrict ? 'Account restricted.' : 'Account restored.';
    });
  }

  Future<void> _clearUser(AppUser u) async {
    final ok = await _confirm(
      title: 'Clear data for ${u.email}?',
      message: 'Deletes every baby, feeding and measurement owned by this account. The account itself stays. This cannot be undone.',
      action: 'Clear data',
    );
    if (!ok) return;
    await _run(() async {
      final n = await c.deleteUserData(u);
      return 'Removed $n baby ${n == 1 ? 'profile' : 'profiles'} and their records.';
    });
  }

  Future<void> _removeUser(AppUser u) async {
    final ok = await _confirm(
      title: 'Remove ${u.email}?',
      message: 'Deletes all of this account\'s data and its directory entry. The sign-in itself can only be deleted in the Firebase console, so restrict the account instead if you need to block access.',
      action: 'Remove',
      typeToConfirm: 'REMOVE',
    );
    if (!ok) return;
    await _run(() async {
      await c.removeUser(u);
      return 'User removed from the directory.';
    });
  }

  Future<void> _clearSeed() async {
    final ok = await _confirm(
      title: 'Clear demo data?',
      message: 'Deletes only the babies flagged as demo data, with their feeds and measurements.',
      action: 'Clear demo data',
    );
    if (!ok) return;
    await _run(() async {
      final n = await c.clearAllData(seedOnly: true);
      return 'Removed $n demo ${n == 1 ? 'baby' : 'babies'}.';
    });
  }

  Future<void> _clearAll() async {
    final ok = await _confirm(
      title: 'Clear ALL data?',
      message: 'Deletes every baby, feeding and measurement for every user. Accounts stay. This cannot be undone.',
      action: 'Clear everything',
      typeToConfirm: 'CLEAR',
    );
    if (!ok) return;
    await _run(() async {
      final n = await c.clearAllData();
      return 'Removed $n ${n == 1 ? 'baby' : 'babies'} and all their records.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final measurements = c.activeMeasurements
          ..sort((a, b) => b.measuredAt.compareTo(a.measuredAt));
        final totalFeeds = c.adminFeedCounts.values.fold<int>(
          0,
          (a, b) => a + b,
        );
        final totalMeasurements = c.adminMeasurementCounts.values.fold<int>(
          0,
          (a, b) => a + b,
        );
        final restricted = c.adminUsers.where((u) => u.disabled).length;
        final ownerEmail = {for (final u in c.adminUsers) u.uid: u.email};
        return PageBody(
          maxWidth: 960,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: p.soft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(Icons.shield_rounded, color: p.deep),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Super Admin', style: textTheme.headlineSmall),
                      Text(
                        'Accounts, data and housekeeping',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: c.adminBusy || working ? null : c.loadAdmin,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            if (c.adminBusy || working) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: const LinearProgressIndicator(minHeight: 4),
              ),
            ],
            const SizedBox(height: 16),
            SoftCard(
              padding: const EdgeInsets.all(16),
              color: p.tint,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, color: p.deep, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      c.demoMode
                          ? 'Local preview: these are synthetic accounts and changes stay in memory.'
                          : 'Growth trends need clinical context; this app is not diagnostic.',
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ResponsiveGrid(
              minTileWidth: 160,
              children: [
                StatTile(
                  icon: Icons.people_alt_rounded,
                  label: 'Accounts',
                  value: '${c.adminUsers.length}',
                  caption: restricted == 0 ? null : '$restricted restricted',
                ),
                StatTile(
                  icon: Icons.child_care_rounded,
                  label: 'Babies',
                  value: '${c.adminBabies.length}',
                ),
                StatTile(
                  icon: Icons.local_drink_rounded,
                  label: 'Feeds',
                  value: '$totalFeeds',
                  accent: true,
                ),
                StatTile(
                  icon: Icons.monitor_weight_rounded,
                  label: 'Measures',
                  value: '$totalMeasurements',
                ),
              ],
            ),
            const SizedBox(height: 24),
            const SectionTitle('Accounts'),
            if (c.adminUsers.isEmpty)
              const EmptyState(
                icon: Icons.people_outline_rounded,
                title: 'No accounts yet',
                message: 'People appear here after they sign in.',
              )
            else
              for (final u in c.adminUsers)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _UserCard(
                    user: u,
                    isSelf: u.uid == c.user?.uid,
                    babies: c.adminBabies
                        .where((b) => b.ownerId == u.uid)
                        .length,
                    busy: working,
                    onRestrict: () => _toggleRestrict(u),
                    onClear: () => _clearUser(u),
                    onRemove: () => _removeUser(u),
                  ),
                ),
            const SizedBox(height: 12),
            const SectionTitle('All babies'),
            if (c.adminBabies.isEmpty)
              const EmptyState(
                icon: Icons.child_care_rounded,
                title: 'No babies yet',
                message: 'Profiles added by parents appear here.',
              )
            else
              for (final b in c.adminBabies)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _BabyRow(
                    baby: b,
                    owner: ownerEmail[b.ownerId] ?? 'Unknown owner',
                    feeds: c.adminFeedCounts[b.id] ?? 0,
                    measurements: c.adminMeasurementCounts[b.id] ?? 0,
                  ),
                ),
            const SizedBox(height: 18),
            const SectionTitle('Danger zone'),
            SoftCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'These actions delete data permanently.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  GradientButton(
                    icon: Icons.auto_delete_rounded,
                    label: 'Clear demo data',
                    height: 54,
                    tonal: true,
                    onPressed: working ? null : _clearSeed,
                  ),
                  const SizedBox(height: 12),
                  GradientButton(
                    icon: Icons.delete_forever_rounded,
                    label: 'Clear ALL data',
                    height: 54,
                    colors: const [AppColors.dangerSoft, AppColors.danger],
                    onPressed: working ? null : _clearAll,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const SectionTitle('Selected baby timeline'),
            if (c.activeFeeds.isEmpty && measurements.isEmpty)
              const EmptyState(
                icon: Icons.insights_rounded,
                title: 'No records to show',
                message:
                    'Feeds and measurements for the selected baby appear here.',
              )
            else ...[
              FeedTimeline(feeds: c.activeFeeds, groupByDay: true),
              for (final m in measurements)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: MeasurementCard(measurement: m),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.user,
    required this.isSelf,
    required this.babies,
    required this.busy,
    required this.onRestrict,
    required this.onClear,
    required this.onRemove,
  });

  final AppUser user;
  final bool isSelf;
  final int babies;
  final bool busy;
  final VoidCallback onRestrict;
  final VoidCallback onClear;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final last = user.lastLoginAt;
    return SoftCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: p.soft,
                foregroundColor: p.deep,
                child: Text(
                  user.email.isEmpty ? '?' : user.email[0].toUpperCase(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium,
                    ),
                    Text(
                      '$babies ${babies == 1 ? 'baby' : 'babies'}'
                      '${last == null ? '' : ' · active ${timeAgo(last)}'}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _Pill(
                label: isSelf
                    ? 'You'
                    : (user.disabled ? 'Restricted' : 'Active'),
                color: user.disabled ? AppColors.danger : p.deep,
                background: user.disabled
                    ? AppColors.danger.withValues(alpha: 0.12)
                    : p.soft,
              ),
            ],
          ),
          if (!isSelf) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                GradientButton(
                  icon: user.disabled
                      ? Icons.lock_open_rounded
                      : Icons.block_rounded,
                  label: user.disabled ? 'Restore' : 'Restrict',
                  height: 46,
                  tonal: true,
                  expand: false,
                  onPressed: busy ? null : onRestrict,
                ),
                GradientButton(
                  icon: Icons.cleaning_services_rounded,
                  label: 'Clear data',
                  height: 46,
                  tonal: true,
                  expand: false,
                  onPressed: busy ? null : onClear,
                ),
                GradientButton(
                  icon: Icons.person_remove_rounded,
                  label: 'Remove',
                  height: 46,
                  expand: false,
                  colors: const [AppColors.dangerSoft, AppColors.danger],
                  onPressed: busy ? null : onRemove,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _BabyRow extends StatelessWidget {
  const _BabyRow({
    required this.baby,
    required this.owner,
    required this.feeds,
    required this.measurements,
  });

  final Baby baby;
  final String owner;
  final int feeds;
  final int measurements;

  @override
  Widget build(BuildContext context) {
    final p = BabyPalette.of(baby.sex);
    final textTheme = Theme.of(context).textTheme;
    return SoftCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: p.soft,
            foregroundColor: p.deep,
            child: Text(baby.name.isEmpty ? '?' : baby.name[0].toUpperCase()),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        baby.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium,
                      ),
                    ),
                    if (baby.seed) ...[
                      const SizedBox(width: 8),
                      _Pill(
                        label: 'Demo',
                        color: Colors.amber.shade900,
                        background: Colors.amber.shade50,
                      ),
                    ],
                  ],
                ),
                Text(
                  '${ageText(baby.dateOfBirth)} · born '
                  '${DateFormat.yMMMd().format(baby.dateOfBirth)}',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
                ),
                Text(
                  owner,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$feeds feeds', style: textTheme.titleSmall),
              Text(
                '$measurements measures',
                style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.color,
    required this.background,
  });
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800),
    ),
  );
}
