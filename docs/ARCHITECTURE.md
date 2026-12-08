# DocBot — Architecture

_Last updated: 2026-09-04. Repository facts refer to `release/2.4-rc` (`AppVersion 2.4-rc.8`), shipping as stable DocBot 2.4, and the start of the 2.5 development line unless noted otherwise._

## 1. Architectural style

DocBot is a Windows desktop application written in AutoHotkey v2. The architecture is pragmatic rather than layered in the classic sense:

- `DocBot.ahk` contains most application behavior and UI;
- `Telemetry.ahk` is a separate optional module;
- third-party libraries are included directly from `ThirdParty/`;
- local environment/secrets are injected through ignored `DocBot.local.ahk`;
- bundled content is stored as JSON under `packages/`;
- app icon/logo assets live under `images/` (`DocBot.png`, `DocBot.ico`,
  `DocBot-slim.png`), loaded at runtime for the sidebar branding and
  embedded at compile time for the executable icon;
- `tools/` holds PowerShell build/CI helpers (`Invoke-WithTimeout.ps1`,
  `Read-YesNoAnswer.ps1`) used by `Build-EPD_Machine.bat` and the
  AHK-syntax-check CI workflow, not by the running application itself;
- persistent user state is stored as INI/JSON files outside the repository.

The main script is large, but it is organized by subsystem and uses explicit global maps/controls as the primary shared-state mechanism. Refactoring it into many modules may be desirable eventually, but should not be attempted casually because startup order, global initialization, GUI control references, hotstring callbacks, AutoHotkey event binding, and compiled `FileInstall` behavior are tightly coupled.

## 2. Compile-time and startup dependencies

`DocBot.ahk` currently includes, in order:

```text
ThirdParty/JXON/JXON.ahk
ThirdParty/ColorButton/ColorButton.ahk
Telemetry.ahk
ThirdParty/UIA-v2/UIA.ahk
ThirdParty/UIA-v2/UIA_Browser.ahk
DocBot.local.ahk   (optional include at source level; required to pass validation)
```

`DocBot.local.ahk` is deliberately ignored by Git. It provides the real values for:

- internal telephony base URL and endpoints;
- local default speed-dial entries;
- local default hotstrings;
- SMS action configuration;
- optional telemetry configuration and webhook URL.

`DocBot.local.example.ahk` is the only safe versioned template.

The application validates local configuration immediately. Missing/invalid required local values produce a blocking configuration error and exit. This includes an HTTPS-only check: `ValidateLocalConfiguration()` rejects a non-`https://` `Telephony.BaseUrl`, and `ValidateSmsCallActionItem()` rejects a non-`https://` `SmsCallAction.Url`, using the same `i)^https://` pattern already used for `Telemetry.WebhookUrl` (see `docs/DECISIONS.md` D-043).

## 3. AutoHotkey v2 startup-order constraint

This is a critical implementation detail.

AutoHotkey v2 executes top-level statements in file order. Function definitions are parsed/skipped during auto-execute, but a global variable initializer that appears later in the source has not executed yet when earlier top-level code or GUI construction needs it.

Therefore, all globals used directly or indirectly during initial GUI construction must be initialized in the top globals block before the auto-execute section. Known examples include GUI state plus rendering state such as `RoundQueue`, rounded-control metadata, control-position maps, bitmap/GDI state, and shared dialog state.

Do not move required global initializations into a later subsystem section just because that section is conceptually related.

## 4. High-level component map

```text
                   +-------------------------+
                   |   DocBot.local.ahk      |
                   | local config / secrets  |
                   +------------+------------+
                                |
                                v
+----------------+     +--------+---------+      +------------------+
| ThirdParty     |---->|    DocBot.ahk    |<---->|  Telemetry.ahk   |
| JXON           |     | main app + GUI   |      | optional status  |
| ColorButton    |     +---+---+---+---+--+      +---------+--------+
| UIA-v2         |         |   |   |   |                   |
+----------------+         |   |   |   |                   |
                           |   |   |   |                   v
                           |   |   |   |          Power Automate/
                           |   |   |   |          Teams webhook
                           |   |   |   |
                           |   |   |   +------> Edge/UI Automation
                           |   |   |            SMS helper
                           |   |   |
                           |   |   +----------> internal telephony
                           |   |                POST endpoints
                           |   |
                           |   +--------------> user data
                           |                    Documents + LocalAppData
                           |
                           +------------------> bundled packages
                                                packages/*.json
```

## 5. Auto-execute sequence

The current startup flow in `DocBot.ahk` is approximately:

1. validate local configuration;
2. calculate `AppVersion` and choose user-data profile;
3. initialize global UI/config/state objects, including the shared
   `StorageRetryLoaders` array (D-063);
4. one synchronous attempt at `InitializeUserStorage()` (a real write-probe
   if the profile folder does not exist yet, not a hard exit on failure —
   see §7.4);
5. initialize bundled package cache/data (unaffected by user-data
   availability — reads from the deployed package share, not Documents);
6. one synchronous attempt each, together, at application settings,
   personal hotstring storage, package settings, speed-dial storage, and
   SMS default-text storage (`StorageRetry_RunInitialAttempt()`); any that
   fail schedule a shared background retry (§7.4) rather than blocking;
7. register/reload runtime hotstrings;
8. initialize telemetry, including the same shared-cadence retry for the
   installation ID (D-027/D-028) and the usage counters (D-063);
9. process update-restart command-line state if present;
10. build the main GUI and tray menu — `StorageAllReady` (§7.4) is already
    known by this point, so degraded-mode visibility (D-064) is correct
    from the first paint, not something applied afterward;
11. evaluate and select the Overzicht onboarding-tip banner
    (`EvaluateStartupTip()`, gated on `StorageAllReady`) — re-run once more
    when `StorageRetry_OnAllReady()` fires later, so a tip eligible only
    once storage finishes loading can still appear that session;
