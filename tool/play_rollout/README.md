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
the review; the priority still applies. With managed publishing on, an approved
release waits until someone presses "Publish changes" in the Play Console.

## What a rollout changes on the track

The tool writes the whole track in the edit, so check the "now" and "after
this edit" lists it prints before adding `--commit`:

- **A full rollout supersedes every earlier release on the track.** After the
  edit the track holds only the new release. The release users had until now
  stops being served, and any other draft, halted or staged release on that
  track is removed in the same edit. If one of them should stay, don't commit;
  sort it out in the Console first.
- **A staged rollout (`--rollout`)** keeps the completed release that the
  other users still get, and removes any other draft or halted release.
- **From a Console draft** the tool keeps only its name and release notes.
  Anything else set on the draft, such as country targeting, is not carried
  over.
- **If other changes are already in review,** committing cancels that review
  and sends everything for review together (Google Play's default for
  `edits.commit`).

## When Google Play wants the changes sent for review by hand

Sometimes Google Play does not send an app's changes for review on its own,
for example after a rejected update. Its API then publishes an edit only when
the commit says `changesNotSentForReview=true`: the changes then wait under
"Changes not yet sent for review" on the Console's Publishing overview page
until someone presses "Send for review". The dry run's validation does not
show this; the commit does.

This tool does not pass `changesNotSentForReview`. In that case `--commit` ends
with "Google Play refused: ..." and the tool discards the edit, so nothing is
published and the track stays as it was. What to do:

1. Do not roll the release out from the Console instead. That would fix its
   in-app update priority at 0 for good, and phones would not be required to
   update.
2. Look at the Publishing overview page.
   - If it lists changes not yet sent for review, send them (or discard the
     ones that should not go).
   - If it shows a rejection, deal with it first.
   Then run the dry run and the commit again. Google Play does not document
   whether this clears the refusal, so step 3 may still be needed.
3. If the commit is still refused, it has to be sent with
   `changesNotSentForReview=true`, which takes a change to this tool: in
   `bin/play_rollout.dart`, `api.edits.commit(packageName, editId,
   changesNotSentForReview: true)`. After that commit, press "Send for review"
   on the Publishing overview page. The release goes out with the priority
   once it is approved (and published, with managed publishing on).

## Checks

```bash
dart test      # the release plan: priority, rollout, refusals
dart analyze
```
