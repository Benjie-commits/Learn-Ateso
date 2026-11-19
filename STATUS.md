# Learn Ateso — Build Status

_Last updated: 2026-10-27_

## Theme + trail audit pass (2026-11-13)

Audited the Stage 1 theme and lesson trail against the follow-up spec and
closed the gaps (tests only — **not re-verified on a device this pass**):

- `AppSemanticColors` `ThemeExtension` (success/onSuccess/warning/onWarning,
  light + dark; `context.semanticColors`). Added themes for filled/outlined/
  text buttons, input focus/error borders, dialogs, bottom sheets, snackbars,
  dividers, progress indicators, segmented buttons. Card color is now a token
  (`surfaceContainerLowest`) instead of `Colors.white`.
- Contrast test found light-mode cream-on-terracotta at ~3.2:1 (below AA);
  light `tertiary` is now a deeper terracotta `#9C4F2E`. Brand terracotta is
  unchanged in `AppPalette` and dark mode.
- Trail: tapping a locked lesson/milestone now explains the prerequisite
  (snackbar); node semantics include the lesson title; unit cards show a
  progress bar; a completed unit previews the next one.
- New tests: `test/core/theme/app_theme_test.dart` (AA contrast for 10 role
  pairs x 2 themes, persistence across provider restarts, Light/Dark/System
  switching incl. live device-brightness changes) and
  `test/features/lesson_list/lesson_trail_test.dart`.
- Not done: per-lesson topic illustrations (no verified art assets exist);
  reduced-motion handling (`ExpansionTile` animation is not gated on it).
- `test/widget_test.dart` fails unless run with `--dart-define=USE_FIREBASE=false`
  (the app defaults to real Firebase, which the test never initialises).

## Unit reviews + placement-test rework (2026-10-27, same session, continued further)

Stage 3 of the redesign roadmap: `lib/models/unit.dart`'s own comment flagged
"no separate progress model for a Unit yet" — this closes that gap.

- **Unit reviews**: new `UnitProgress` model (`reviewPassed`,
  `bestScorePercent`, `lastAttempt` snapshot) and
  `ProgressRepository.watchUnitProgress`/`recordUnitReviewResult`
  (idempotent via `transactionId`, same pattern as `recordLessonCompletion`;
  a later lower-scoring retake never revokes an earlier pass). Review
  questions are **assembled, not authored**: `buildUnitReviewQuestions`
  (`lib/features/unit_review/unit_review_builder.dart`) pulls 2 existing quiz
  questions from each lesson in the unit (capped at 12) via the content
  repository's existing `getLessonContent` — no new content model, no new
  Firestore collection for review *content*. New `UnitReviewScreen`/
  `UnitReviewResultScreen`, hidden-until-submit like the skip test.
- **Placement/skip test reworked** to match: `recordAptitudeTestResult` now
  takes `correctCount`/`totalCount`/`transactionId` and grades against the
  shared `passingScoreRatio` (0.8) instead of a separate raw-count
  threshold, gained the same idempotency guard `recordLessonCompletion` has
  (it had none before), and keeps a `lastAttempt` snapshot on
  `LevelProgress` ("snapshot preservation").
- **Draft/resume**: new `LocalAttemptDraftRepository` (SharedPreferences,
  same style as `LocalDownloadRepository`) saves in-progress answers on
  every tap and clears them on submit. Both the unit review and skip test
  now survive being backed out of mid-attempt — or the app being killed
  entirely — and resume at the exact question. Verified on-device: answered
  through Question 2/6, force-relaunched the app via a fresh `flutter run`,
  reopened the review, and it resumed at Question 2/6 with the first
  answer intact.
- **Lesson trail hook**: `LessonTrail`'s end-of-unit milestone is now
  tappable once every lesson is done — "tap to take the unit review" — and
  shows a distinct "Unit review passed ✓" state once passed, instead of the
  previous static "Unit complete" text.
