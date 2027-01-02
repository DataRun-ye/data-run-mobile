# Scanned-code test vectors

`test-vectors.json` is a copy of the vectors that data-run-api's upload check
is tested with, so the phone and the server give the same verdict for the
same code. Each vector is `{case, input, scan?, valid, reason}`: `input` is a
stored value, `scan` the field's settings when they matter, `reason` the
problem's stable name.

- Source: `DataRun-ye/data-run-api`,
  `docs/features/scanned-code/test-vectors.json`, branch
  `feat/scanned-code-settings`, commit `1010c3a3` (2026-12-29, "docs: AIs
  sort as text on both sides, so (240) comes before (37)"): 62 vectors.
- SHA-256: `92e1c91c783fa0f2888e9dea2515a07ec6dcd060b8894fe3b82399df14c11fb8`.

The server's copy is the authority: when it changes, copy it again and update
the lines above. `test/features/scanned_code/scanned_code_vectors_test.dart`
runs them.
