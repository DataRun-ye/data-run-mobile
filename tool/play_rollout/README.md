# Play rollout with an in-app update priority

The app requires an update before it can be used when Google Play reports the
new release with in-app update priority 4 or more
(`lib/core/update/app_update_check.dart`). The Play Console cannot set that
priority: only the Google Play Developer API can, and only when the release is
rolled out. A release rolled out from the Console has priority 0 for good, so
roll the release out with this tool instead of the Console's "Start rollout"
button.

The tool:

1. opens an edit of the app on Google Play;
2. uploads the app bundle, when `--aab` is given;
3. shows the track's releases;
4. sets the release for `--version-code` to roll out with the priority
   (default 4) to everyone (or to `--rollout` of users), keeping a Console
   draft's name and release notes;
5. asks Google Play to validate the edit and shows the result;
6. publishes it only with `--commit`; otherwise it discards the edit, and
   nothing changes on Google Play.

It refuses a version code that is already rolled out, since its priority can no
longer change.

## Before the first run

- A Google Cloud service account linked to the Play Console account, with
  permission to release to production for `org.datarun.app` (Play Console:
  Users and permissions), and the Google Play Android Developer API enabled
  in its Cloud project.
- Its JSON key file, kept by its owner outside this repository. The tool reads
  it from the path you give and keeps it in memory only: it never writes,
  copies or prints it.
- The Dart SDK (it comes with Flutter). Once, from this folder:

  ```bash
  dart pub get
  ```

## Running it

From this folder (`tool/play_rollout`), for 6.1.3+58:

```bash
# 1. Dry run: validates on Google Play, then discards. Nothing is published.
dart run bin/play_rollout.dart \
  --service-account /path/to/play-service-account.json \
  --version-code 58

# 2. The same command with --commit publishes it.
dart run bin/play_rollout.dart \
  --service-account /path/to/play-service-account.json \
  --version-code 58 --commit
```

The key's path can also come from the environment instead of
`--service-account`:

```bash
export PLAY_SERVICE_ACCOUNT_JSON=/path/to/play-service-account.json
dart run bin/play_rollout.dart --version-code 58
```

Where the bundle comes from:

- **Uploaded in the Play Console** as a draft production release (upload the
  `.aab`, add the release notes, save, do not roll out): run as above.
- **Uploaded by the tool:** add `--aab` and a name, for example
  `--aab ../../build/app/outputs/bundle/release/app-release.aab
  --release-name "6.1.3"`. The bundle must be signed with the upload key.
  A dry run uploads it into the discarded edit too.

Other options: `--track` (default `production`), `--priority` (0 to 5, default
4), `--rollout 0.2` for a staged rollout to 20% of users, `--package` (default
`org.datarun.app`). `--help` lists them.

If the app's publishing needs review, Google Play publishes the release after
the review; the priority still applies.

## Checks

```bash
dart test      # the release plan: priority, rollout, refusals
dart analyze
```
