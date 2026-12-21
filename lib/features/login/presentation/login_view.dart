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

    return ReactiveForm(
      formGroup: _controller.form,
      child: Scaffold(
        body: SafeArea(
          // Google Play's answer reaches the login too: a required update
          // declined stops it, as it stops the home; a downloaded one is
          // offered here.
          child: AppUpdateCheck(
            // The brand's container fading to the page's surface, in either
            // theme (the strong primary against its "on" colour glared in
            // the dark one).
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [cs.primaryContainer, cs.surface],
                ),
              ),
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Card(
                    elevation: 8,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 30,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const LoginViewHeader(),
                          const SizedBox(height: 40),
                          if (_practiceDayEnded) ...[
                            const PracticeDayEndedNotice(),
                            const SizedBox(height: 16),
                          ],
                          Text(
                            S.of(context).login,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  color: cs.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 24),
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
                          const SizedBox(height: 16),
                          Wrap(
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
      ),
    );
  }
}

/// «تدريب»: its icon, its word and its switch; practice is the exception,
/// so what it means («تدرّب دون التأثير…») slides in under the switch only
/// once it is on, in the scheme's soft tertiary pair, and slides away when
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
              secondary: Icon(Icons.school, color: cs.primary),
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
                      child: Container(
                        key: const ValueKey('practice-explained'),
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: cs.tertiaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.info_outline,
                                color: cs.onTertiaryContainer),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(s.practiceHint,
                                  style:
                                      TextStyle(color: cs.onTertiaryContainer)),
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
/// In the theme's tertiary container and its paired colour.
class PracticeDayEndedNotice extends StatelessWidget {
  const PracticeDayEndedNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.tertiaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.school, color: cs.onTertiaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(S.of(context).practiceDayEnded,
                style: TextStyle(color: cs.onTertiaryContainer)),
          ),
        ],
      ),
    );
  }
}