12. register Windows messages and exit handler;
13. show GUI and apply custom visual rendering;
14. start clipboard polling (while degraded, a recognized number follows the
    call action from the registry, or opens the call-confirmation dialog if
    that is not known yet — §7.4/D-074/D-075);
15. start registration-button countdown timer;
16. request telephony registration and start chained event polling —
    unaffected by user-data availability throughout;
17. start/check `signal.txt` update/shutdown coordination.

Changing this order can have user-data, UI, or network side effects. Treat initialization order as behavior, not formatting.

## 6. Shared state model

### 6.1 `State`

`State` is the main runtime state map. Important fields include:

- selected call action;
- selected SMS action title;
- text replacement enabled/disabled;
- AutoSave state;
- active personal-hotstring file;
- nested `State["IPT"]` telephony state.

`State["IPT"]` tracks values such as:

- linked user telephone number;
- current registration/link code;
- update/poll flags;
- most recently detected clipboard number;
- last registration request tick.

### 6.2 GUI globals

The application keeps many control references globally because event callbacks and page refresh functions need them. Examples include:

- main GUI/page/nav structures;
- registration texts and refresh button;
- call-action selector;
- hotstring ListView/editor controls;
- speed-dial ListView/editor controls;
- package-manager window and ListViews;
- sidebar status indicators;
- custom-notification GUI;
- debug window controls;
- call/SMS dialog keyboard state;
- onboarding-tip banner controls and per-session selection state
  (`TipBannerActive`, `TipBannerSelected`, `CurrentTipKey`).

This is one reason an aggressive module split would require care.

### 6.3 Network request globals

Telephony intentionally uses separate module-level request references:

- registration request;
- polling request;
- dial request.

They are separate so a new request cannot overwrite the object reference needed by another unfinished callback.

Telemetry separately holds its own asynchronous request object.

## 7. User-data architecture

### 7.1 Release-channel profiles

`AppVersion` and `A_IsCompiled` together select one of three Documents profiles. Stability (from `AppVersion`) takes priority; build form (`A_IsCompiled`) only decides between the two non-stable profiles:

```text
stable numeric version                  -> %MyDocuments%\DocBot
non-stable version, compiled            -> %MyDocuments%\DocBot-test
non-stable version, noncompiled         -> %MyDocuments%\DocBot-dev
```

The prerelease label itself (`-dev`, `-rc`, or a feature/fix name) no longer independently selects `DocBot-test` versus `DocBot-dev` — only whether the running build is compiled does (`docs/DECISIONS.md` D-056, superseding D-009).

Purpose: a feature/fix or RC build must never mutate/migrate production user data simply because it is launched by a developer/tester, and an uncompiled source run — whichever branch or version string it carries — is always source-level development and must stay isolated from the shared test profile.

Bootstrap behavior:

- create missing target profile;
- for test, copy once from stable when appropriate;
- for dev, prefer copying once from test, otherwise stable;
- rewrite internal profile paths where needed;
- then run normal schema migrations;
- never overwrite an already-existing target profile during bootstrap.

### 7.2 Persistent files

Primary persisted state:

```text
settings.ini             application settings + telemetry ID/counters
                         (not the call action; see below)
hotstrings.json          personal hotstrings
toetsreeksen.json        key sequences (D-081)
package-settings.json    package enabled/disabled/conflict choices
speeddial.json           (until migrated) speed-dial entries -> registry
sms-default-texts.json   (until migrated) SMS default texts -> registry
telefonie-backup.json    backup of the four telephony registry values (D-079)
```

Storage routines use defensive patterns such as `.bak`, temporary files, validation, and replacement where implemented.

Registry (`HKCU\Software\DocBot`, `DocBot-test`, `DocBot-dev` via
`GetUserRegistryKey()`; roams with the user via Ivanti):

```text
SessionCookie            telephony session cookie (D-068)
CallAction               call action 0-3 (D-075)
SmsCallActionTitle       chosen SMS page title (D-075)
SpeedDial                speed-dial document {schemaVersion, entries} (D-078)
SmsDefaultTexts          SMS default-text document {schemaVersion, items} (D-078)
```

`SpeedDial`/`SmsDefaultTexts` are loaded by their storage loaders straight
from the registry, so they are normally available during degraded mode too;
the Telefonie page, the tray speed dials and the Instellingen SMS card are
gated per loader (`hide-until-loader:<name>`), not on `StorageAllReady`.
Each is migrated once from its old file (then deleted) and seeded into new
profiles (`SeedTelephonyRegistrySettings()`). A OneDrive backup,
`telefonie-backup.json`, is written after every change once all four values
are loaded and restores any missing registry value first, e.g. after a reset
of the Ivanti personalization (D-079).

`CallAction`/`SmsCallActionTitle` are read at global initialization, before
the storage loaders, so the user's own call action applies during degraded
mode. They are migrated once from `settings.ini` by `LoadAppSettings()` and
copied from the seed profile when a new profile is bootstrapped (D-075).

### 7.3 LocalAppData

LocalAppData is used for machine-local/runtime artifacts, notably:

- `debug.log`;
- extracted/cached bundled packages.

Development package extraction is separated from production package cache to avoid test builds overwriting production cache.

### 7.4 Startup availability: write-probe and background retry (D-063/D-064)

Documents/OneDrive may not be fully mounted yet at the moment autostart
fires, so every loader in §7.2 can hit a transient access-denied error at
startup. This is handled uniformly, not per-loader:

- `StorageRetryLoaders` (a global array: user-data folder, settings,
  hotstrings, package settings, speed dial, SMS default texts) drives one
  shared background timer instead of five-plus independent ones, since
  they sit on the same folder and fail/recover together in practice —
  but each loader's own success/failure and log message stay fully
  independent, so one loader's continued failure is never masked by its
  siblings succeeding.
