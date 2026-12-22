import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/update/app_update_check.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/data/password_visibility.provider.dart';
import 'package:datarunmobile/di/app_environment.dart';
import 'package:datarunmobile/features/login/application/login_controller.dart';
import 'package:datarunmobile/features/login/presentation/demo_login_submit_button.dart';
import 'package:datarunmobile/features/login/presentation/login_view_header.dart';
import 'package:datarunmobile/features/login/presentation/login_view_submit_button.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:stacked_services/stacked_services.dart';
import 'package:datarunmobile/core/util/latin_digits_input_formatter.dart';

/// The login's measures, on Material 3's 4/8 dp grid. The page holds four
/// groups, top to bottom: the brand (the mark over «Datarun»), the fields,
/// practice (its switch and what it means), the button. The space between
/// two groups is wider than the space inside one.
abstract final class LoginSpacing {
  /// The page's margin on every side, and the least space above and below
  /// the content when it is centred.
  static const double page = 24;

  /// The content's widest: one column, centred on a tablet.
  static const double maxWidth = 400;

  /// The mark's box (the asset has margins: the mark itself is 823/966 of
  /// it, 75 dp).
  static const double mark = 88;

  /// The mark to «Datarun», inside the brand.
  static const double markToName = 8;

  /// The brand to what follows it: the first field, or the practice-ended
  /// notice when it shows.
  static const double brandToForm = 48;

  /// Inside a group: field to field.
  static const double insideGroup = 16;

  /// Between groups: the notice to the fields, the fields to practice,
  /// practice to the button.
  static const double betweenGroups = 24;

  /// An icon to its text: a list tile's title gap (Material 3's 16), so
  /// the texts under the switch start where its word starts.
  static const double iconToText = 16;

  /// The button's least height.
  static const double button = 48;
}

/// The login's one button, while it cannot be pressed (the fields not yet
/// valid, or no connection): the primary pair at low emphasis, in its own
/// hue rather than Material's grey: its fill is the primary at 12 % over
/// the page (Material's disabled container opacity), its label the primary
/// at 75 % over that fill, which reads 4.8:1 or more for every seed in both
/// themes. Both are opaque, so a test measures them as painted.
abstract final class LoginButtonColors {
  static Color disabledFill(ColorScheme cs) =>
      Color.alphaBlend(cs.primary.withValues(alpha: 0.12), cs.surface);

  static Color disabledLabel(ColorScheme cs) => Color.alphaBlend(
      cs.primary.withValues(alpha: 0.75), disabledFill(cs));
}

class LoginView extends ConsumerStatefulWidget {
  const LoginView({super.key, this.onResult});

  final Function(bool didLogin, UserSession? context)? onResult;

