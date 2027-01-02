import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// A field the form cannot show: a type this app does not know (one a
/// newer server added), or one it has no input for. It shows the field's
/// label, «حقل غير مدعوم» and what to do; the field's value is kept as
/// stored (FormElementBuilder builds it read-only).
class UnsupportedField extends StatelessWidget {
  const UnsupportedField({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      key: const ValueKey('unsupported-field'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.extension_off_outlined, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: text.titleSmall?.copyWith(color: scheme.onSurface)),
                const SizedBox(height: 4),
                Text(
                  S.of(context).unsupportedField,
                  style: text.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  S.of(context).unsupportedFieldDetail,
                  style:
                      text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
