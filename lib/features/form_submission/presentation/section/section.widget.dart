import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/features/form_submission/presentation/field/field.widget.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_table_sliver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_sticky_header/flutter_sticky_header.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:sliver_tools/sliver_tools.dart';

class SectionWidget extends HookConsumerWidget {
  const SectionWidget({
    super.key,
    required this.element,
    this.nested = false,
  });

  final Section element;

  /// A section inside another: its header a step quieter.
  final bool nested;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final elementPropertiesSnapshot = useStream(element.propertiesChanged);

    if (!elementPropertiesSnapshot.hasData) {
      return const SliverToBoxAdapter(child: CircularProgressIndicator());
    }

    final hidden = element.elementState.hidden;

    if (hidden) {
      return const SliverToBoxAdapter();
    }

    final (background, foreground) =
        sectionHeaderColors(Theme.of(context).colorScheme, nested: nested);

    return SliverStickyHeader(
        key: appLocator<FieldContextRegistry>()
            .getOrCreateKey(element.elementPath!),
        header: PinnedBand(
          background: background,
          child: Text(element.label, style: TextStyle(color: foreground)),
        ),
        sliver: SliverPadding(
          padding: const EdgeInsets.only(top: 8),
          sliver: MultiSliver(
            pushPinnedChildren: true,
            children: buildSlivers(element.elements.values, context, ref),
          ),
        ));
  }

  List<Widget> buildSlivers(Iterable<FormElementInstance<dynamic>> elements,
      BuildContext context, WidgetRef ref) {
    // final FormInstance formInstance = ref
    //     .watch(
    //         formInstanceProvider(formMetadata: FormMetadataWidget.of(context)))
    //     .requireValue;
    final formInstance = appLocator<FormInstance>();

    return elements.map((element) {
      if (element is Section) {
        return SectionWidget(
          key: Key(element.elementPath!),
          element: element,
          nested: true,
        );
      } else if (element is RepeatSection) {
        return RepeatTableSliver(
          key: Key('${element.elementPath!}_RepeatTableSliver'),
          repeatInstance: element,
          nested: true,
        );
      } else if (element is FieldInstance) {
        return FieldWidget(
            key: formInstance.fieldKeysRegistery
                .getOrCreateKey(element.elementPath!),
            element: element);
      }
      return const SliverToBoxAdapter();
    }).toList();
  }
}

/// A section header's band and its text, from the scheme. In the light
/// theme the bar's primary, a nested section's its container; in the dark
/// one, whose primary is a bright yellow, the primary container, a nested
/// section's the highest surface container.
(Color, Color) sectionHeaderColors(ColorScheme cs, {required bool nested}) =>
    switch ((cs.brightness, nested)) {
      (Brightness.light, false) => (cs.primary, cs.onPrimary),
      (Brightness.light, true) => (cs.primaryContainer, cs.onPrimaryContainer),
      (Brightness.dark, false) => (cs.primaryContainer, cs.onPrimaryContainer),
      (Brightness.dark, true) => (cs.surfaceContainerHighest, cs.onSurface),
    };

/// A pinned band over the form (a section's or a repeat's), opaque to its
/// edge: its 2 dp inset is painted in the page's colour, so the form
/// scrolling under it never shows through, nor between two pinned bands.
class PinnedBand extends StatelessWidget {
  const PinnedBand({super.key, required this.background, required this.child});

  final Color background;
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Padding(
          padding: const EdgeInsets.all(2.0),
          child: Container(
            color: background,
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      );
}
