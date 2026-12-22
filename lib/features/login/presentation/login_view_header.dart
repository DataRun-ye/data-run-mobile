import 'package:datarunmobile/commons/custom_widgets/connectivity_builder.dart';
import 'package:datarunmobile/commons/custom_widgets/exception_indicators/no_connection_indicator.dart';
import 'package:datarunmobile/core/app_identity.dart';
import 'package:flutter/material.dart';

class LoginViewHeader extends StatelessWidget {
  const LoginViewHeader({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ConnectivityBuilder(
      // The system: its mark over its name, «Datarun» in every language,
      // straight on the page's one colour (no band), both in the page's
      // paired colour (the white mark tinted with it: 3:1 or more).
      onlineBuilder: (BuildContext, WidgetRef) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            appMarkAsset,
            key: const ValueKey('login-mark'),
            height: 88,
            color: cs.onPrimaryContainer,
            colorBlendMode: BlendMode.srcIn,
            // The name under it says it.
            excludeFromSemantics: true,
          ),
          const SizedBox(height: 8),
          Text(
            appName,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: cs.onPrimaryContainer,
                ),
          ),
        ],
      ),
      offlineBuilder: (BuildContext, WidgetRef) => NoConnectionIndicator(),
    );
  }
}