- `InitializeUserStorage()` no longer decides "first run" from a single
  `DirExist(UserDataDir)` check. If the folder does not exist,
  `UserStorageProbe_TryBootstrap()`/`UserStorageProbe_ResolveAfterCreate()`
  create a uniquely-named temporary folder under `A_MyDocuments` as a real
  write test, then re-check whether the real folder appeared in the
  meantime (OneDrive lag, not a first run) before claiming the probe
  folder as `UserDataDir` via `DirMove()`. A directory-prep failure no
  longer hard-exits the app; it retries on the shared timer like
  everything else. `PruneAbandonedUserStorageProbeDirs()` (wired into the
  existing daily `RunDiagnosticsMaintenance()`) sweeps an orphaned probe
  folder left by a crash mid-sequence.
- `StorageAllReady` is true once every entry in `StorageRetryLoaders` has
  succeeded (all-or-nothing). It is computed before `BuildMainGui()` runs
  (so the common case — nothing was ever unavailable — never shows
  degraded UI), and re-derived after every background retry tick.
  `StorageRetry_OnAllReady()` fires exactly once, the first time it
  becomes true; when that happens after the GUI already exists, it
  refreshes controls built with stale/default values and re-applies page
  visibility, sidebar status, and the tray menu.
- While `StorageAllReady` is false: the Overzicht page shows only a
  persistent banner and the telephony registration card (registration
  itself does not depend on any of these loaders); Telefonie/Hotstrings/
  Instellingen show only the banner, with their entire normal content —
  save buttons included — hidden rather than disabled; the sidebar's
  "Tekst vervangen:" dot shows a neutral "Laden…" state and the
  "Telefonie:" dot shows "Beperkt" when linked or "Niet gekoppeld" (D-074); the
  tray menu's "Belactie"/"Tekstvervanging" items are disabled; a
  recognized clipboard number follows the call action from the registry
  (D-075), or opens the call-confirmation dialog when that is not known yet
  (D-074, which replaced D-064's toast); the tray "Belactie" submenu and
  the Overzicht "Belactie" card are always available, with the banner below
  the card; a choice there goes straight to the registry (D-076). See D-064 for the full reasoning, including
  why this is hide-not-dim and all-or-nothing rather than per-feature.
- `ShowPage()` gained a per-control `_degradedGate` property so gated
  controls stay hidden across page navigation — its pre-existing
  visibility logic would otherwise unconditionally re-show every control
  on the page being navigated to. `MarkDegradedGateStart()`/
  `MarkDegradedGateEnd()` gate a whole range of `Pages[pageKey]` at once.

## 8. Migrations

There is no standalone migrations directory. Schema migrations live in application logic and are keyed by explicit schema versions.

Current global schema concepts include:

- personal hotstring schema;
- bundled-package schema;
- package-settings schema;
- speed-dial schema;
- SMS default-text schema.

Rules for migrations/default additions:

- migration must be one-time/idempotent;
- identify logical records by their functional/stable key;
- never overwrite a user-edited personal value;
- if a default was intentionally removed by a user, do not re-create it every startup;
- preserve backwards compatibility with older storage filenames/formats where explicitly supported.

When adding a new default through local configuration, advance the relevant schema and make the addition conditional on the functional key not already existing.

`docs/MIGRATIONS.md` is the detailed registry: which schema version added
which field/default per storage format, which legacy filenames are still
read, and how to add a new migration. `ReadSchemaVersion()` and
`RejectNewerSchemaVersion()`, defined once in `DocBot.ahk` immediately
before `InitializeBundledPackages()`, are the shared version-parsing/
version-ceiling helpers all four loaders use; add a new schema by following
the same pair of calls rather than reimplementing the check inline.

## 9. Hotstring runtime architecture

### 9.1 Sources

Runtime hotstrings are resolved from two conceptual sources:

- personal hotstrings (`hotstrings.json`);
- bundled package items (`packages/*.json` + package settings).

The system computes effective winners/conflicts before registering dynamic AutoHotkey hotstrings.

### 9.2 Personal model

A personal item keeps one replacement value. Rendering/execution mode is derived, not stored as a separate domain type.

Execution paths:

```text
short + simple text  -> normal dynamic hotstring replacement
long/multiline       -> callback -> SendText + explicit Enter handling
contains key tokens  -> key-command-compatible path
```

Dynamic tokens such as date/time are expanded at execution time, not when saved.

### 9.3 Clipboard boundary

Hotstring execution must never copy replacement text through the Windows clipboard. Clipboard ownership is an architectural boundary because the telephony feature continuously watches it for numbers. Reusing it for text expansion introduces races and user-data corruption risks.

## 9b. Key-sequence architecture (D-081)

A key sequence is a user-defined hotkey that plays a fixed list of key
steps in one chosen application. It is deliberately a separate model from
hotstrings: a hotkey, not typed text, triggers it, and it is bound to one
process.

```text
toetsreeksen.json --(loader "Toetsreeksen")--> KeySequences
no file yet --DefaultKeySequences()--> three HiX defaults without application, written once
KeySequences --ReloadKeySequenceHotkeys()--> Hotkey() variants under HotIf(WinActive ahk_exe <process>)
hotkey press --> RunKeySequenceHotkey(): KeyWait modifiers up -> per step: check process still active -> Send
```

- Storage: OneDrive user folder, own storage loader `Toetsreeksen`, page
  gated with `hide-until-loader:Toetsreeksen`. Not the registry: like
  hotstrings it is user-authored content that must survive an Ivanti
  reset (D-078/D-079 trade-off).
- Registration: one `HotIf` criterion object per process name
  (`KeySequenceWindowCriteria`), because AutoHotkey identifies a hotkey
  variant by that exact object. The same hotkey may exist in several
  applications; within one application the first enabled item wins and later
  ones get status `Conflict`. Items without an application get
  `Geen applicatie`, other invalid items `Ongeldig`; `Hotkey()`
  failures get `Fout`. Every reload first switches all previous variants
  `Off`.
- Execution: one sequence at a time (`KeySequenceRunning`); waits up to 2 s
  for Ctrl/Alt/Shift/Win to be released so held modifiers do not leak into
  the steps; checks before every key step that a window of the chosen
  process is active (a dialog of the same application is fine) and stops
  with a notification otherwise. Uses `Send` with fixed key names only, never
  the clipboard.
- Hotkeys must contain Ctrl, Alt or Win (`ValidateKeySequenceHotkey()`), so a
  sequence can never block normal typing.
- Pure parsing/validation functions are covered by `tests/SelfTests.ahk`.

## 10. Bundled package architecture

`packages/manifest.json` declares the package catalogue as a pure `id`/`file`
index — no other field is read from a manifest entry. Package files are the
single source of truth for their own metadata (`id`, `name`, `version`,
`description`, optional free-text `owner`) plus their `items` (D-054).

Source resolution (`GetBundledPackageDirectory()`) — no local cache, no
build-time embedding; `InitializeBundledPackages()` reads `manifest.json`
and every package file directly from the resolved directory on each start:

- **Uncompiled/dev build:** always the source `packages/` directory next to
  `DocBot.ahk` (`A_ScriptDir "\packages"`).
- **Compiled build, auto-detected (default):** also `A_ScriptDir "\packages"`
  — a `packages` folder next to the running `DocBot.exe`. This resolves to
  the correct network location automatically when the executable is
  launched directly from there (e.g. by a launcher such as Ivanti configured
  to "run from source" rather than staging a local copy first). `A_ScriptDir`
  is written to the standard log on every start specifically so this can be
  verified against how the app is actually launched (D-049). That folder
  does not appear by itself, though: `Build-EPD_Machine.bat`'s `:deploy`
  places the compiled executable one directory *above* the git checkout
  (`PARENT_DIR\APP_NAME.exe`, pre-dating this branch), so `A_ScriptDir` for
  the running deployed copy is `PARENT_DIR`, not the checkout — `:deploy`
  therefore also calls `:sync_packages` for every deploy target, populating
  (or, with confirmation, replacing) `PARENT_DIR\packages` from the
  checkout's own `packages/` (D-052).
- **Compiled build, explicit override:** `LocalConfig["Packages"]["ShareDir"]`
  in `DocBot.local.ahk` (a UNC path; `manifest.json` and the package files
  sit directly in it, no subfolder), used instead of the auto-detected path
  whenever it is set. Needed if the launcher runs a locally staged copy of
  the executable, in which case `A_ScriptDir` would resolve to that local
  copy's directory instead of the real share.
  `ValidateLocalConfiguration()` checks `ShareDir`'s shape (must be a
  non-empty UNC path) at startup if the `Packages` section is present, but
  the section itself is optional — the compiled build works without it via
  auto-detection.