- **Pathway unlock scaffolding**: new `Pathway` model + `kPathways`
  (Everyday, Healthcare) and a `PathwaysScreen`, locked until Unit 8's
  review is passed (`isPathwayUnlocked`, a pure function, unit-tested
  directly). No Everyday/Healthcare lesson content exists anywhere in this
  repo, so the unlocked state shows an honest "no lessons yet — content
  gap" message rather than inventing any — same tone as the existing empty
  "Introducing yourself" unit. Reachable via a new "Pathways" card at the
  top of the lesson list.
- New `firestore.rules` block for `users/{uid}/unitProgress/{document=**}`
  (owner read/write, same pattern as `levelProgress`) — **needs
  `firebase deploy --only firestore:rules` from the user**, same recurring
  deploy-blocker pattern as every other Firestore change this session.
- **Found and fixed a real pre-existing bug while verifying this live**:
  `SkipTestScreen`/`UnitReviewScreen`'s submit handler had no error
  handling at all (same bug class already fixed once this session for
  `lesson_complete_screen.dart`). Reproduced it live — the undeployed
  `unitProgress` rule caused a genuine `PERMISSION_DENIED`, and with no
  catch, the screen hung on a spinner forever. Fixed both screens with the
  same try/catch + "Could not save your result... your answers are still
  here" pattern already established in `lesson_complete_screen.dart`, with
  the draft deliberately left in place on failure so retrying doesn't lose
  answers. Verified on-device: reproduced the hang, confirmed the fix turns
  it into a clean, recoverable error with the draft intact.
- Verified on-device end-to-end against the real Firebase backend: created
  a real account, completed all 3 lessons of Unit 1 (6/6 each), watched the
  milestone become tappable with the correct copy, opened the unit review
  (6 assembled questions, 2 per lesson, hidden-until-submit), answered
  through to the end, submitted, and hit the documented-and-expected
  `PERMISSION_DENIED` (rules not yet deployed) — confirmed as a clean error
  screen rather than a hang. Pathways screen verified locked pre-Unit-8;
  the unlock *rule* itself is unit-tested rather than click-through
  verified, since clearing 29 real lessons to reach Unit 8 in one session
  isn't practical — documented honestly rather than claimed as fully
  manually verified.
- 111 tests passing (101 + 10 new: `buildUnitReviewQuestions` assembly/cap/
  empty-unit, `LocalAttemptDraftRepository` save/load/clear/isolation,
  `isPathwayUnlocked`, plus reworked/idempotent aptitude-test and new
  unit-review-result tests across both backends), analyzer clean.

## Username uniqueness (2026-10-27, same session, continued further)

Spec section 12: "allow 3-20 characters using letters, numbers, and
underscores. Enforce case-insensitive uniqueness on the backend... Keep
display name separate from private internal account ID. Changing a username
updates the visible name across Profile and the leaderboard without changing
the account ID." Implemented across both backends:

- New `lib/core/username_validation.dart` — the `3-20 chars, letters/numbers/
  underscores` shape regex plus a small reserved-word blocklist (admin,
  support, official, ateso, ...) for "block abusive/impersonating usernames."
  No slur/profanity list is included — that needs a maintained, reviewed
  word list, not one invented for this pass; flagged rather than silently
  assumed covered.
- `AuthRepository` gained `changeUsername(String newUsername)`. Both
  `FakeAuthRepository` (in-memory `lowercased-name -> uid` map) and
  `FirebaseAuthRepository` (new top-level `usernames/{lowercasedName}`
  Firestore collection holding just `{uid}`) now claim a username on
  `signUp`/`upgradeGuestToFullAccount` and release+reclaim it on
  `changeUsername`, throwing if the shape is invalid or the name is already
  held by someone else. Documented in code as a practical check-then-claim,
  not a cross-document atomic guarantee — there's a narrow race window on
  simultaneous signups for the same name, acceptable at this app's scale.
