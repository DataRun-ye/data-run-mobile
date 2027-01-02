/// A scanned-code field's codes, read with GS1's Barcode Syntax Engine and
/// checked as data-run-api checks them on upload. The words are the
/// feature's glossary's (docs/features/scanned-code/CONTEXT.md in
/// data-run-api).
library;

export 'src/code_problem.dart' show CodeProblem, CodeProblemReason;
export 'src/normalized_code.dart' show CodeLevel, ElementString, NormalizedCode;
export 'src/scanned_code_check.dart' show ScannedCodeCheck;
export 'src/scanned_code_reader.dart'
    show
        CodeRead,
        CodeReading,
        CodeRefused,
        EngineUnavailable,
        NotGs1Symbol,
        ScannedCodeReader,
        ScannedSymbol,
        SymbolRead,
        SymbolReading,
        Symbology;