- Whichever compiled-build source applies: this is the same share the
  compiled `DocBot.exe` itself already runs from (auto-detected case) or a
  path the project owner has confirmed is reachable (explicit-override
  case), so an unreachable source already means DocBot could not have
  started — there is deliberately no separate local/embedded fallback
  package set, since it would not add practical resilience. If the source
  is unreachable anyway (e.g. dropped mid-session, or a stale override),
  DocBot logs this and simply loads no bundled packages that session rather
  than blocking startup — personal hotstrings are unaffected either way.
- Either way, a package file added, edited, or removed at the source is
  visible on DocBot's next start, with no `DocBot.ahk` change and no
  rebuild/redistribution of the compiled executable
  (`docs/DECISIONS.md` D-048/D-049, superseding D-047's build-time
  zip-and-embed approach).
- Each package file's load attempt, success (name/version/item count), or
  failure is written to the standard log; one invalid or unreachable
  package file no longer prevents the other, valid packages from loading
  (`docs/DECISIONS.md` D-046).
- manifest and package structure are validated;
- duplicate triggers/item counts/schema consistency are checked;
- effective conflicts are indexed;
- the package manager presents package/item states without using display names as storage IDs.

User settings store only choices, not package text. This allows package content to evolve with the application while user overrides remain explicit.

When a user edits or saves a package item as personal, the application writes a complete personal copy. That copy remains valid even if the bundled source later changes or disappears.

## 11. Telephony architecture

### 11.1 Configuration and state

- technical configuration: `IPTConfig`;
- live state: `State["IPT"]`;
- real URLs/endpoint names: local config only;
- `IPTConfig["URL"]` is built directly from the validated (HTTPS-only)
  `Telephony.BaseUrl`, so every request built from `IPTConfig["URL"]`
  inherits that guarantee without a separate per-call check
  (`docs/DECISIONS.md` D-043).
- `IPTConfig["ComObject"]` is `Msxml2.ServerXMLHTTP.6.0`, chosen after two
  other variants were ruled out on real Windows tests: `Msxml2.XMLHTTP.6.0`
  (the long-standing default) has no timeout mechanism at all, so a genuine
  hang on `.Send()` throws no exception and leaves DocBot's UI thread stuck
  — the confirmed root cause of repeated field reports of multi-minute
  freezes during registering/polling/dialing. `WinHttp.WinHttpRequest.5.1`
  also supports `SetTimeouts()`, but does not expose the scriptable
  `onreadystatechange` property that `Msxml2.XMLHTTP.6.0`/
  `Msxml2.ServerXMLHTTP.6.0` share; setting it throws (`This value of type
  "WinHttpRequest" has no property named "onreadystatechange"`), confirmed
  by a real Windows crash. Its real async events
  (`OnResponseDataAvailable`/`OnResponseFinished`/`OnError`) turned out not
  to bind reliably from AHK v2 either — plain property assignment on those
  names crashes the same way, and `ComObjConnect()` relies on
  `IProvideClassInfo`/`IDispatch`, which `WinHttpRequest`'s event interface
  does not implement, per the AHK community's own reports. Two separate
  Windows crashes on this branch confirmed both failure modes before it
  was ruled out. `ServerXMLHTTP` supports `SetTimeouts()` and keeps the
  same `onreadystatechange` mechanism as the original `XMLHTTP`, so no
  event-binding rework was needed for it. Its one known gap — not sharing
  cookies between separate COM object instances, which broke registration
  the first time this ComObject was tried — is closed by the explicit
  cookie propagation described below, independent of which COM object
  instance handles a given call. See `docs/DECISIONS.md` D-067.
