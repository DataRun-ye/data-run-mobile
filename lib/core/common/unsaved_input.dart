/// One rule for every edit surface (the row editor, the scan screen's row
/// sheet, typed entry): input not yet applied never goes without a
/// question, whichever way the person leaves; with nothing changed, every
/// way out closes at once. Material's full-screen dialogs ask so before a
/// discard, and Apple's sheets before a swipe takes changes away.
///
/// Each surface decides what it holds unapplied, apart from its widgets,
/// and asks [askToLeaveUnsaved], or, before «حذف الصف» takes it,
/// [askToDeleteUnsaved]. A surface whose ways out are its route's (back,
/// the scrim, a close button) wraps its content in an [UnsavedInputGuard]
/// with what it decided; a bottom sheet's route also mixes in
/// [GuardsSheetClose]. The row editor, whose back also offers «حفظ»,
/// keeps its own PopScope and asks the same question.
library;

import 'dart:async';

import 'package:datarunmobile/core/common/confirmation_service.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// The answer to [askToLeaveUnsaved].
enum LeaveUnsavedAnswer {
  /// «متابعة التعديل», a tap outside it or back: the surface stays open,
  /// its input in it.
  keepEditing,

  /// «خروج دون حفظ»: the surface closes, its input not applied.
  leave,

  /// «حفظ», where offered: the surface saves, and closes once saved.
  save,
}

/// «تغييرات غير محفوظة»: whether to leave an edit surface without applying
/// what it holds. «هل تريد الخروج دون حفظ؟», with «متابعة التعديل» and
/// «خروج دون حفظ», and «حفظ» where [canSave]. It asks over the app's whole
/// window, and returns once it has gone from it, so that the surface
/// closes after it.
Future<LeaveUnsavedAnswer> askToLeaveUnsaved(BuildContext context,
    {bool canSave = false}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = DialogRoute<LeaveUnsavedAnswer>(
    context: context,
    themes: InheritedTheme.capture(from: context, to: navigator.context),
    builder: (dialogContext) {
      final s = S.of(dialogContext);
      void answer(LeaveUnsavedAnswer answer) =>
          Navigator.pop(dialogContext, answer);
      return AlertDialog(
        title: Text(s.unsavedChangesWarning),
        content: Text(s.closeWithoutSaving),
        actions: [
          TextButton(
            onPressed: () => answer(LeaveUnsavedAnswer.keepEditing),
            child: Text(s.keepEditing),
          ),
          TextButton(
            onPressed: () => answer(LeaveUnsavedAnswer.leave),
            child: Text(s.discard),
          ),
          if (canSave)
            FilledButton(
              onPressed: () => answer(LeaveUnsavedAnswer.save),
              child: Text(s.saveAndClose),
            ),
        ],
      );
    },
  );
  final answer = await navigator.push(route);
  await route.completed;
  return answer ?? LeaveUnsavedAnswer.keepEditing;
}

/// «تغييرات غير محفوظة»: whether «حذف الصف» takes the row with an edit not
/// saved, which the delete's «تراجع» does not put back; true once «حذف».
/// «متابعة التعديل» goes back to the edit, as [askToLeaveUnsaved]'s does.
Future<bool> askToDeleteUnsaved(BuildContext context) {
  final s = S.of(context);
  return askToConfirm(
    context: context,
    title: s.unsavedChangesWarning,
    body: s.deleteRowWithoutSaving,
    confirmLabel: s.delete,
    cancelLabel: s.keepEditing,
  );
}

/// An edit surface's ways out while it holds input not applied
/// ([unsaved]): back, a tap on the scrim, Escape and a close button that
/// calls [Navigator.maybePop] ask [askToLeaveUnsaved] instead of closing;
/// «خروج دون حفظ» then closes the surface with no result. With nothing
/// unsaved, each closes at once, as without the guard. The surface's own
/// actions that apply its input close it with their result, as ever.
///
/// A close button calls [Navigator.maybePop]: [Navigator.pop] closes past
/// the guard. A bottom sheet's drag closes past it too, unless the sheet's
/// route is a [GuardsSheetClose], which asks for every pop without a
/// result; in a debug build, a guard in a sheet whose route is not fails
/// at once.
class UnsavedInputGuard extends StatefulWidget {
  const UnsavedInputGuard(
      {super.key, required this.unsaved, required this.child});

  /// Whether the surface holds input not applied, as the surface decides.
  final bool unsaved;
  final Widget child;

  @override
  State<UnsavedInputGuard> createState() => _UnsavedInputGuardState();
}

class _UnsavedInputGuardState extends State<UnsavedInputGuard> {
  /// «خروج دون حفظ» said: the route may go.
  bool _leaving = false;
  bool _asking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    assert(() {
      final route = ModalRoute.of(context);
      if (route is ModalBottomSheetRoute && route is! GuardsSheetClose) {
        throw FlutterError.fromParts([
          ErrorSummary('An UnsavedInputGuard is in a bottom sheet whose drag '
              'closes it without asking.'),
          ErrorDescription('A modal bottom sheet closes on a drag down with '
              'Navigator.pop, past the guard.'),
          ErrorHint('Open the sheet with a route that mixes in '
              'GuardsSheetClose.'),
        ]);
      }
      return true;
    }());
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
        canPop: _leaving || !widget.unsaved,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_ask());
        },
        child: widget.child,
      );

  Future<void> _ask() async {
    if (_asking || _leaving) return;
    _asking = true;
    final answer = await askToLeaveUnsaved(context);
    _asking = false;
    if (!mounted || answer != LeaveUnsavedAnswer.leave) return;
    setState(() => _leaving = true);
    // Once the PopScope, built again, lets the route go.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }
}

/// A modal bottom sheet's route whose drag down asks first, as back does,
/// where an [UnsavedInputGuard] in it holds input not applied. Flutter's
/// sheet closes on a drag down, and on its drag handle's tap by a screen
/// reader, with [Navigator.pop] (Flutter 3.44.8, material/bottom_sheet.dart
/// L367-L368, L769-L771), and no PopScope is asked. While the route would
/// not go on back ([popDisposition] is [RoutePopDisposition.doNotPop]),
/// it refuses such a pop, as a [LocalHistoryRoute] refuses one it handles
/// itself ([Route.didPop]), brings the sheet back up, and asks as back
/// does, once the pop is over. A pop with a result (the sheet's own
/// actions) goes as ever; so does a second pop while the first one's
/// question is still to come, so that a pop of several routes at once
/// ([NavigatorState.popUntil]) never stops at the sheet.
mixin GuardsSheetClose<T> on ModalBottomSheetRoute<T> {
  bool _refused = false;

  @override
  bool didPop(T? result) {
    if (result == null &&
        !_refused &&
        popDisposition == RoutePopDisposition.doNotPop) {
      _refused = true;
      controller?.forward();
      scheduleMicrotask(() {
        _refused = false;
        if (isActive) onPopInvokedWithResult(false, result);
      });
      return false;
    }
    return super.didPop(result);
  }
}
