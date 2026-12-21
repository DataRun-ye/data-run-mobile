import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_table.widget.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/section.widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_sticky_header/flutter_sticky_header.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class RepeatTableSliver extends HookConsumerWidget {
  const RepeatTableSliver({
    super.key,
    required this.repeatInstance,
    this.nested = false,
  });

  final RepeatSection repeatInstance;

  /// A repeat inside a section: its band a step quieter, as a nested
  /// section's.
  final bool nested;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final elementPropertiesSnapshot =
        useStream(repeatInstance.propertiesChanged);

    if (!elementPropertiesSnapshot.hasData) {
      return const SliverToBoxAdapter(child: CircularProgressIndicator());
    }

    final hidden = repeatInstance.elementState.hidden;

    if (hidden) {
      return const SliverToBoxAdapter();
    }

    // The band stays pinned while the table scrolls under it: opaque, in a
    // section's colours, so nothing shows through it.
    final (background, foreground) =
        sectionHeaderColors(Theme.of(context).colorScheme, nested: nested);
    return SliverStickyHeader(
      header: Padding(
        padding: const EdgeInsets.all(2.0),
        child: Container(
          color: background,
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Icon(Icons.table_chart, color: foreground),
            const SizedBox(width: 8),
            Expanded(
              child: Text(repeatInstance.label,
                  softWrap: true, style: TextStyle(color: foreground)),
            )
          ]),
        ),
      ),
      sliver: SliverToBoxAdapter(
        key: appLocator<FieldContextRegistry>()
            .getOrCreateKey(repeatInstance.elementPath!),
        child: Scrollbar(
          child: RepeatTable(
            key: Key(repeatInstance.elementPath!),
            repeatInstance: repeatInstance,
          ),
        ),
      ),
    );
  }
}