- `ApplyIPTTimeouts(request, timeouts)` calls `request.SetTimeouts(...)`
  (wrapped in try/catch, since older/other COM variants may not implement
  it) with `IPTConfig["RequestTimeoutsMs"]` for register/dial calls and the
  more generous `IPTConfig["PollTimeoutsMs"]` for the long-poll, whose
  receive timeout must stay well above the server's normal long-poll
  duration to avoid cutting off a legitimate wait for the next event.
- `LogIPTResponseHeaders(label, request)` logs `request.getAllResponseHeaders()`
  from all three response handlers — nothing logged response headers
  before this, only `.status`/`.ResponseText` — scrubbed in the always-on
  standard log the same way response bodies/full URLs already are, real
  values only in the opt-in extended log. This confirmed a session cookie
  (`JDMWEBCOOKIE`, refreshed on every response) on `AllocNumber.xml`/
  `GetEvent.xml` — see D-067.
- `IPTSessionCookie` (global) holds that cookie as a plain `name=value`
  string, captured by `CaptureIPTSessionCookie(request)` after every
  response and resent via `SetRequestHeader("Cookie", ...)` on every
  subsequent request, independent of which COM object instance handles
  it. Deliberately not solved via reusing one persistent COM object
  instance instead: `IPT_register()` and `IPT_poller()` can be in flight
  concurrently, and one object can't serve two concurrent async calls —
  see D-067. `LogIPTRequestHeaders(label)` logs everything DocBot itself
  explicitly sets (`Accept-Language`, the `IPTLegacyClientHeaders` below,
  `Cookie`) — none of the IPT COM objects expose a way to read back
  automatically-added headers, so this still cannot show anything beyond
  what DocBot sets itself. D-067 left open whether Windows-integrated
  (NTLM) authentication plays into the separately-durable phone-link
  mechanism; D-069 answered that with a packet capture showing no
  `Authorization` header on the stable build's requests — it is not NTLM.