- `firestore.rules` gained a `usernames/{usernameId}` match block (public
  read so availability can be checked pre-signup; write/delete restricted to
  the uid the doc names) — **needs `firebase deploy --only firestore:rules`
  from the user**, alongside the still-undeployed `contentReports` and
  `rewardTransactions` rules from earlier this session. Three rules changes
  are now pending one deploy.
- UI: `signup_screen.dart` and `guest_upgrade_screen.dart`'s "Name" field is
  now labeled "Username" with the shape validator wired in. Profile's
  `_IdentityHeader` (village_view.dart) makes the username tappable (pencil
  icon) for non-guest users, opening a new `username_editor.dart` dialog
  that calls `AuthProvider.changeUsername` and surfaces shape/uniqueness
  errors inline.
- 90 tests passing (83 + 7 new: shape rejection, case-insensitive collision,
  and changeUsername claim/release across both the fake and Firestore
  implementations), analyzer clean.
- **Found and fixed a third real pre-existing bug** while verifying this on
  real Firebase: a freshly signed-up user's Profile showed a blank username
  instead of the one they just typed. Root cause: `AuthProvider.signUp`
  relied on the `authStateChanges` stream to populate `_user`, but that
  stream's Firestore-hydration read can land before `signUp`'s own
  `users/{uid}` doc write (containing `name`) has been committed — a race,
  not a deploy issue. Same class of bug already fixed for
  `upgradeGuestToFullAccount` earlier this session; fixed the same way:
  `AuthProvider.signUp` now assigns `_user` directly from the repository's
  return value (built from the name just passed in) instead of waiting on
  the stream. Verified on real Firebase: reproduced the blank-username bug
  live, confirmed the fix, then exercised the full loop end-to-end —
  signup with a new username, change-username dialog (prefilled, saves,
  updates Profile live), and re-signup with the now-released old username
  succeeding while the rules correctly reject collisions — no
  `PERMISSION_DENIED` anywhere, confirming the deployed `usernames` rule
  works.

## Rewards-ledger idempotency (2026-10-27, same session, continued further)

Spec section 10: "every reward transaction must have a unique, stable ID and
be idempotent across offline synchronization and retries." Implemented:

- `LessonSessionProvider` gained `attemptId` — a UUID generated fresh every
  `loadLesson()` call (i.e. every time a lesson is opened or replayed) and
  held stable for that attempt's lifetime. `WordMatchGameScreen` gained the
  same pattern per game session.
- `ProgressRepository.recordLessonCompletion`/`recordMiniGameScore` both now
  require a `transactionId`. Both implementations (fake and Firestore) check
  a transaction marker before applying any mutation and write it only after
  the mutation succeeds — calling either method again with the same
  `transactionId` (a retried network call) is a verified no-op that returns
  the original result instead of re-awarding points/streak/quest progress.
  Firestore backs this with a new `users/{uid}/rewardTransactions/{id}`
  subcollection (`firestore.rules` updated — **needs
  `firebase deploy --only firestore:rules` from the user**, same recurring
  deploy-blocker pattern as the `contentReports` and other rules changes
  this session). Documented as a practical check-then-act guard (safe for
  this app's actual retry pattern: one client retrying its own failed call
  sequentially), not a single atomic Firestore transaction spanning every
  document touched — that distinction is called out in code comments rather
  than silently overclaimed.
- **Found and fixed a second real pre-existing bug** while verifying this on
  real Firebase: `lesson_complete_screen.dart`'s `_complete()` had no error
  handling at all around the `recordLessonCompletion` call. Reproduced it
  live — the undeployed `rewardTransactions` rule caused a genuine
  `PERMISSION_DENIED`, and because nothing caught it, the screen was left
  spinning forever with `_isSaving: true` and no way out except force-
  closing the app. Fixed by wrapping `_complete()` in try/catch with a new
  failure state: a clear "Could not save your result" screen (themed error
  icon, honest copy, "nothing has been lost") with a working "Try again"
  button that safely retries the same `transactionId`. Verified on-device:
  reproduced the exact hang, confirmed the fix turns it into a clean,
  recoverable error screen instead.