  @override
  ConsumerState<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends ConsumerState<LoginView> {
  late final LoginController _controller = LoginController(
    authManager: appLocator<AuthManager>(),
    navigationService: appLocator<NavigationService>(),
    syncMetadata: appLocator<SyncMetadataRepository>(),
  );
  late final bool _practiceDayEnded =
      appLocator<AuthManager>().practiceDayEnded;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPasswordObscured = ref.watch(passwordVisibilityProvider);
    final username =
        _controller.form.control('username') as FormControl<String>;
    final password =
        _controller.form.control('password') as FormControl<String>;
    final cs = Theme.of(context).colorScheme;
    final s = S.of(context);

    // One calm page, the theme's surface, as every other page of the app:
    // no card, band, gradient or box. The brand is drawn in the page's
    // paired colour; the button is the one thing in the brand's colour.
    return ReactiveForm(
      formGroup: _controller.form,
      child: Scaffold(
        backgroundColor: cs.surface,
        body: SafeArea(
          // Google Play's answer reaches the login too: a required update
          // declined stops it, as it stops the home; a downloaded one is
          // offered here.
          child: AppUpdateCheck(
            // The content sits centred as one block on a tall screen; on a
            // short one, or with the keyboard up, it scrolls, from anywhere
            // on the page.
            child: LayoutBuilder(
              builder: (context, viewport) => SingleChildScrollView(
                padding: const EdgeInsets.all(LoginSpacing.page),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                      minHeight: viewport.maxHeight - 2 * LoginSpacing.page),
                  child: Center(
                    child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(maxWidth: LoginSpacing.maxWidth),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const LoginViewHeader(),
                          const SizedBox(height: LoginSpacing.brandToForm),
                          if (_practiceDayEnded) ...[
                            const PracticeDayEndedNotice(),
                            const SizedBox(height: LoginSpacing.betweenGroups),
                          ],
                          // The fields, as the app's fields everywhere:
                          // the theme's. Digits only: the number keyboard
                          // says so, and the formatter keeps to it.
                          ReactiveTextField<String>(
                            onTapOutside: username.hasFocus
                                ? (event) => username.unfocus()
                                : null,
                            formControl: username,
                            keyboardType: TextInputType.number,
                            inputFormatters: digitsOnlyInputFormatters,
                            decoration: InputDecoration(
                              labelText: s.username,
                              prefixIcon: const Icon(Icons.person),
                            ),
                          ),
                          const SizedBox(height: LoginSpacing.insideGroup),
                          ReactiveTextField<String>(
                            formControl: password,
                            keyboardType: TextInputType.number,
                            inputFormatters: digitsOnlyInputFormatters,
                            obscureText: isPasswordObscured,
                            decoration: InputDecoration(
                              labelText: s.password,
                              prefixIcon: const Icon(Icons.lock),
                              suffixIcon: IconButton(
                                icon: Icon(isPasswordObscured
                                    ? Icons.visibility
                                    : Icons.visibility_off),
                                onPressed: () => ref
                                    .read(passwordVisibilityProvider.notifier)
                                    .toggle(),
                              ),
                            ),
                          ),
                          const SizedBox(height: LoginSpacing.betweenGroups),
                          const PracticeSwitch(),
                          const SizedBox(height: LoginSpacing.betweenGroups),
                          FilledButtonTheme(
                            data: FilledButtonThemeData(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(
                                    LoginSpacing.button),
                                disabledBackgroundColor:
                                    LoginButtonColors.disabledFill(cs),
                                disabledForegroundColor:
                                    LoginButtonColors.disabledLabel(cs),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                LoginViewSubmitButton(
                                  onPressed: _controller.userLogin,
                                  label: s.login,
                                ),
                                if (AppEnvironment.isDev) ...[
                                  const SizedBox(
                                      height: LoginSpacing.insideGroup),
                                  DemoLoginSubmitButton(
                                    onPressed: _controller.demoLogin,
                                    label: s.demoLogin,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// «تدريب»: its icon, its word and its switch; practice is the exception,
/// so what it means («تدرّب دون التأثير…») slides in under the switch only
/// once it is on, as plain text on the page (no box), and slides away when
/// it is off, never in one jump. A screen reader hears it with the switch,
/// on or off.
class PracticeSwitch extends StatelessWidget {
  const PracticeSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final cs = Theme.of(context).colorScheme;
    return ReactiveValueListenableBuilder<bool>(
      formControlName: 'practice',
      builder: (context, control, _) {
        final on = control.value ?? false;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ReactiveSwitchListTile(
              formControlName: 'practice',
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.school),
              // The explanation merges into the switch's one node.
              title: Semantics(hint: s.practiceHint, child: Text(s.practice)),
            ),
            AnimatedSize(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              alignment: AlignmentDirectional.topCenter,
              child: !on
                  ? const SizedBox(width: double.infinity)
                  : ExcludeSemantics(
                      child: Row(
                        key: const ValueKey('practice-explained'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline),
                          const SizedBox(width: LoginSpacing.iconToText),
                          Expanded(
                            child: Text(s.practiceHint,
                                style: TextStyle(color: cs.onSurfaceVariant)),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// Tells the user why the login screen appeared: the practice session ended
/// with its day, so the next login is real unless Practice is switched on.
/// Plain text on the page, in its paired colour, no box.
class PracticeDayEndedNotice extends StatelessWidget {
  const PracticeDayEndedNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        const Icon(Icons.school),
        const SizedBox(width: LoginSpacing.iconToText),
        Expanded(
          child: Text(S.of(context).practiceDayEnded,
              style:
                  TextStyle(color: cs.onSurface, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
