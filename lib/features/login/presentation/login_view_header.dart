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
      onlineBuilder: (BuildContext, WidgetRef) => Container(
        padding: const EdgeInsets.only(top: 20, bottom: 20),
        alignment: Alignment.center,
        // The brand's band: its container, the name in the paired colour
        // (it was the "on" colour painted as a background: white in the
        // light theme, black in the dark one).
        decoration: BoxDecoration(
            color: cs.primaryContainer,
            boxShadow: [
              BoxShadow(
                  offset: Offset.zero,
                  spreadRadius: 0,
                  blurRadius: .5,
                  color: cs.shadow)
            ],
            borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30))),
        // The system: its mark over its name, «Datarun» in every
        // language, both in the band's paired colour (the white mark
        // tinted with it: 3:1 or more on the band in either theme).
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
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
            const SizedBox(height: 4),
            Text(
              appName,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: cs.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
      offlineBuilder: (BuildContext, WidgetRef) => NoConnectionIndicator(),
    );
  }
}