- 83 tests passing (80 + 3 new idempotency regression tests — one per
  backend plus a duplicate-mini-game-score check — using a reward-free
  no-op-retry assertion), analyzer clean.

## Downloads overhaul (2026-10-27, same session, continued further)

Picked up the Downloads feature next (spec section 17), scoped to what's
realistic for this app's actual storage medium — small per-level JSON blobs
in `shared_preferences`, not large media files. Implemented, not a partial
stub:

- **Real storage size estimates**: `DownloadRepository` gained
  `getDownloadedSizeBytes()`; `LocalDownloadRepository` now measures the
  actual encoded byte size of what it writes and persists it alongside each
  download. Downloads screen shows a real overall total ("Downloaded: About
  11 KB") and a real per-level size, both labeled "Estimated" per spec,
  using a friendly rounded formatter (`lib/core/format_bytes.dart`).
- **Removal confirmation dialog**: tapping remove previously deleted a
  download immediately with no confirmation at all — a direct violation of
  spec section 17 ("never remove without confirmation"). Now shows the item
  name, real size, and an explanation, with explicit Cancel/Remove buttons.
- **Cancel an in-progress download**: a cancel (×) button appears next to
  the spinner while a level is downloading. Cancelling is cooperative and
  safe by construction — all network fetches happen in memory before
  anything is written to local storage, so cancelling just discards the
  in-memory result instead of needing to clean up partial files.
- **Post-download verification**: after writing, the provider re-reads the
  download back and confirms every lesson and its content round-trips
  before marking the level "available offline." A download that fails this
  check is torn back out (not left half-persisted) and shown as "Needs
  repair" with a manual retry, never silently treated as complete.
- **Failure cleanup**: `LocalDownloadRepository.downloadLevel` now cleans up
  any partially-written keys if a write throws partway through, so a failed
  download can never be served by `getCachedLessons`/`getCachedLessonContent`
  as if it were real.
- Explicitly **not** attempted this pass, and why: device-free-space
  warnings before downloading (spec section 17) would need a native storage
  plugin, which is new-dependency risk for a scenario that can't really
  occur with this app's current content size (lessons are KB-scale JSON,
  not media files) — spec itself allows "if the OS cannot provide available
  storage, say so," which the current honest "Estimated" labeling already
  satisfies without a plugin. Cultural Challenges and Shared Files sections
  don't apply — no such content models exist yet.
- Verified on-device end-to-end: downloaded Level 1, saw a real "About 11
  KB" total and per-level size, triggered the cancel button mid-download
  (confirmed via the active-download row), and confirmed the removal
  dialog shows the correct name/size with working Cancel/Remove.
- 80 tests passing (75 + 5 new: 2 `LocalDownloadRepository` size tests, 3
  `DownloadsProvider` tests for download/cancel/remove), analyzer clean.

## Stage 2+ continued progress (2026-10-27, same session)

Kept going past the first Stage 2 pass per explicit "keep going" instruction.
Done and verified on-device against the real Firebase backend:

- **Help & Support** (`lib/features/hub/help_support_screen.dart`, spec
  section 14): real explanatory content for lessons/placement
  tests/downloads/progress/settings/content-gaps, reachable from Settings,
  plus a "Report a problem" card reusing `ReportIssueButton` for general
  (non-question-specific) feedback.
- **Avatar gallery** (spec section 12): `AppUser` gained `avatarId`;
  `AuthRepository` gained `updateAvatar()` (both Firebase and fake
  implementations); 8 preset avatars (`lib/core/avatars.dart`) — **no
  illustrated artwork exists in the project**, so these are simple
  icon+palette-color combinations, explicitly flagged in code as a
  placeholder pending real art, not a claim of final illustrated assets.
  New identity header on the Profile tab (avatar + name + streak/points) and
  a tap-to-open avatar-picker bottom sheet. Verified on-device: created a
  real account, opened the picker, changed avatar, saw it update
  immediately and persist.
