import 'package:datarunmobile/core/app_identity.dart';
import 'package:datarunmobile/data/app_about_info.provider.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The same in every language; shown left to right.
const _developerPhone = '+967-738596046';
const _programmeEmail = 'info@nmcpye.org';

/// The About card, in three titled sections:
/// - «عن التطبيق»: the app, Datarun, for the national malaria programme,
///   and its version;
/// - «للتواصل»: the programme, its email copied on a tap;
/// - «التطوير»: the developer, his phone copied on a tap, its digits left to
///   right.
/// No copy icon (the owner's choice): the line itself is the tap, and one
/// muted line under the contacts says so.
class AboutPage extends ConsumerWidget {
  const AboutPage({super.key, required this.appAbout});

  final AppAbout appAbout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        SectionHeader(title: s.about),
        Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text('$appName — ${s.nmcpYemen}'),
            // The version kept left to right in an Arabic line.
            subtitle: Text('${s.appVersion}: '
                '\u2066${appAbout.version} (${appAbout.buildNumber})\u2069'),
          ),
        ),
        const SizedBox(height: 24),
        SectionHeader(title: s.contact),
        _CopyOnTapCard(
          icon: Icons.mail_outline,
          title: s.nmcpYemen,
          value: _programmeEmail,
        ),
        const SizedBox(height: 24),
        SectionHeader(title: s.development),
        _CopyOnTapCard(
          icon: Icons.developer_mode,
          title: s.developerName,
          value: _developerPhone,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Text(
            s.aboutTapToCopy,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

/// A card that names [title] over [value], shown left to right; a tap
/// anywhere on it copies [value] to the clipboard and says so.
class _CopyOnTapCard extends StatelessWidget {
  const _CopyOnTapCard(
      {required this.icon, required this.title, required this.value});

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        // Left to right, at the line's start as the title is (an LTR text
        // starts at the left of a right-to-left line otherwise).
        subtitle: Text(value,
            textDirection: TextDirection.ltr,
            textAlign: Directionality.of(context) == TextDirection.rtl
                ? TextAlign.right
                : TextAlign.left),
        onTap: () => _copy(context),
      ),
    );
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    // In the Arabic sentence a phone's digits would show out of order
    // ("738596046-967+"); isolating the value keeps its own direction. Only
    // the message carries the marks: the clipboard gets the value as it is.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(S.of(context).copiedToClipboard('\u2068$value\u2069')),
      ));
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge,
      ),
    );
  }
}
