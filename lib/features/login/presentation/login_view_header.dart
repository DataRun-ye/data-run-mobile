import 'package:datarunmobile/commons/custom_widgets/connectivity_builder.dart';
import 'package:datarunmobile/commons/custom_widgets/exception_indicators/no_connection_indicator.dart';
import 'package:datarunmobile/core/app_identity.dart';
import 'package:datarunmobile/features/login/presentation/login_view.dart'
    show LoginSpacing;
import 'package:flutter/material.dart';

class LoginViewHeader extends StatelessWidget {
  const LoginViewHeader({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ConnectivityBuilder(
      // The brand: the system's mark over its name, «Datarun» in every
      // language, straight on the page, both in the page's paired colour
      // (the white mark tinted with it), as the launcher icon draws the
      // mark in one colour.
      onlineBuilder: (BuildContext, WidgetRef) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            appMarkAsset,
            key: const ValueKey('login-mark'),
            height: LoginSpacing.mark,
            color: cs.onSurface,
            colorBlendMode: BlendMode.srcIn,
            // The name under it says it.
            excludeFromSemantics: true,
          ),
          const SizedBox(height: LoginSpacing.markToName),
          Text(
            appName,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                ),
          ),
        ],
      ),
      offlineBuilder: (BuildContext, WidgetRef) => NoConnectionIndicator(),
    );
  }
}