- **Found and fixed a real pre-existing bug while verifying the avatar
  feature** (unrelated to avatars themselves): after a guest successfully
  upgraded to a full account, `AuthProvider` kept reporting `isGuest: true`
  — Profile/Downloads/Settings stayed behind the guest gate until the app
  was restarted. Root cause: `AuthProvider.upgradeGuestToFullAccount` relied
  entirely on `authStateChanges()` to push the updated user, but
  `linkWithCredential` (same uid, same underlying `FirebaseAuth` user
  instance) doesn't reliably re-fire that stream. Fixed by applying the
  repository's returned user directly, same pattern now used by
  `changeAvatar`. Two regression tests added using a repository stub whose
  stream deliberately never re-fires (the existing `FakeAuthRepository`
  always re-fires on change, so it couldn't have caught this). Verified
  on-device end-to-end: guest → "Create account" → Profile unlocked
  immediately, no restart needed.
- 75 tests passing (70 + 5 new: 2 avatar-repository tests, 1 content-report
  general-feedback path implicitly covered by existing report tests, 2
  `AuthProvider` regression tests), analyzer clean.

**Not done yet** (still deferred to later roadmap stages): content-version/
draft/snapshot backbone, Everyday/Healthcare pathways, rewards-ledger
idempotency (transaction IDs), daily-quest/weekly-challenge redesign,
username uniqueness enforcement (spec section 12 — `name` is still a
free-text field with no uniqueness check; avatar selection is done but
username rules are a separate, larger piece deliberately not attempted this
pass), Downloads overhaul, reminders (deliberately not started — a
preference UI that saves a reminder time but never actually fires a
notification would be exactly the "decorative, appears functional but does
nothing" pattern the spec explicitly forbids; real delivery needs a
notification plugin, which is a focused follow-up, not a partial one).

## Stage 2 progress (2026-10-27, same session as Stage 1)

Picked up immediately after Stage 1 per explicit instruction to keep going
through the roadmap. Done and verified on-device against the real Firebase
backend (not just the fake one):

- **Approved logo wired in**: the user supplied `Community Sunrise Landscape
  Emblem.png` at the project root (a sun + two-people emblem already in the
  approved palette). Copied into `assets/branding/logo_symbol.png`,
  registered in `pubspec.yaml`. Used as the real Android app icon via
  `flutter_launcher_icons` (`dart run flutter_launcher_icons`, regenerated
  the `mipmap-*/ic_launcher.png` set) and as the full logo (symbol + "Learn
  Ateso" wordmark) on the onboarding screen, replacing the old generic
  `Icons.translate` placeholder. Verified on-device: real icon shows on the
  launcher/splash and the onboarding screen.
- **Lesson scoring now actually enforces the 80% pass threshold** (it
  didn't before — a lesson completed and awarded points/puzzle pieces at
  *any* score, including 0%). `ProgressRepository.recordLessonCompletion`
  now takes `correctCount`/`totalCount`, returns a `LessonCompletionResult`
  (passed/score/points), and only adds the lesson to `completedLessonIds`
  (unlocking the next lesson, revealing a puzzle piece, awarding points) on
  a pass. `LevelProgress` gained `bestScorePercentByLesson` so best score
  survives a later worse replay — spec: "a replay with a lower score must
  never revoke an earlier pass." Points are now a fixed `lessonPassPoints`
  (15) per pass regardless of score magnitude (previously scaled with score,
  violating "a higher score does not earn a higher reward"), and are awarded
  on every passing replay, not just the first. Streak still advances on a
  *failed* attempt too ("completing at least one lesson qualifies the day,
  whether passed or failed"). Found and fixed a real pre-existing bug while
  writing the streak-on-fail test: a brand-new user's very first attempt
  never counted as day 1, because the lazy-init default for `lastActive` is
  "now" at init time, making the diff-based new-day check always read ~0h on
  first use — fixed by checking whether the user had any prior progress
  record at all, in both the fake and Firestore repositories.
  `lesson_complete_screen.dart` now shows a real pass/fail screen with score,
  "Try again" (re-enters the same lesson directly), and — on a pass with
  missed questions — "Practise N missed questions" leading to a new unscored
  `MissedQuestionsPracticeScreen`. Verified on-device end-to-end: deliberately
  failed a lesson at 4/6 (67%), saw the correct fail screen, tapped "Try
  again," landed back in the same lesson cleanly.
- **Flashcard-only unscored practice mode** added (spec section 8): a
  "Flashcards" entry point on the lesson-intro/vocabulary screen opens a new
  `FlashcardPracticeScreen` (tap-to-reveal cards, Previous/Next, explicitly
  labeled "unscored", no repository calls at all). Verified on-device.
- **Content issue reporting** ("Report an issue", spec section 9) added:
  new `ContentReport` model/repository (Firestore + fake), a reusable
  `ReportIssueButton` (flag icon → reason + optional note bottom sheet, no
  name/email required, works for guests), wired into the quiz and skip-test
  screens. New `firestore.rules` entry (create-only, fixed field set, no
  read/update/delete from the app) — **needs
  `firebase deploy --only firestore:rules` run by the user**, same
  deploy-blocker pattern as prior Firestore rules changes; confirmed via
  on-device logcat that the write path is correct and currently blocked by
  the undeployed rule (`PERMISSION_DENIED`), and added a try/catch so a
  failed submission now shows an error snackbar instead of silently
  swallowing the exception.
- 70 tests passing (63 + 7 new: content-report repo test, plus pass/fail/
  streak/best-score/replay tests for the scoring rework), analyzer clean.

**Not done yet** (deferred to later roadmap stages, see
`C:\Users\Benjamin\.claude\plans\binary-napping-eclipse.md`): content-version/
draft/snapshot backbone for unit reviews, Everyday/Healthcare pathways,
rewards-ledger idempotency (transaction IDs), daily-quest/weekly-challenge
redesign, Profile/avatar rebuild, leaderboard opt-in rules, Downloads
overhaul, reminders/Help & Support. Also not yet done: unifying scoring
across sentence-building/dialogue exercises with the quiz (today only the
quiz portion counts toward the 80% pass threshold; sentence building and
conversation practice remain supplementary/ungraded, flagged as a scope cut
rather than silently expanded).

## Redesign in progress (Stage 1 of a multi-stage roadmap)

A full-scope product redesign spec was handed down (new brand/design system,
5-tab nav, 8-unit curriculum, pathways, draft/versioning workflows, rewards
ledger overhaul, downloads overhaul, etc.) — too large for one session. The
staged roadmap lives in `C:\Users\Benjamin\.claude\plans\binary-napping-eclipse.md`.
**Stage 1 (design system, nav, curriculum mapping) plus two follow-up
additions (lesson-trail redesign, app-wide theme audit) are done and verified
on-device** (2026-10-27):

- **Brand design system**: `lib/core/theme/app_theme.dart` rewritten with the
  approved palette (forest green `#315C46`, warm cream `#F6F0E4`, sunshine
  gold `#E7B64A`, terracotta `#C87552`, deep charcoal `#29332D`) as explicit
  light/dark `ColorScheme`s (not `ColorScheme.fromSeed`). New
  `AppearanceProvider` (`lib/providers/appearance_provider.dart`) holds
  theme mode (light/dark/system), one of 4 Google Fonts choices (Nunito Sans
  default, Inter, Lexend, Atkinson Hyperlegible), and a 4-step font-size
  scale, persisted via `shared_preferences` and live-applied app-wide via a
  `Consumer<AppearanceProvider>` wrapping `MaterialApp` in `app.dart` — no
  restart needed, verified on-device switching Light ↔ Dark with the lesson
  trail, settings, and bottom nav all repainting immediately, and the
  preference surviving a full app reinstall/restart.
- **Hardcoded-color audit**: every `Colors.green/red/orange/amber/brown/blue`
  state color across quiz feedback, Word Match, sentence building, skip-test
  results, login/signup/guest-upgrade errors, lesson-complete, quests, and
  the village decay/level-theme palette was replaced with
  `Theme.of(context).colorScheme.{primary,error,secondary,tertiary,outline}`
  tokens, so every screen now actually follows the active theme instead of a
  handful of screens staying hardcoded.
- **Nav rename**: `home_shell.dart`'s "Games" tab is now "Quests"
  (`QuestsScreen`, trophy icon); Word Match moved from its own tab to a
  "Mini-games" card inside Quests so it's still reachable. The
  `profile_stub_screen.dart`/`downloads_stub_screen.dart` guest-gate wrappers
  turned out to already embed the real `VillageView`/`DownloadsView` for
  signed-in users (not stubs) — only `settings_stub_screen.dart` was a true
  stub; it's now real appearance controls (theme/font/text-size with a live
  preview line), ungated for guests since it's account-independent.
- **8-unit curriculum mapping**: new `Unit` model + hand-verified mapping
  table (`lib/data/fake/unit_mapping.dart`) groups the real 29 seeded lessons
  into the approved 8 beginner units — a presentation-layer regrouping only,
  the underlying `Level`/`Lesson`/puzzle-reveal data model is unchanged.
  "Introducing yourself" (unit 2) has no dedicated lesson in the current
  content and is shown as a visible, honest content gap rather than hidden
  or padded with invented material — flagged for a future call (split
  "Useful Phrases" into two lessons, or leave it thin). "Weather" is a soft
  fit placed in "Actions and daily life". Verified exhaustive/no-duplicate
  via `test/data/fake/unit_mapping_test.dart` against the live seed data.
- **Original "Learning Trail" lesson UI** (follow-up addition, not in the
  original spec): `lib/features/lesson_list/widgets/lesson_trail.dart`
  replaces the plain per-lesson list inside each unit card with a vertical
  trail — alternating medallion/diamond nodes connected by progress-colored
  lines, a glowing gold "current" node, muted locked nodes, green completed
  nodes (tap to replay), and a milestone badge at the end of each unit
  (muted until all lessons in it are complete). Deliberately not a winding
  horizontal path of identical circles. The unit containing the learner's
  next incomplete-and-unlocked lesson auto-expands by default; the rest
  start collapsed. Verified on-device in both themes.
- Still **not done** from the full redesign spec (deferred to later stages
  per the roadmap): Everyday/Healthcare pathways, unit reviews/placement-test
  rework, content-version/draft/snapshot backbone, rewards-ledger rebuild
  (points transactions, streak freeze), daily-quest/weekly-cultural-challenge
  redesign, Profile dashboard rebuild (avatars, artifact collection), opt-in
  leaderboard rules, Downloads/storage overhaul, content-report tool,
  reminders/Help & Support. No logo/brand image asset exists anywhere in the
  repo (checked) — app icon stays a placeholder until the user supplies the
  approved artwork.
- 63 tests passing (55 prior + 8 new across the unit-mapping and
  trail-grouping test files; 1 still intentionally skipped, see prior
  entry), analyzer clean, debug build succeeds.

---

Duolingo-style Flutter app teaching Ateso. CPE3106 (Mobile Application Development) group project, Soroti University. Full requirements in `docs/` (SRS, Domain Model, Use Cases, Navigation Workflow). Implementation plan: `C:\Users\Benjamin\.claude\plans\ok-following-documents-in-golden-acorn.md`.

## Done

- **Core learning path MVP (M1-M13)**: onboarding, guest/signup/login, lesson list with real sequential level/lesson locking, full lesson pipeline (vocab, grammar, quiz, sentence-building, conversation practice), lesson completion (points/streak/puzzle-piece reveal), aptitude skip-test, guest-to-full-account upgrade, Page 2 hub stubs.
- **Firebase wiring (Phase 5)**: real `learn-ateso` Firebase project (Firestore + Auth), replacing in-memory fakes by default. Verified end-to-end on-device.
- **Hardening pass**: `AuthGate` auto-redirects already-signed-in users to Home; `firestore.rules` tightened so only non-anonymous accounts write content; unit tests for Firebase repos.
- **Village & puzzle visuals**: `PuzzleImageReveal` widget uncovers a themed icon as puzzle pieces are earned; real `VillageView` on the Profile tab with a decay state (thriving/fading/overgrown).
- **Points leaderboard**: top-N-by-points list on the Village screen, backed by a denormalized public `leaderboard/{uid}` doc. Rules deployed and verified live.
- **Weekly quests**: `QuestsScreen` with 3 rotating weekly challenges (4-template pool, deterministic rotation by week number), live progress bars, +20 bonus on completion. Rules for `users/{uid}/quests` written — **deployed and confirmed working** (per memory, user ran the deploy).
- **Offline lesson downloads**: real Downloads screen, per-device download/remove via `shared_preferences`, `CachedContentRepository` decorator serves downloaded content offline with zero changes to lesson screens.
- **Word Match mini-game**: replaces the Games tab stub. Word-matching challenge drawing vocabulary from unlocked levels, modest points via `ProgressRepository.recordMiniGameScore`.
- **Real Ateso content wired in**: a groupmate dropped real vocabulary/sentence spreadsheets at the project root (`HANDOFF.md`), now organized under `content/`. `content/generate_seed_data.py` reads them and writes `lib/data/fake/seed_data.dart` directly — 177 real vocabulary words across 5 levels / 29 lessons. Quizzes and aptitude tests are generated from that real vocabulary; grammar notes, most dialogues, and sentence exercises for lessons with no real multi-word phrase yet stay clearly-labeled PLACEHOLDER (SRS §6.1). No audio recordings exist yet (`audioRef` stays null). See `HANDOFF.md` for the full data provenance and known content gaps (missing words, grammar notes, clinical phrases, dialogue scripts) that still need the Ateso-speaking groupmate. The newer SRS/Domain Model/Use Cases docs that came with this drop have replaced the stale copies in `docs/`.
- Branding: GitHub repo renamed `SUN-ATES` → `Learn-Ateso`. Local folder intentionally left as `SUN ATES` (on hold per user).
- 55 tests passing (1 intentionally skipped, see `fake_progress_repository_test.dart`), analyzer clean.

## Not started / deferred

1. **Social following/friends** — distinct from the leaderboard (which is done); no friends/follow system exists yet.
2. **Offline progress-sync queue** (SRS 4.1/4.3) — only offline *content* access is done. Completing a lesson still requires connectivity when `USE_FIREBASE=true`; queuing/auto-syncing writes made offline is not implemented.
3. **Admin allowlist for content writes** — Firestore rules currently allow any non-anonymous account to write content collections; a real admin claim (custom auth claim + Cloud Function/Admin SDK) is flagged as needed before wider release.
4. **Audio assets** — no real pronunciation clips exist; audio buttons render disabled throughout.
5. **iOS** — codebase stays cross-platform but is untested; only Android is buildable on this dev machine.
6. **Production Firestore content import** — `content/Learn_Ateso_Vocabulary_Import_Ready.xlsx` is prepared for this but not yet imported; it's a production write, left for a deliberate decision rather than done automatically.
7. **Remaining content gaps** (need the Ateso-speaking groupmate, per `HANDOFF.md`): grammar notes for every lesson, most dialogue scripts, a clinical phrase set, words for Green/Brown/Vegetable/singular "Child", and all audio recordings.

## Next up

Content gaps above are now blocked on the Ateso-speaking groupmate, not on engineering work. Remaining engineering-only items: social following/friends, the offline progress-sync queue, and the content-write admin allowlist — any of these can be picked up next.
