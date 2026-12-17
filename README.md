# Shop Visits

A small Flutter app for field agents. An agent visits small shops and logs each
visit on the phone. The network often drops, so every visit is saved on the
phone first. A background sync use case sends the visits to a fake API and
retries on failure.

## Prerequisites

- Flutter 3.38.5 (stable), Dart 3.10.4 (this is what I used)
- A target device or desktop: Android, iOS, Windows, macOS, Linux, or Chrome
- No backend, no API keys, no secrets

## Run

```bash
flutter pub get
flutter run
```

If more than one device is connected, pick one: `flutter run -d windows` or
`flutter run -d chrome`.

## Test

```bash
flutter test
```

14 tests, no real delays:

- `test/sync_visits_test.dart`: sync rules (success, failure then retry,
  backoff, oldest first, one failure does not block others, concurrent
  triggers, save during a pass, recovery after a kill)
- `test/visit_repository_impl_test.dart`: visits survive closing and reopening
  the Hive box; sorting, upsert, and `resetSyncingToPending`
- `test/visit_form_test.dart`: double-tap on Save creates one visit; validation
  errors
- `test/support/fakes.dart`: in-memory repository, fixed clock, fake timer
  factory, and an API that waits until the test releases it

## Folder structure

```
lib/
  main.dart                      composition root: creates all objects, provides
                                 them, owns app-start/resume/connectivity triggers
  core/
    clock.dart                   Clock and TimerFactory (real; tests use fakes)
    connectivity.dart            thin wrapper around connectivity_plus
    offline_simulator.dart       debug interface for the "Simulate offline" switch
    error/
      failures.dart              Failure (message only) shared by the layers
    network/
      api_client.dart            ApiClient: fake API with delay, random failure,
                                 offline switch, idempotent by visit id
    theme/
      app_theme.dart
  features/visits/
    domain/                      pure Dart, declares the interfaces it needs
      entities/
        visit.dart               Visit, VisitOutcome, SyncStatus
      repositories/
        visit_repository.dart    storage interface
      visit_api.dart             VisitApi interface and ApiException
      usecases/
        add_visit.dart           builds a new visit and saves it locally
        sync_visits.dart         sync and retry rules, no Flutter imports
    data/
      models/
        visit_model.dart         Visit <-> plain map conversion
      datasources/
        visit_local_datasource.dart  the only class that imports Hive
      repositories/
        visit_repository_impl.dart   implements VisitRepository
    presentation/
      cubit/
        visits_cubit.dart / visits_state.dart   today list and visit form
      screens/
        today_visits_screen.dart
        visit_form_screen.dart
      widgets/
        visit_tile.dart, sync_status_chip.dart
test/
```

Dependencies point inward: presentation uses domain interfaces and use cases.
Data classes implement the domain interfaces. `main.dart` is the only file that
creates Hive, the fake API, and the use cases, then passes them to
`ShopVisitsApp`. The app gives them to the widget tree with
`MultiRepositoryProvider` and creates one `VisitsCubit` with
`BlocProvider(create:)`. The UI never talks to Hive or the API directly.

## Sync flow

1. The form calls `AddVisit`. It saves the visit to Hive with status `pending`.
   Saving never waits for the network. After the save, the cubit asks
   `SyncVisits` to sync.
2. `SyncVisits.triggerSync()` runs a sync pass. Only one pass runs at a time.
   If a trigger arrives during a pass, the pass runs once more when it ends, so
   a visit saved mid-pass is not missed.
3. On its first pass after app start, the use case resets any visit left in
   `syncing` to `pending`. The app may have been killed mid-request.
4. The pass reads all visits oldest first and skips synced ones. For each
   unsynced visit: mark `syncing`, call `VisitApi.send`, then mark `synced`, or
   mark `failed` with the error message and keep the visit.
5. After the pass, if visits are still unsynced, the use case sets one retry
   timer. The delay is 2s after the first failure, then 4s, 8s, 16s, 32s, and
   60s at most.
6. Triggers: after save, app start, app resume, connectivity restored, manual
   retry (the Retry button on failed visits and "Sync now" on the earlier-days
   banner), and the retry timer.
7. `ApiClient` waits 700 ms, fails 30% of the time, and is idempotent by visit
   id. A retry never creates a duplicate on the fake server.

`connectivity_plus` is only a hint to start a pass. The API result decides if a
visit is synced.

## How to test offline behaviour by hand

