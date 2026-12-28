import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_controller.dart';
import '../core/models.dart';
import '../core/validation.dart';
import '../theme/app_theme.dart';
import 'unit_toggle.dart';
import 'widgets.dart';

class MeasurementsPage extends StatefulWidget {
  const MeasurementsPage({required this.controller, super.key});
  final AppController controller;

  @override
  State<MeasurementsPage> createState() => _MeasurementsPageState();
}

class _MeasurementsPageState extends State<MeasurementsPage> {
  final weight = TextEditingController();
  final length = TextEditingController();
  final notes = TextEditingController();
  String weightUnit = 'kg';
  String lengthUnit = 'cm';
  DateTime date = DateTime.now();
  String? weightError;
  String? lengthError;
  String? formError;
  bool saving = false;
  bool saved = false;

  @override
  void dispose() {
    weight.dispose();
    length.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      helpText: 'Measurement date',
    );
    if (picked != null) setState(() => date = picked);
  }

  Future<void> save() async {
    final hasWeight = weight.text.trim().isNotEmpty;
    final hasLength = length.text.trim().isNotEmpty;
    final we = hasWeight ? validatePositiveNumber(weight.text, 'Weight') : null;
    final le = hasLength ? validatePositiveNumber(length.text, 'Length') : null;
    setState(() {
      weightError = we;
      lengthError = le;
      formError = (!hasWeight && !hasLength)
          ? 'Enter a weight, a length, or both.'
          : null;
    });
    if (we != null || le != null || (!hasWeight && !hasLength)) return;

    double? kg;
    double? cm;
    if (hasWeight) {
      final v = double.parse(weight.text.trim());
      kg = double.parse(
        (weightUnit == 'lb' ? poundsToKg(v) : v).toStringAsFixed(3),
      );
    }
    if (hasLength) {
      final v = double.parse(length.text.trim());
      cm = double.parse(
        (lengthUnit == 'in' ? inchesToCm(v) : v).toStringAsFixed(2),
      );
    }
    final now = DateTime.now();
    final measuredAt = DateUtils.isSameDay(date, now)
        ? now
        : DateTime(date.year, date.month, date.day, 12);

    setState(() => saving = true);
    try {
      await widget.controller.addMeasurement(
        measuredAt: measuredAt,
        weightKg: kg,
        lengthCm: cm,
        notes: notes.text.trim().isEmpty ? null : notes.text.trim(),
      );
      weight.clear();
      length.clear();
      notes.clear();
      if (mounted) {
        setState(() => saved = true);
        showNotice(context, 'Measurement saved.');
        Future<void>.delayed(const Duration(seconds: 3), () {
          if (mounted) setState(() => saved = false);
        });
      }
    } catch (_) {
      if (mounted) {
        showNotice(
          context,
          'We could not save this measurement. Please try again.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final baby = c.activeBaby;
    final items = c.activeMeasurements
      ..sort((a, b) => b.measuredAt.compareTo(a.measuredAt));
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    final form = SoftCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('New measurement', style: textTheme.titleLarge),
          const SizedBox(height: 18),
          _FieldRow(
            controller: weight,
            label: 'Weight',
            icon: Icons.monitor_weight_rounded,
            error: weightError,
            unit: weightUnit,
            options: const ['kg', 'lb'],
            onUnit: (v) => setState(() => weightUnit = v),
            onChanged: () => setState(() {
              weightError = null;
              formError = null;
            }),
          ),
          const SizedBox(height: 14),
          _FieldRow(
            controller: length,
            label: 'Length / height',
            icon: Icons.straighten_rounded,
            error: lengthError,
            unit: lengthUnit,
            options: const ['cm', 'in'],
            onUnit: (v) => setState(() => lengthUnit = v),
            onChanged: () => setState(() {
              lengthError = null;
              formError = null;
            }),
          ),
          const SizedBox(height: 14),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: pickDate,
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Measured on',
                prefixIcon: Icon(Icons.event_rounded),
                suffixIcon: Icon(Icons.expand_more_rounded),
              ),
              child: Text(DateFormat.yMMMMEEEEd().format(date)),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: notes,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Notes (optional)',
              alignLabelWithHint: true,
              prefixIcon: Icon(Icons.edit_note_rounded),
            ),
          ),
          if (formError != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                formError!,
                style: textTheme.bodyMedium?.copyWith(color: AppColors.danger),
              ),
            ),
          const SizedBox(height: 18),
          GradientButton(
            icon: saved ? Icons.check_circle_rounded : Icons.save_rounded,
            label: saving
                ? 'Saving…'
                : saved
                ? 'Saved'
                : 'Save measurement',
            height: 58,
            onPressed: saving ? null : save,
          ),
          const SizedBox(height: 4),
          Text(
            'Stored as kg and cm so every entry stays comparable.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );

    final history = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Measurement history'),
        if (items.isEmpty)
          const EmptyState(
            icon: Icons.straighten_rounded,
            title: 'No measurements yet',
            message: 'Add one whenever you have a weight or length to record.',
          )
        else
          for (final m in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MeasurementCard(measurement: m),
            ),
      ],
    );

    return PageBody(
      maxWidth: 1040,
      children: [
        SoftCard(
          padding: const EdgeInsets.all(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [p.soft, p.accentSoft],
          ),
          child: Row(
            children: [
              BabyAvatar(baby: baby, size: 60),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      baby == null
                          ? 'Measurements'
                          : "${baby.name}'s measurements",
                      style: textTheme.headlineSmall,
                    ),
                    Text(
                      'A gentle record of growth, in your own time.',
                      style: textTheme.bodyMedium?.copyWith(color: p.deep),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 860) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: form),
                  const SizedBox(width: 24),
                  Expanded(flex: 5, child: history),
                ],
              );
            }
            return Column(
              children: [form, const SizedBox(height: 20), history],
            );
          },
        ),
        const DisclaimerNote(),
      ],
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.controller,
    required this.label,
    required this.icon,
    required this.error,
    required this.unit,
    required this.options,
    required this.onUnit,
    required this.onChanged,
  });
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final String? error;
  final String unit;
  final List<String> options;
  final ValueChanged<String> onUnit;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon),
            suffixText: unit,
            errorText: error,
          ),
        ),
      ),
      const SizedBox(width: 10),
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: UnitToggle(options: options, value: unit, onChanged: onUnit),
      ),
    ],
  );
}

class MeasurementCard extends StatelessWidget {
  const MeasurementCard({required this.measurement, super.key});
  final Measurement measurement;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final m = measurement;
    final textTheme = Theme.of(context).textTheme;
    Widget value(IconData icon, String text, Color bg, Color fg) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(fontWeight: FontWeight.w800, color: fg),
          ),
        ],
      ),
    );
    return SoftCard(
      padding: const EdgeInsets.all(16),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            DateFormat.yMMMd().add_jm().format(m.measuredAt.toLocal()),
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              if (m.weightKg != null)
                value(
                  Icons.monitor_weight_rounded,
                  '${m.weightKg!.toStringAsFixed(2)} kg',
                  p.soft,
                  p.deep,
                ),
              if (m.lengthCm != null)
                value(
                  Icons.straighten_rounded,
                  '${m.lengthCm!.toStringAsFixed(1)} cm',
                  p.accentSoft,
                  p.deep,
                ),
            ],
          ),
          if (m.notes != null) ...[
            const SizedBox(height: 10),
            Text(
              m.notes!,
              style: textTheme.bodyMedium?.copyWith(
                fontStyle: FontStyle.italic,
                color: AppColors.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
