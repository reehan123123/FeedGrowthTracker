import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Compact pill toggle for choosing a unit (ml/oz, kg/lb, cm/in).
class UnitToggle extends StatelessWidget {
  const UnitToggle({
    required this.options,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.soft.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final o in options)
            Semantics(
              button: true,
              selected: o == value,
              label: 'Unit $o',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: enabled ? () => onChanged(o) : null,
                child: AnimatedContainer(
                  duration: context.motion(180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: o == value ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: o == value
                        ? [
                            BoxShadow(
                              color: p.deep.withValues(alpha: 0.12),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    o,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: o == value ? p.deep : AppColors.muted,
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
