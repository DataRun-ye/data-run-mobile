# Scanned-code test vectors

`test-vectors.json` is a copy of the vectors that data-run-api's upload check
is tested with, so the phone and the server give the same verdict for the
same code. Each vector is `{case, input, scan?, valid, reason}`: `input` is a
stored value, `scan` the field's settings when they matter, `reason` the
problem's stable name.

- Source: `DataRun-ye/data-run-api`,
  `docs/features/scanned-code/test-vectors.json`, branch
  `feat/scanned-code-settings`, commit `59c08f8c` (2026-12-28, "test: shared
  scanned-code test vectors, checked against GS1's engine"), unchanged at
  `18f2bfb4`.
- SHA-256: `57abee6ecb2cf3c5ecea44cab058eb5f1375841ca7d8c3183e464b79f5d15cf8`.

The server's copy is the authority: when it changes, copy it again and update
the lines above. `test/features/scanned_code/scanned_code_vectors_test.dart`
runs them.