- `IPTSessionCookie` is persisted to `HKCU\Software\DocBot` (or
  `DocBot-test`/`DocBot-dev`, mirroring `UserDataDir`'s per-channel split)
  rather than `settings.ini`, so an existing phone link survives a DocBot
  restart, crash, or Windows restart — empirically confirmed with
  `tests/CookiePersistenceProbe.ahk` (see D-068). `LoadPersistedIPTSessionCookie()`
  runs once at global-initialization time via a plain `RegRead()`, ungated:
  unlike a `%MyDocuments%` file that can be an unhydrated OneDrive
  placeholder at startup, `HKCU` loads synchronously with the Windows
  profile before `OneDrive.exe` itself runs, so there's no "not yet
  available" state to guard registering/polling/refreshing/dialing
  against. `SavePersistedIPTSessionCookie()` is called from
  `CaptureIPTSessionCookie()` only when the value actually changes, since
  the server sends the same cookie value on nearly every response.
- `IPTPollInFlight` (global) guards `IPT_poller()`/`IPT_PollResponse()`
  against a real concurrency bug found on Windows: `ServerXMLHTTP`'s
  `onreadystatechange` can fire twice for one completed response, and
  without this flag both firings would reschedule `IPT_poller()`,
  producing two overlapping polls that clobber the single global
  `IPTPollRequest`. `IPT_poller()` won't start a new poll while the flag
  is set; `IPT_PollResponse()` clears it on the first `readyState == 4`
  firing and returns immediately on any later one. Both functions run
  `Critical` so a timer tick or overlapping COM callback can't interleave
  with their handling of the shared global and flag. `IPT_PollResponse()`'s
  full body also runs inside a `try`/`catch` now (previously only the
  XML-parsing sub-block was protected): any COM-level failure while
  reading the response still reaches the tail-end reschedule instead of
  silently and permanently stopping the poll chain. Scoped to the poller
  only — `IPT_RegisterResponse()`/`IPT_DialResponse()` already had
  try/catch protection, and neither `IPT_register()` nor
  `IPT_callNumber()` self-chains the way `IPT_poller()` does, so they
  lack the repeated-firing window that exposed this bug. See
  `docs/DECISIONS.md` D-067.
- `IPTLegacyClientHeaders` (global map) and `ApplyIPTLegacyHeaders(request)`
  add `Accept-Encoding`, `Cache-Control`, `UA-CPU`, and `User-Agent` to
  every telephony request, copied from what `Msxml2.XMLHTTP.6.0`/WinInet
  (the stable build) sends automatically and `Msxml2.ServerXMLHTTP.6.0`/
  WinHTTP (the current `ComObject`) does not. The telephony server (a
  legacy JDM-style middleware) was found, via a Fiddler packet comparison,
  to key its fast session-reconciliation path on these headers rather than
  the cookie alone — without them, an existing link was still recognized,
  but noticeably slower and less consistently than the stable build. See
  `docs/DECISIONS.md` D-069, including the known limitation that these
  values are a static copy from one Windows test machine rather than
  something derived per-machine.

### 11.2 Request lifecycle

All telephony calls are POST.

Core flows:

```text
IPT_register()
  -> request registration/link information
  -> Send() failed (caught, logged with elapsed ms, flushed immediately —
       D-067): notify failure, stop here; poll chain is not (re)started
  -> update registration UI/state

IPT_poller()
  -> issue one long/event poll
  -> Send() failed (caught, logged with elapsed ms, flushed immediately —
       D-067): reschedule the next poll anyway (same as a received
       response, error or not) so the chain never silently stops
  -> IPT_PollResponse()
  -> process event/state
  -> schedule/start next poll after completion

IPT_callNumber()
  -> normalize/validate number
  -> ensure linked phone unless this is the linking call
  -> issue dial request
  -> Send() failed (caught, logged with elapsed ms, flushed immediately —
       D-067): notify failure, stop here
  -> update diagnostics/telemetry where appropriate
```

Every `Send()` call above is wrapped so a failure is caught and logged
with how long it took, and every outgoing-request log line is flushed
immediately rather than left in `DebugLog()`'s normal buffer — see D-067.
This only catches a `Send()` that throws; none of the three calls has an
explicit timeout currently (see §11.1), so `Send()` itself can still block
indefinitely with nothing to catch and nothing on disk to show it
happened. The diagnostic logging exists precisely so the *next* incident
is distinguishable from "returned fine, something else hung" — it does
not by itself bound how long `Send()` can take.

The event loop is chained rather than a fixed periodic timer to avoid overlapping long polls.

Clipboard-triggered dialing is a separate entry path into the same call gate:

```text
ClipBoardPoller()
  -> detect a clipboard sequence-number change
  -> capture the foreground window (process + title) right away
  -> read the clipboard content with a short delay and a few retries
       (ReadClipboardTextSafely(); reading immediately on the raw sequence-
       number change could make another application's own multi-step
       clipboard write fail, observed as a clipboard error in HiX —
       docs/DECISIONS.md D-066)
  -> if the sequence number changed again during that wait/read, discard
       the result as stale rather than act on it; the next poll picks up
       the by-then-settled content in a clean round
  -> normalize (external Dutch number / internal four-digit number)
  -> no match: ignore
  -> foreground window matches ClipboardIgnoredSources (TeleQ in Edge):
       ignore entirely — no toast, no dialog, an open dialog for another
       number stays open (docs/DECISIONS.md D-072)
  -> a dialog is already open for this exact number: ignore as a duplicate
       detection (e.g. Windows Clipboard History re-touching the clipboard,
       or a source that writes the clipboard in more than one step)
  -> otherwise: SetClipBoardNumber() then
       HandleClipboardNumberDetected() / HandleInternalClipboardNumberDetected()

Handle...ClipboardNumberDetected()
  -> CloseExistingPhoneActionDialog() first, unconditionally
       (closes a still-open dialog from a previous, unhandled detection;
       shows a short notification when it actually closes one)
  -> per CallAction: do nothing / show confirmation dialog /
       call directly via IPT_callNumber() / show call-or-SMS choice dialog
  -> ClearClipBoardNumber() once the action is handed off, completed, or
       cancelled (call placed, SMS started, dialog cancelled/closed, or no
       action configured)
```

At most one call-action dialog (confirmation, or the cancel/SMS/call choice)
may be open at a time; a newer clipboard detection always resolves — by
closing — whatever an older detection left open, regardless of which action
the new detection then takes — unless the new detection is for the exact
same number as the dialog that is already open, which is treated as a
duplicate and ignored rather than reopening an identical dialog. Manual dial
paths (speed dial, right-click, linking call) call `IPT_callNumber()`
directly and do not go through this close step, so they intentionally leave
an open dialog untouched.

### 11.3 Number normalization

Number normalization is centralized. Internal four-digit numbers intentionally use a distinct policy path because four arbitrary digits have a higher false-positive probability than a full telephone number.

## 12. SMS / Edge automation architecture

SMS support is an assisted workflow, not a messaging service.

Configuration per SMS action includes user-facing and technical fields such as:

- `Title`;
- `WindowTitle`;
- target URL;
- target field `AutomationId` / field identifier (`FieldId`, the telephone
  field);
- optional target field `AutomationId` for a second, message-body field
  (`TextFieldId`) — absent by default; without it, the default-text feature
  below is simply unavailable for that SMS page.

Flow:

1. user chooses SMS from the call-action dialog;
2. validate that the number is an eligible mobile number;
3. locate/activate the configured Edge context;
4. if the relevant page is a background tab, use UI Automation to select it;
5. if it does not exist, open the configured URL;
6. locate the telephone input through UIA and fill it;
7. JavaScript fallback may be used if UIA cannot complete the field operation;
8. if `TextFieldId` is configured for this page and a non-empty default text
   is stored for its `Title` (registry `SmsDefaultTexts`, D-078), best-effort fill
   that field the same way (UIA first, JavaScript fallback); a failure here
   never turns an already-successful phone-number fill into a failed SMS
   action, it is only logged;
9. stop: the user reviews and sends manually.

This preserves a deliberate human-in-the-loop safety boundary — the
default-text fill only pre-populates a field, it never submits anything.

### 12.1 SMS default text (registry `SmsDefaultTexts`, formerly `sms-default-texts.json`)

The end user, not the local-configuration owner, sets the default message
text per SMS page, on the Instellingen page next to the existing SMS-page
selector. Storage follows the same pattern as the speed dials (§7.2,
`docs/MIGRATIONS.md`): a `schemaVersion` plus an array of
`{Title, DefaultText}` items, keyed by `Title` (case-insensitive, matching
`FindSmsCallActionIndexByTitle()`). Unlike `package-settings.json`, loading
never silently prunes an item whose `Title` no longer matches a currently
configured SMS page — the GUI simply does not surface it, but the value is
kept in case the page's configuration returns (e.g. after a temporary
misconfiguration).

While the Instellingen page is open, switching the SMS-page dropdown keeps
any not-yet-saved text for every page visited in that session in memory
(never written to disk); the existing single "Opslaan" button is what
persists everything to the registry, consistent with how the
rest of that page already behaves (no per-field autosave).

The multiline field itself reuses the existing `AddRoundedEditGroup(...,
multiline := true, ...)` control already used for the hotstring Replacement
editor — real newlines already work there without needing `WantReturn`.

## 13. GUI and rendering

The UI consists of a fixed main window with sidebar pages, cards, custom buttons/toggles, ListViews, inline editors, and separate modal/auxiliary windows.

Notable rendering behaviors:

- custom colors are held in a shared color map;
- rounded controls and flat/custom button rendering are applied after GUI creation/show;
- some controls require an explicit redraw/repaint after show to avoid initial native Windows borders/styles;
- the call/SMS choice dialog keeps explicit keyboard-selection state and receives `WM_KEYDOWN` centrally;
- `ShowPage()`'s per-control `_degradedGate` property layers degraded-mode
  visibility (§7.4/D-064) on top of ordinary page-switch visibility.

Managed Windows constraints matter: native shell notifications are not trusted for critical feedback because group policy can suppress them without an AutoHotkey error.

## 14. Telemetry architecture

`Telemetry.ahk` owns configuration, identity, counters, scheduling, payload construction, and its own HTTP request.

### 14.1 Identity

The installation ID is a generated GUID persisted in `settings.ini`.

Algorithm:

```text
read existing InstallationId
  -> if present: use immediately, no write
  -> if absent: generate pending GUID
      -> IniWrite
      -> read back
      -> only promote to active ID if exact value matches
      -> otherwise retry later
```

Retry behavior is intentionally asynchronous so temporary OneDrive failure does not block the entire application.

The three usage counters (`PhoneActions`/`LongHotstringActions`/
`SmsActions`) follow the same asynchronous-retry shape via
`Telemetry_TryLoadCounters()` (D-063): a failed read no longer silently
defaults to `0`. `TelemetryCountersConfirmed` gates
`Telemetry_RecordXAction()`'s write until the real cumulative base has
been read back successfully, so a session that starts before that read
succeeds cannot persist an artificially-low count over the real one;
actions recorded before confirmation are added to the real base once it
loads.

### 14.2 Heartbeat scheduling

Default interval is 15 minutes. Startup heartbeat is delayed briefly so telephony state has time to initialize.

### 14.3 Payload boundary

Telemetry receives only status/counters. It must remain separate from content-bearing data such as clipboard text, telephone numbers, hotstring text, package text, or local secrets.

README disclosure is part of the architecture contract: payload changes and documentation changes belong in the same change series.

## 15. Diagnostics architecture

### 15.1 Baseline logging

The normal application maintains a bounded/buffered background debug log and flush scheduling. It is intended to provide useful troubleshooting context without enabling highly detailed/sensitive tracing all the time.

`LogActivityCheckpoint(label, tekst)` is the one exception to the buffered write path: it calls `DebugLog()` and then `FlushDebugLog()` immediately, used at a handful of points in the call-window/call-action flow so the last point reached survives a hung main process instead of being lost in a not-yet-flushed buffer.

The developer-only debug UI is gated by Windows account in current code.

Retention is enforced per log entry, not per file: `RunDiagnosticsMaintenance()` runs once at startup and then on a repeating 24-hour timer, and `PruneExpiredDebugLogEntries()` removes individual entries older than seven days from both the active `debug.log` and the rotated `debug.log.oud`, based on each entry's own leading timestamp rather than file modification time (see `docs/DECISIONS.md` D-044). This exists independently of, and does not change, the ~2 MB size-based rotation in `FlushDebugLog()`.

### 15.2 Integrated problem reporting and extended logging

The current DocBot 2.4 code contains the `Probleem melden...`
flow. Help and the tray menu open the same reporting GUI and session state.
`ProblemReportSession` is held in memory and tracks the phase, consented logging
state, start time, user description, temporary log path, and finalization lock.

The data flow is:

```text
direct report
  -> optional user description + redacted standard log
  -> temporary report directory with loose files (no ZIP)
  -> Outlook draft (files attached individually) or explicit manual fallback

explicit consent
  -> temporary extended log under %LocalAppData%\DocBot
  -> raw copies of diagnostic events (telemetry webhook remains redacted)
  -> executed hotstring trigger/replacement + detailed SMS/UIA events
  -> stop logging and flush buffers before packaging
  -> description + standard log + extended log as loose files in %TEMP%
  -> Outlook draft (files attached individually) or explicit manual fallback
```

Architectural boundaries:

- the standard log remains centrally sanitized at all times;
- unredacted detailed logging cannot start without the explicit checkbox;
- runtime hotstrings are re-registered on session start/stop so modes that
  normally use native replacement can be observed only during consent;
- closing the GUI preserves the in-memory reporting session, while process
  exit/restart stops it and deletes the temporary extended log;
- local configuration is never added to the report package;
- report files are attached to Outlook individually rather than zipped —
  building the ZIP through the Explorer shell namespace proved unreliable
  (or entirely unavailable) on some group-policy/EDR-hardened workplaces,
  causing report finalization itself to fail (see `DECISIONS.md` D-041);
- finalization stops extended logging before Outlook or fallback work, so an
  external mail failure cannot leave the UI claiming that logging is active;
- successful completion resets the in-memory session and removes its
  detailed log; the temporary report *directory*'s lifecycle is now
  independent of that session reset (see below) rather than tied to it;
- Outlook automation failure degrades to `mailto:` where possible, Explorer
  opening the report directory, and visible manual attachment instructions.

**Report-directory lifecycle (see `docs/DECISIONS.md` D-044):** the
temporary `%TEMP%\DocBot_diagnose_<stamp>` directory is not kept
indefinitely. On the Outlook success path, `OpenProblemReportEmail()`
deletes it only after verifying Outlook's attachment count matches and
`mail.Display()` has succeeded — at that point the file bytes already live
inside the mail item, independent of the temp files, and any earlier
failure in that same code path still reaches the fallback with an intact
directory. On the manual-fallback path, `OpenProblemReportFallback()`
deliberately leaves the directory in place (the user may still need to
attach the files by hand) and instead asks explicitly whether it can be
cleaned up now, defaulting to "no". Whatever is left behind by either
path — an abandoned fallback directory, or one orphaned by a crash between
directory creation and finalization — is bounded by the same daily
`RunDiagnosticsMaintenance()` timer as the standard-log retention above:
`PruneAbandonedProblemReportDirs()` deletes any `DocBot_diagnose_*`
directory older than seven days, based on the timestamp DocBot encodes in
the directory name itself. The loose extended-log file written by
`StartExtendedProblemLogging()` (`%LocalAppData%\DocBot\problem-report-<stamp>.log`)
has the same seven-day backstop via `PruneAbandonedExtendedLogFiles()` — it
exists because `DeleteProblemReportExtendedLog()` only knows the path of
the *current* session's file, so a file orphaned by a crash, a forced
process kill, or a Windows restart mid-session had no other cleanup path.
All three sweeps log a one-line summary via `DebugLog()`, so their behavior
is observable in the standard log rather than silent.
`PruneExpiredDebugLogFile()` logs only when it actually removes entries,
to avoid daily noise on an already-clean log. `PruneAbandonedProblemReportDirs()`
and `PruneAbandonedExtendedLogFiles()` log unconditionally on every run —
deliberately, on project-owner request, so the log itself is ongoing proof
that the seven-day cleanup ran and found nothing, not just an absence of
loud failure (see `docs/DECISIONS.md` D-044 addendum 3).

