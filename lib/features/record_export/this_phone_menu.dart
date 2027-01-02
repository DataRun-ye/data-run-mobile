import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// What a bar's ⋮ menu offers where records are shown and shared: «مشاركة»
/// and the ⓘ's note that only this phone's records count, labelled, one
/// line each. The summary and the records table offer them alike; with
/// the server's `share` off, the ⓘ shows on the bar instead
/// ([ThisPhoneOnlyButton]). [context] is the screen's, which outlives the
/// menu: a chosen line acts in it.
PopupMenuItem<VoidCallback> shareMenuItem(BuildContext context,
        {required Key key,
        required VoidCallback onShare,
        bool enabled = true}) =>
    PopupMenuItem(
      key: key,
      value: onShare,
      enabled: enabled,
      child: ListTile(
        leading: const Icon(Icons.share_outlined),
        title: Text(S.of(context).share),
      ),
    );

/// The ⓘ's line in a bar's ⋮ menu: it opens [explainThisPhoneOnly].
PopupMenuItem<VoidCallback> thisPhoneOnlyMenuItem(BuildContext context,
        {required Key key}) =>
    PopupMenuItem(
      key: key,
      value: () => explainThisPhoneOnly(context),
      child: ListTile(
        leading: const Icon(Icons.info_outline),
        title: Text(S.of(context).summaryThisPhoneOnly),
      ),
    );

/// The ⓘ on a bar, when no menu holds it.
class ThisPhoneOnlyButton extends StatelessWidget {
  const ThisPhoneOnlyButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: S.of(context).summaryThisPhoneOnly,
        icon: const Icon(Icons.info_outline),
        onPressed: () => explainThisPhoneOnly(context),
      );
}

/// The ⓘ's note: only the records on this phone count, here and in what
/// is shared from here.
Future<void> explainThisPhoneOnly(BuildContext context) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.info_outline),
        title: Text(S.of(context).summaryThisPhoneOnly),
        content: Text(S.of(context).summaryThisPhoneOnlyDetail),
        scrollable: true,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(MaterialLocalizations.of(context).closeButtonLabel),
          ),
        ],
      ),
    );
