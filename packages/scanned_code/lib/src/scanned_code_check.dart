import 'code_problem.dart';
import 'normalized_code.dart';

/// The check of a code against its field's settings, as data-run-api's
/// `ScannedCodeCheck.problemOf` makes it on upload: the code must name one
/// thing, of a level the field accepts, and, when the field lists GTINs, a
/// product among them.
abstract final class ScannedCodeCheck {
  /// The problem of [code] for a field with these settings, or null when the
  /// field accepts it.
  ///
  /// [accepts]: the levels the field accepts (`scan.accepts`); empty for
  /// both. [gtins]: the products it accepts (`scan.gtins`); null for any.
  /// They judge only a code that carries a GTIN, `(01)` or `(02)`: an SSCC
  /// alone names no product, and only its level applies.
  static CodeProblem? problemOf(
    NormalizedCode code, {
    Set<CodeLevel> accepts = const {},
    Set<String>? gtins,
  }) {
    final level = code.level;
    if (level == null) {
      return const CodeProblem(CodeProblemReason.noInstance);
    }
    if (accepts.isNotEmpty && !accepts.contains(level)) {
      return CodeProblem(
        CodeProblemReason.levelNotAccepted,
        ai: level == CodeLevel.logisticUnit ? '00' : '01',
      );
    }
    final product = code.product;
    if (gtins != null && product != null && !gtins.contains(product)) {
      return CodeProblem(
        CodeProblemReason.productNotAccepted,
        ai: code.data('01') != null ? '01' : '02',
      );
    }
    return null;
  }
}
