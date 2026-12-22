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

    // One calm colour for the whole page: the brand's container, everything
    // on it in its paired colour; no card, no band, no gradient. The fields
    // keep the theme's filled surface, so they read as the places to type.
    final onPage = cs.onPrimaryContainer;
    final helperStyle = TextStyle(color: onPage);
    return ReactiveForm(
      formGroup: _controller.form,
      child: Scaffold(
        backgroundColor: cs.primaryContainer,
        body: SafeArea(
          // Google Play's answer reaches the login too: a required update
          // declined stops it, as it stops the home; a downloaded one is
          // offered here.
          child: AppUpdateCheck(
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: ListTileTheme(
                    textColor: onPage,
                    iconColor: onPage,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const LoginViewHeader(),
                        const SizedBox(height: 32),
                        if (_practiceDayEnded) ...[
                          const PracticeDayEndedNotice(),
                          const SizedBox(height: 16),
                        ],
                        ReactiveTextField<String>(
                          onTapOutside: username.hasFocus
                              ? (event) => username.unfocus()
                              : null,
                          formControl: username,
                          keyboardType: TextInputType.number,
                          inputFormatters: digitsOnlyInputFormatters,
                          decoration: InputDecoration(
                            labelText: S.of(context).username,
                            helperText: S.of(context).digitsOnly,
                            helperStyle: helperStyle,
                            prefixIcon: Icon(Icons.person, color: cs.primary),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ReactiveTextField<String>(
                          formControl: password,
                          keyboardType: TextInputType.number,
                          inputFormatters: digitsOnlyInputFormatters,
                          obscureText: isPasswordObscured,
                          decoration: InputDecoration(
                            labelText: S.of(context).password,
                            helperText: S.of(context).digitsOnly,
                            helperStyle: helperStyle,
                            prefixIcon: Icon(Icons.lock, color: cs.primary),
                            suffixIcon: IconButton(
                              icon: Icon(
                                isPasswordObscured
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                color: cs.primary,
                              ),
                              onPressed: () => ref
                                  .read(passwordVisibilityProvider.notifier)
                                  .toggle(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const PracticeSwitch(),
                        const SizedBox(height: 24),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            LoginViewSubmitButton(
                              onPressed: _controller.userLogin,
                              label: S.of(context).login,
                            ),
                            if (AppEnvironment.isDev)
                              DemoLoginSubmitButton(
                                onPressed: _controller.demoLogin,
                                label: S.of(context).demoLogin,
                              ),
                          ],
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
              secondary: Icon(Icons.school, color: cs.onPrimaryContainer),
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
                      child: Padding(
                        key: const ValueKey('practice-explained'),
                        padding: const EdgeInsetsDirectional.only(
                            top: 4, start: 4, end: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.info_outline,
                                color: cs.onPrimaryContainer),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(s.practiceHint,
                                  style:
                                      TextStyle(color: cs.onPrimaryContainer)),
                            ),
                          ],
                        ),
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
        Icon(Icons.school, color: cs.onPrimaryContainer),
        const SizedBox(width: 12),
        Expanded(
          child: Text(S.of(context).practiceDayEnded,
              style: TextStyle(
                  color: cs.onPrimaryContainer, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
