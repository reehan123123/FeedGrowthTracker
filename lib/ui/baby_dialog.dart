import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_controller.dart';
import '../core/models.dart';
import '../core/validation.dart';
import '../theme/app_theme.dart';
import 'widgets.dart';

Future<void> showBabyDialog(
  BuildContext context,
  AppController controller,
) async {
  await showDialog<void>(
    context: context,
    builder: (_) => _BabyDialog(controller: controller),
  );
}

class _BabyDialog extends StatefulWidget {
  const _BabyDialog({required this.controller});
  final AppController controller;

  @override
  State<_BabyDialog> createState() => _BabyDialogState();
}

class _BabyDialogState extends State<_BabyDialog> {
  final name = TextEditingController();
  DateTime dob = DateTime.now();
  BabySex sex = BabySex.unspecified;
  String? nameError;
  bool saving = false;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: dob,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      helpText: 'Date of birth',
    );
    if (picked != null) setState(() => dob = picked);
  }

  Future<void> save() async {
    final error = validateBabyName(name.text);
    if (error != null) {
      setState(() => nameError = error);
      return;
    }
    setState(() => saving = true);
    try {
      await widget.controller.addBaby(
        name: name.text,
        dateOfBirth: dob,
        sex: sex,
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => saving = false);
        showNotice(
          context,
          'We could not save this profile. Please try again.',
          error: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = BabyPalette.of(sex);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [preview.primary, preview.accent],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.child_care_rounded,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Add a baby',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: "Baby's name",
                  prefixIcon: const Icon(Icons.badge_outlined),
                  errorText: nameError,
                ),
                onChanged: (_) {
                  if (nameError != null) setState(() => nameError = null);
                },
              ),
              const SizedBox(height: 14),
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date of birth',
                    prefixIcon: Icon(Icons.cake_outlined),
                    suffixIcon: Icon(Icons.expand_more_rounded),
                  ),
                  child: Text(DateFormat.yMMMMd().format(dob)),
                ),
              ),
              const SizedBox(height: 18),
              Text('Theme', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Picks a gentle colour scheme for this profile.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (final s in BabySex.values) ...[
                    Expanded(
                      child: _SexChoice(
                        sex: s,
                        selected: s == sex,
                        onTap: () => setState(() => sex = s),
                      ),
                    ),
                    if (s != BabySex.values.last) const SizedBox(width: 10),
                  ],
                ],
              ),
              const SizedBox(height: 24),
              LayoutBuilder(
                builder: (context, box) {
                  final cancel = GradientButton(
                    icon: Icons.close_rounded,
                    label: 'Cancel',
                    height: 54,
                    tonal: true,
                    onPressed: saving ? null : () => Navigator.pop(context),
                  );
                  final submit = GradientButton(
                    icon: saving
                        ? Icons.hourglass_top_rounded
                        : Icons.check_rounded,
                    label: saving ? 'Saving…' : 'Save profile',
                    height: 54,
                    colors: [preview.primary, preview.deep],
                    onPressed: saving ? null : save,
                  );
                  // Side by side only when both labels fit comfortably.
                  if (box.maxWidth < 400) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [submit, const SizedBox(height: 12), cancel],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: cancel),
                      const SizedBox(width: 12),
                      Expanded(flex: 2, child: submit),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SexChoice extends StatelessWidget {
  const _SexChoice({
    required this.sex,
    required this.selected,
    required this.onTap,
  });
  final BabySex sex;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = BabyPalette.of(sex);
    return Semantics(
      button: true,
      selected: selected,
      label: sexLabel(sex),
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: AnimatedContainer(
          duration: context.motion(180),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? p.soft : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? p.primary : p.soft,
              width: selected ? 2 : 1.2,
            ),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Swatch(p.primary),
                  const SizedBox(width: 4),
                  _Swatch(p.accent),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                sexLabel(sex),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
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

class _Swatch extends StatelessWidget {
  const _Swatch(this.color);
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 16,
    height: 16,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