1. Turn on **Simulate offline** in the app bar. The fake API fails every call.
   A banner shows that offline mode is on.
2. Tap **Log visit**, enter a shop name, pick an outcome, tap **Save**. The
   visit appears at once as **Pending**, then **Failed** with the error
   message. Its retry timer runs in the background.
3. Tap **Retry** on the visit, or wait for the timer. Each attempt shows
   **Syncing**, then **Failed** again.
4. Turn **Simulate offline** off. Sync starts at once and the visit becomes
   **Synced**.
5. Kill the app while a visit is **Syncing** (or just restart it). The visit
   is still there after the restart.
6. With offline mode off, some saves show **Synced** at once and some show
   **Failed** now and then, because the fake API has a 30% failure rate. That
   is how you see the retry timer work without offline mode.

To test the earlier-days count, change the phone date to tomorrow, log a visit
while offline, and change the date back. The banner shows the unsynced visit
from earlier days.

## Decisions and trade-offs

- **Two use cases.** `AddVisit` makes and saves one visit. `SyncVisits` holds
  the sync and retry rules. Loading today's list calls the domain
  `VisitRepository` interface directly, because there is no rule to hide there.
- **One cubit and one state.** `VisitsCubit` owns today's list and the visit
  form. The form screen uses the same cubit. The form fields are cleared when
  the form opens. The today screen reloads from storage whenever
  `SyncVisits.changes` fires, so sync state and list state never drift apart.
- **Timers and time are injected.** `SyncVisits` gets a `TimerFactory`,
  `AddVisit` and `VisitsCubit` get a `Clock`, so tests run with no real delays.
- **Recovery lives in `SyncVisits`.** The first pass resets stuck `syncing`
  visits itself instead of relying on `main.dart` to call a separate method.
  There is no wiring step to forget.
- **One retry timer per pass, not per visit.** The delay uses the smallest
  attempt count among unsynced visits, and that pass tries all unsynced visits
  again. So a new failed visit (2s) also retries an old one sooner than its own
  60s cap. Per-visit timers would be more exact but add state and tests.
  Manual triggers ignore the backoff and run at once.
- **Offline switch.** The brief asks for a "Simulate offline" switch. The UI
  must not know `ApiClient`, so `core/offline_simulator.dart` declares a small
  `OfflineSimulator` interface that `ApiClient` implements. It is a debug seam,
  not a domain rule. A real API would not implement it.
- **Plain maps in Hive.** No code generation, so the data is easy to read in a
  debugger. `VisitModel` converts between `Visit` and the map, so the entity
  does not know the storage format. The model falls back to `pending` for an
  unknown status and throws on broken records. A corrupt record is not skipped;
  the today screen shows a load error instead. That is fine for a single-writer
  app.
- **Small `Failure` class.** Data and use cases throw `Failure` with a message
  the UI can show. No dartz or other result package.
- **Idempotency by UUID.** The visit id is made on the phone with `uuid` and
  used as the Hive key and the API idempotency key. This is what makes safe
  retries possible.
- **List is loaded into memory.** All visits are read and sorted on each
  refresh. Fine for one agent's day-to-day data; a real app would page or index
  it.
- **No dark theme, no localization.** Not asked for.

## Known limitations

- Sync runs only while the app is open. A background task (for example
  `workmanager`) would be needed to sync when the app is closed.
- On Android and iOS, the OS can pause the app between a failed sync and the
  retry timer. The visit stays safe on disk; the timer resumes when the app is
  open again, or sync starts at once on resume.
- The retry timer is in memory only. After a restart, the first pass runs at
  app start and the backoff starts again from the stored attempt count.
- `connectivity_plus` can report "online" for a Wi-Fi network with no internet.
  That is why the API result, not the hint, decides success.
- The fake API stores accepted ids only in memory, so data on the fake server
  is lost on restart. The phone's Hive box is the source of truth.
- `ApiClient` uses a fixed 700 ms delay. Tests pass `Duration.zero`.
- No pagination, search, or visit editing/deleting.
- I verified the web build before the last folder restructure:
  `flutter build web --release` compiled, and the release build ran in Chrome
  with the today screen and no console errors. After the restructure I ran
  format, analyze and the tests, but I did not run the app again.
- I did not run the app on an Android or iOS device. I did not run it on
  Windows either, because Visual Studio was not installed on my machine.
- The Android, iOS and Windows toolchains were not tested at all.

## What I'd change

TODO: write this yourself.
