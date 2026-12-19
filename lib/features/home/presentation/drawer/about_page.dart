import 'package:datarunmobile/data/app_about_info.provider.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The same in every language; shown left to right.
const _developerPhone = '+967-738596046';

class AboutPage extends ConsumerWidget {
  const AboutPage({super.key, required this.appAbout});

  final AppAbout appAbout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        SectionHeader(title: S.of(context).appInformation),
        AppInfoCard(
          icon: Icons.info_outline,
          title: S.of(context).appVersion,
          subtitle: '${appAbout.version} (${appAbout.buildNumber})',
        ),
        const SizedBox(height: 24),
        SectionHeader(title: S.of(context).developerInformation),
        Card(
          child: ListTile(
            isThreeLine: true,
            leading: const Icon(Icons.developer_mode),
            title: Text(S.of(context).developer),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CopyOnTap(S.of(context).developerInfoText),
                const _CopyOnTap(
                  _developerPhone,
                  textDirection: TextDirection.ltr,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A line of text that copies itself to the clipboard when tapped.
class _CopyOnTap extends StatelessWidget {
  const _CopyOnTap(this.value, {this.textDirection});

  final String value;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _copy(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(value, textDirection: textDirection),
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

class AppInfoCard extends StatelessWidget {
  const AppInfoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
      ),
    );
  }
}