The project owner completed the dedicated compiled-Windows validation of the
RC2 flow on 2026-08-09, including ZIP behavior, Outlook/fallback cases,
session state, and sensitive-data boundaries — predating the switch to loose
attachments in D-041. The broader full-RC3 acceptance test, covering the
loose-attachment behavior together with the rest of the application, was
subsequently completed and accepted before the 2.2 release (see
`docs/TODO.md`). A compiled test build of the D-044 retention/cleanup
behavior (2026-08-17) confirmed both the standard-log retention and the two
directory/file sweeps work correctly on a managed Windows workplace.

## 16. Update/restart architecture

The deployed app may be running from a central/shared environment. Update coordination uses a `signal.txt` file polled by clients.

The build/deployment batch can:

- request client shutdown through the signal;
- attempt replacement repeatedly for a bounded period;
- verify copied executable bytes;
- always remove the temporary update signal;
- register/use a one-shot scheduled Windows task to restart the application;
- preserve whether the application had been active, backgrounded, or minimized.

This mechanism is operationally important; do not replace it with a simple overwrite while the executable may still be running.

## 17. Third-party dependency policy

Bundled external libraries live under one directory per library:

```text
ThirdParty/<library>/source
ThirdParty/<library>/LICENSE
```

Direct include paths point to those locations. Earlier temporary root-level include shims were removed.

When moving or replacing a third-party library, update together:

- source/include paths;
- the original license file;
- README file listing;
- `AGENTS.md`;
- `CLAUDE.md`.

## 18. Licensing architecture boundary

DocBot's own license and third-party licenses are different concerns.

- DocBot 2.2+ uses the repository's noncommercial project license.
- Third-party JXON, ColorButton, and UIA-v2 retain their original licenses.

Do not assume the project license can replace third-party notices.

## 19. Testing and validation reality

There is no comprehensive automated test suite today. Validation has historically consisted of some combination of:

- source/diff inspection;
- GitHub workflow checks;
- `git diff --check`;
- manual functional testing by the project owner on Windows;
- real internal-network testing for telephony;
- compiled-executable testing for release candidates.

Since PR #19, one automated gate exists: `.github/workflows/ahk-syntax-check.yml`
runs `AutoHotkey64.exe /Validate` on a `windows-latest` GitHub Actions
runner against `DocBot.ahk` on pull requests that touch `.ahk` files, using
`DocBot.local.example.ahk` as safe CI configuration. It catches genuine AHK
v2 parse/syntax errors — including the multiline-concatenation class of
regression described in D-033 — before manual Windows testing. It does not
check runtime logic, telephony/SMS/UIA behavior, or GUI rendering; those
still require the manual and internal-network validation above. The check
reached `main` as part of the 2.2 release (via `release/2.2-rc`) and is
being brought back to `develop` in the same step (see `docs/TODO.md`).

A GUI-subsystem executable such as AutoHotkey can show a blocking error
dialog on some parse failures even when told to write errors to stdout, so
the workflow does not simply `Wait` on the process; it enforces its own
`WaitForExit` timeout and force-kills a stuck process rather than trusting
AutoHotkey to exit on its own. This is a reusable pattern for any future
CI step that shells out to a Windows GUI executable.

For changes touching internal telephony, SMS/UIA, managed-Windows rendering, build/deployment, or OneDrive behavior, static inspection is not enough.

A second gate, added alongside the schema-migration registry
(`docs/MIGRATIONS.md`), runs in the same job right after the syntax check:
`AutoHotkey64.exe DocBot.ahk --selftest`. `tests/SelfTests.ahk` (`#Include`d
from `DocBot.ahk`, inert unless started with that exact argument) exercises
pure migration-support logic — `ReadSchemaVersion()`/
`RejectNewerSchemaVersion()` and the idempotency of
`AddMissingDefaultHotstrings()`/`AddMissingDefaultSpeedDials()`/
`NormalizeHotstringItem()` — without touching file I/O, the GUI, or the
network. This is deliberately narrow: AutoHotkey v2's top-level
execution-order constraint (§3) means a script that `#Include`s `DocBot.ahk`
runs its full auto-execute section, so genuine unit-test isolation for
GUI-/storage-coupled code is not practical without the kind of
modularization `docs/TODO.md` P2 "Consider gradual modularization after
2.2" explicitly treats as future, non-casual work. See `tests/README.md` for
what is and is not covered, and D-037 for why this still does not replace
manual/Windows functional validation.

## 20. Safe extension guidelines

When adding functionality:

1. identify which persistent schema/profile is affected;
2. preserve stable IDs and user overrides;
3. avoid adding new global startup dependencies below auto-execute;
4. do not repurpose the clipboard;
5. keep optional/network integrations nonfatal unless the core feature truly cannot operate;
6. keep secrets/local endpoints out of Git;
7. update telemetry disclosure if and only if payload/configuration behavior changes;
8. update README changelog for user-visible release changes;
9. increment branch AppVersion in every commit that changes `DocBot.ahk`;
10. run an actual AutoHotkey v2/Windows validation before declaring the change complete.
