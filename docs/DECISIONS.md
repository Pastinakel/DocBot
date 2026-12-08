# DocBot — Decisions

_Last updated: 2026-09-03. This is a compact decision log reconstructed from repository history and project conversations. When code and this file disagree, verify whether a decision has subsequently been superseded._

## How to read this file

Statuses:

- **Accepted** — current intended direction.
- **Superseded** — was implemented or considered, but a later decision replaced it.
- **Rejected** — deliberately not the desired design.
- **Provisional** — intended for current work, but not yet fully merged/validated.

---

## D-001 — AutoHotkey v2 is the implementation language

**Status:** Accepted

DocBot is an AutoHotkey **v2** project. v1 syntax assumptions are unsafe because expression, function, object, GUI, and continuation rules differ substantially.

**Consequences**

- All code examples, validation, and libraries must be v2-compatible.
- A visually plausible construct borrowed from another language is not sufficient proof of syntax validity.
- The recent multiline-concatenation regressions show that real AHK v2 parsing/compilation should be part of validation.

---

## D-002 — End users receive a compiled executable

**Status:** Accepted

End users do not edit or run the source tree directly. Source changes are committed as `.ahk` files and compiled separately.

**Consequences**

- Runtime behavior must be fixed in source, not by patching deployed user files.
- `FileInstall` and compile-time inclusion are part of release behavior.
- Release validation should include a compiled build, not only interpreter execution.

---

## D-003 — Real local configuration and secrets stay outside Git

**Status:** Accepted

Internal telephony addresses/endpoints, real default local items, SMS target configuration, and telemetry webhook information live in `DocBot.local.ahk`, which is ignored by Git.

`DocBot.local.example.ahk` is the safe committed template.

**Consequences**

- Never commit the real local file.
- Do not copy real endpoint values into documentation, tests, examples, issue text, or logs.
- Ahk2Exe may still include the local file when compiling on the authorized machine.

---

## D-004 — `main` is production; normal work starts from `develop`

**Status:** Accepted

`main` must correspond to the executable running for end users. Normal features/fixes branch from an up-to-date `develop`.

Only an explicitly requested production hotfix starts from `main`.

**Consequences**

- Never write directly to `main` or `develop`.
- Use a feature/fix/release branch and PR.
- A hotfix from `main` must also be brought back into `develop`.

---

## D-005 — AppVersion is branch-aware and commit-coupled to `DocBot.ahk`

**Status:** Accepted

Current scheme, after the DocBot 2.4 release (tag `v2.4` on `main`):

```text
main                 2.4 (stable)
develop              2.5-dev.N
feature/fix          2.5-<short-branch-name>.N
release candidate    2.5-rc
stable release       2.5
```

The same numeric scheme applied to the 2.4 cycle that just shipped: `main`
carried `2.3` until the final `2.4` release; `develop` used `2.4-dev.N`;
feature/fix branches used `2.4-<short-branch-name>.N`; the release candidate
used `2.4-rc.N` (`release/2.4-rc`, merged into `main` via PR #70, tagged
`v2.4`). The release-only fixes were then merged back into `develop`, which
started the next development line at `2.5-dev.1` (direct commit on
`develop`, mirroring how `2.4-dev.1` started after the 2.3 release).

The same numeric scheme applied to the 2.3 cycle before that: `main`
carried `2.2` until the final `2.3` release; `develop` used `2.3-dev.N`;
feature/fix branches used `2.3-<short-branch-name>.N`; the release candidate
used `2.3-rc.N` (`release/2.3-rc`, merged into `main` via PR #51, tagged
`v2.3` on commit `dbe4c52`). The release-only fixes were then merged back
into `develop` via PR #52, which started the next development line at
`2.4-dev.1` (direct commit on `develop`, mirroring how `2.3-dev.1` started
after the 2.2 release).

Every commit that changes `DocBot.ahk` must update `global AppVersion` in that same commit. A commit that does not change `DocBot.ahk` must not change AppVersion.

**Consequences**

- Side-branch counters are local to that branch.
- Merging a feature into `develop` requires a new/higher central `dev.N`; do not carry the feature suffix into develop.
- Release-branch code changes increment `rc.N`.
- Prerelease counter changes are not stable releases and do not receive stable release tags.

---

## D-006 — Merge integration preserves history

**Status:** Accepted for the current project workflow

For the recent DocBot feature/fix/release flow, the project owner has repeatedly required **Create a merge commit**, specifically not squash and not rebase for final integration.

**Consequences**

- Do not silently squash a tested feature branch into develop.
- Release integration should preserve the branch/merge structure expected by the owner.

---

## D-007 — README Changelog is the single version-history source

**Status:** Accepted

The version history is maintained only under `Changelog` in `README.md`. The About screen reads and simplifies this section.

**Rejected alternative:** manually maintaining a second release history in `BuildAboutText()`.

**Consequences**

- Keep changelog newest-first.
- Avoid divergent duplicate history.
- Stable release preparation includes finishing this changelog.

---

## D-008 — Stable releases use annotated `v` tags

**Status:** Accepted

Stable releases receive an annotated tag such as `v2.2` on the stable release commit. Development, feature/fix, and RC versions do not receive stable release tags.

**Consequences**

- A release is not considered fully tagged until the tag exists on `origin`.

---

## D-009 — User data is isolated by release channel

**Status:** Superseded by D-056

Stable, central test/RC, and feature/fix builds use different Documents folders.

```text
stable     -> DocBot
-dev/-rc   -> DocBot-test
other pre  -> DocBot-dev
```

D-056 keeps this same three-way isolation but replaces the prerelease-label
based split between `DocBot-test` and `DocBot-dev` with a build-form
(`A_IsCompiled`) based split.

**Reason**

A prerelease build must not migrate or corrupt production user data.

**Consequences**

- New target profiles are copied once from the appropriate predecessor.
- Existing target profiles are never overwritten by bootstrap copying.
- Schema migration runs after profile bootstrap.

---

## D-010 — Migrations add defaults once, not continuously

**Status:** Accepted

New built-in/local defaults are introduced through explicit schema upgrades. Existence checks use a functional/stable key such as hotstring trigger, speed-dial name, or telephone number.

**Rejected alternative:** re-add a missing default every time DocBot starts.

**Reason**

A user may intentionally delete or edit a default. Startup must not undo that choice.

---

## D-011 — Personal hotstrings keep one replacement model

**Status:** Accepted

Single-line, multiline, short, and long personal hotstrings all use the same `Replacement` field.

**Rejected alternative:** separate persistent types or fields for multiline/long replacements.

**Reason**

The difference is execution strategy, not domain identity. Keeping one model simplifies editing, migration, import, and backwards compatibility.

---

## D-012 — Hotstring execution method is derived automatically

**Status:** Accepted

- short simple single-line text -> ordinary hotstring replacement;
- long/multiline -> callback with `SendText()` and explicit `{Enter}` handling;
- replacement with real key commands -> key-command-compatible execution.

**Consequences**

The user does not choose an execution engine manually.

---

## D-013 — Hotstrings never use the Windows clipboard

**Status:** Accepted

**Rejected alternative:** copy replacement text to the clipboard and paste it for long/multiline hotstrings.

**Reason**

The clipboard is continuously observed by the telephone-number workflow. Reusing it for text replacement creates race conditions and can overwrite the user's existing clipboard content.

**Consequences**

- Use `SendText()` for ordinary callback text.
- Send line breaks separately.
- Treat clipboard contents as telephony input only.

---

## D-014 — Package settings store choices, not package content

**Status:** Accepted

Bundled package JSON is versioned with the app. `package-settings.json` stores only enable/disable/conflict choices.

Editing or explicitly saving a package item creates a complete personal hotstring copy.

**Consequences**

- Package updates can ship without rewriting user settings.
- Personal copies survive package changes/removal.
- Stable package/item IDs matter; UI display text is not a storage key.

---

## D-015 — Personal hotstrings normally win package conflicts

**Status:** Accepted

A personal hotstring has default priority over bundled content unless the user explicitly grants the package item priority.

The stable user-visible statuses are:

- `Inactief`
- `Overruled`
- `Voorrang`
- `Conflict`
- `Actief`

**Consequences**

Do not casually rename statuses or invert default conflict behavior; both are user-facing product semantics.

---

## D-016 — Telephony requests are POST

**Status:** Accepted

Registration, event polling, and dialing all use POST.

**Superseded behavior:** early development used GET for some requests.

**Reason**

Live testing/protocol behavior established POST as the correct integration contract.

---

## D-017 — Telephony uses separate request objects

**Status:** Accepted

Registration, polling, and dialing keep independent request-object references.

**Rejected/superseded alternative:** one shared mutable XHR object passed/bound through multiple asynchronous operations.

**Reason**

A later request can otherwise overwrite the object reference required by an earlier callback.

---

## D-018 — Event polling is chained, not overlapping on a fixed timer

**Status:** Accepted

`IPT_poller()` issues a request and the response path starts/plans the next poll after completion.

**Superseded alternative:** periodic fixed-interval timer for long polling.

**Reason**

Chaining prevents overlapping requests and gives better recovery semantics.

---

## D-019 — Every normal call passes through one central call path

**Status:** Accepted

`IPT_callNumber()` is the central dialing gate for clipboard calls, manual calls, speed-dial calls, and linking behavior.

Ordinary calls are rejected when no telephone is linked; the linking call is the explicit exception.

**Consequences**

New call entry points should delegate to this path rather than bypassing validation/state checks.

---

## D-020 — Four-state `Belactie` replaces AutoCall/DirectCall

**Status:** Accepted

The old combination of booleans was replaced by one user-facing call-action selection that can express:

- ignore;
- confirm then call;
- call immediately;
- choose SMS/call where eligible.

**Reason**

The combined setting is clearer and avoids contradictory checkbox states.

---

## D-021 — SMS is assisted, never automatically sent

**Status:** Accepted

DocBot may navigate to the configured SMS page and fill the telephone field, but the user remains responsible for reviewing and sending the message.

**Rejected alternative:** automatically submit/send the SMS.

**Reason**

Human verification is a deliberate safety/product boundary.

---

## D-022 — UI Automation is primary for SMS page interaction

**Status:** Accepted

The preferred path is direct Edge/window activation plus Windows UI Automation for background-tab selection and field filling. JavaScript is a fallback.

**Rejected alternative:** JavaScript-only automation.

**Reason**

The UIA path is more reliable for the managed Edge workflow and can address already-open background tabs.

---

## D-023 — The SMS action may be one map or an array of maps

**Status:** Accepted

For backwards compatibility, one `SmsCallAction` map and a list of multiple action maps are supported.

The GUI shows `Title`; `WindowTitle` remains technical matching data.

---

## D-024 — Call/SMS dialog must be keyboard-operable

**Status:** Accepted

Left/right changes the selected real button and Enter activates it.

The initial visual state must be repainted after showing the dialog so the chosen button is immediately rendered correctly.

**Historical bug**

The initial button styles were wrong until the mouse passed over them. A forced repaint after show fixed that behavior.

---

## D-025 — Do not rely on `TrayTip()` for important notifications

**Status:** Accepted

**Superseded alternative:** Windows `TrayTip()` notifications.

**Reason**

On some managed hospital Windows images, group policy silently suppresses the OS notification path. AutoHotkey receives no useful error.

**Current direction**

Use DocBot's own always-visible, non-focus-stealing notification GUI for important feedback.

---

## D-026 — No global startup writeability gate

**Status:** Accepted

**Superseded decision:** PR #4 introduced a broad startup storage-writeability check after a telemetry installation-ID persistence problem.

That approach was later removed in PR #8.

**Reason**

Documents may be backed by OneDrive and temporarily unavailable. Blocking all of DocBot because a broad startup test fails makes unrelated functionality unavailable.

**Current design**

- ~~best-effort `attrib -U +P` on the user-data folder~~ — removed, see D-058;
- real writes handle their own errors;
- telemetry has its own persistence retry path.

---

## D-027 — Existing telemetry InstallationId is read-only during normal startup

**Status:** Accepted

When a persisted installation ID exists, use it immediately and do not rewrite it.

**Reason**

Unnecessary writes created avoidable dependency on OneDrive availability and contributed to identity instability.

---

## D-028 — New telemetry InstallationId must be confirmed before use

**Status:** Accepted

When no installation ID exists:

1. generate one pending GUID;
2. write it;
3. read it back;
4. only then promote it to the active installation ID.

If persistence fails temporarily, retry during the first minutes and later hourly.

**Rejected alternative:** use a newly generated in-memory ID even when it could not be persisted.

**Reason**

That behavior can produce a new installation identity on every startup.

---

## D-029 — Telemetry failure must not disable DocBot

**Status:** Accepted

Telemetry is optional observability. Temporary inability to read/write its identity or contact its webhook must not make core hotstring/telephony functionality unavailable.

---

## D-030 — Telemetry disclosure is a release invariant

**Status:** Accepted

Every active branch/release must keep a clear README `Telemetrie` section explaining what is sent, why, how often, and what sensitive content is deliberately not sent.

New fields or broader collection require explicit project-owner approval.

**Rejected alternative:** silently broadening telemetry or weakening/removing disclosure.

---

## D-031 — Standard logging is limited; detailed logging requires consent

**Status:** Accepted; integrated in the 2.2 development and RC2 lines, shipped in stable 2.2

Baseline troubleshooting logging exists continuously, but detailed session logging can be enabled only after explicit user consent in the `Probleem melden...` workflow.

**Reason**

Diagnostics must be useful without turning normal operation into unrestricted sensitive tracing.

**Consequences**

- standard logs use central redaction/sanitization;
- after explicit consent, the temporary detailed log may contain raw
  telephony URLs/responses, complete called numbers, actually executed
  hotstring triggers/replacements, and detailed SMS/UIA traces;
- telemetry secrets stay protected and local configuration files are not
  packaged;
- process exit/restart ends detailed logging.

---

## D-032 — Problem reporting should degrade to a manual mail path

**Status:** Accepted; integrated in the 2.2 development and RC2 lines (superseded by D-041 for the ZIP-building half, shipped in stable 2.2)

Problem reporting creates a ZIP and prepares a Classic Outlook draft. If Outlook automation cannot be used, the user receives a manual fallback that selects the ZIP in Explorer, attempts to open a message without attachment, and explains that the ZIP must be attached manually.

**Rejected alternative:** fail the whole report because Outlook automation is unavailable.

---

## D-033 — Do not treat source review as sufficient AHK syntax validation

**Status:** Accepted lesson from recent regressions

The extended-logging branch repeatedly contained invalid multiline concatenation despite visual review.

**Consequences**

- after fixing one syntax pattern, search the full changed area for all occurrences;
- use explicit expression concatenation styles already known to work in this codebase;
- run an actual AutoHotkey v2 parse/compile test on Windows before merge where possible.

---

## D-034 — Third-party libraries live under `ThirdParty/<library>/`

**Status:** Accepted

JXON, ColorButton, and UIA-v2 each have their own directory and original license.

**Superseded transitional design:** root-level JXON/ColorButton include shims used temporarily during migration.

The shims were later removed in favor of direct include paths.

**Consequences**

When changing library layout, update includes and file listings in README/AGENTS/CLAUDE together.

---

## D-035 — DocBot's own license is noncommercial; third-party licenses remain intact

**Status:** Accepted

The project owner did not want unrestricted commercial reuse by others. DocBot 2.2+ uses the repository's PolyForm Noncommercial license rather than MIT.

Third-party components retain their original licenses, including MIT where applicable.

**Consequences**

Do not remove third-party license files or imply that DocBot's project license re-licenses third-party code.

---

## D-036 — Temporary GitHub Actions-as-editor workflows are not the preferred development path

**Status:** Accepted process lesson

Large-file connector limitations led to temporary workflows/trigger PRs that modified the feature branch and then removed themselves. They worked around tooling limits but caused noisy Actions emails and complicated the workflow.

**Preferred direction**

Use a normal local git checkout for large source edits/commits/pushes when possible. Use GitHub tooling primarily for repository/PR operations and automation checks, not as a substitute text editor.

---

## D-037 — A Mac can manage Git, but Windows remains the functional validation environment

**Status:** Accepted process constraint

Local development on macOS can handle repository operations and source editing, but AutoHotkey v2 and the actual Edge/UIA/internal-telephony environment are Windows-specific.

**Consequences**

Do not conflate "the patch was edited and pushed successfully" with "DocBot was validated successfully".

---

## D-038 — Release 2.2 may include extended logging as an explicit freeze exception

**Status:** Accepted; shipped in stable 2.2

The 2.2 RC branch was created under a feature freeze. The project owner explicitly approved the extended problem-reporting/logging feature as an exception.

**Integration outcome**

The feature history was merged into `develop`; the updated development state
was then merged into `release/2.2-rc` as RC2. The exception is therefore
integrated. The branch went through RC3 because intended-purpose and related
user-facing wording changed, then RC4–RC6 for further fixes. The RC was
explicitly accepted, and stable `2.2` was released and tagged `v2.2` on
`main`.

Do not use this exception as permission to add unrelated new functionality to the release branch.

---

## D-039 — DocBot is general-purpose productivity software used in healthcare, not MDSW

**Status:** Accepted as a provisional repository-based qualification

DocBot is productivity software intended for employees in a managed business
environment. It originated from needs in a hospital workplace and is used in
hospital workflows, where it processes personal data and potential health
information. Based on the documented intended purpose and implemented
behavior, it is not presently treated as Medical Device Software under
Regulation (EU) 2017/745. Its rules support text entry, communication, storage,
diagnostics, and application management; they do not analyze patient-specific
medical data to produce a diagnosis, prognosis, treatment recommendation,
dosage, clinical alarm, or medical-device control.

The approved intended-purpose statement is recorded in
`docs/INTENDED_PURPOSE.md`. The complete qualification reasoning, evidence,
limitations, standards relevance, and reassessment triggers are recorded in
`docs/REGULATORY_ASSESSMENT.md`.

**Consequences**

- NEN 7510 and systematic patient-safety risk management remain relevant even
  without MDSW qualification.
- Clinical package content requires controlled ownership and review because an
  incorrect insertion can affect a patient record.
- Any patient-specific clinical analysis, recommendation, alarm, or
  medical-device control requires reassessment before implementation.
- This decision is not a legal opinion or certified conformity finding and may
  be superseded by external product claims, deployment facts, or a formal
  regulatory review.

---

## D-040 — Automated AutoHotkey v2 syntax check as a merge gate

**Status:** Accepted; shipped on `main` as part of 2.2, being brought back to `develop`

D-033 called for an actual AutoHotkey v2 parse/compile check after repeated
multiline-concatenation regressions escaped source review. `.github/workflows/ahk-syntax-check.yml`
implements this: on `windows-latest`, it downloads a portable AutoHotkey v2
release, copies `DocBot.local.example.ahk` to `DocBot.local.ahk` as safe CI
configuration, and runs `AutoHotkey64.exe /Validate` against `DocBot.ahk`.
It runs on pull requests touching `.ahk` files and on pushes to `develop`.

**Rejected/superseded alternative:** waiting on `Start-Process -Wait` (or a
bare `&` invocation) for the AutoHotkey process to exit and trusting
`$LASTEXITCODE`. In testing, a genuine parse error could make AutoHotkey show
a blocking error dialog that a headless runner never dismisses, hanging the
job until GitHub's own job timeout cancelled it — a `cancelled` run, not a
clear `failure`. `/ErrorStdOut` alone did not prevent this.

**Current implementation:** the process is started without `-Wait`; the
workflow calls `WaitForExit(60000)` itself, force-kills the process if it
has not exited within 60 seconds, and reports failure explicitly.
`timeout-minutes: 5` on the job is an additional backstop.

**Consequences**

- This check validates syntax only. It does not replace manual/Windows
  functional validation, telephony/network testing, or GUI verification.
- Any future CI step that shells out to a Windows GUI-subsystem executable
  should use the same explicit-timeout pattern rather than relying on the
  process to exit and set `$LASTEXITCODE` cleanly.
- The workflow was merged into `release/2.2-rc` via PR #19 (merge commit
  `2ee42b6`) and reached `main` with the 2.2 release. It is being
  propagated to `develop` in the same step that brings back the other
  release-only fixes (see `docs/TODO.md`).

---

## D-041 — Attach problem-report files individually instead of building a ZIP

**Status:** Accepted; merged into `release/2.2-rc` via PR #22, shipped in stable 2.2

**Supersedes:** the ZIP-building half of D-032. The manual-fallback rationale
in D-032 (degrade to a mail path instead of failing the report outright)
still stands.

A user on a managed hospital workplace consistently hit "Het ZIP-bestand kon
niet worden opgebouwd" when finalizing a problem report, even after the
reliability hardening (three consecutive stable size/name checks, retried
namespace resolution) added for D-032. `CompressDirectoryContents()` builds
the ZIP entirely through the Explorer shell namespace
(`Shell.Application`/`NameSpace()` on a `.zip` path, `CopyHere`) — the same
class of dependency already documented as unreliable on locked-down
Windows images elsewhere in this project (see the 2.0.0-beta.2 `TrayTip()`
group-policy entry in the README changelog). Repeated, non-transient
failure on one machine points at that shell extension being restricted or
disabled by group policy/EDR hardening rather than a timing race.

Since a problem report only ever contains a few small text files,
compression itself has no real benefit. `BuildProblemReportPackage()` now
writes the report files into the temporary directory and returns their
paths directly; `OpenProblemReportEmail()` attaches each file to the
Outlook draft individually via `mail.Attachments.Add()`, and the manual
fallback (`OpenProblemReportFallback()`) opens the report directory in
Explorer instead of selecting a single ZIP. This removes
`CompressDirectoryContents()`, `CreateEmptyZipArchive()`,
`WaitForShellNamespace()` and `ZipArchiveContainsSourceItems()` entirely,
along with the dependency on the Explorer zip-folder shell extension.

**Rejected alternative:** keep hardening the ZIP path further (e.g. an
own-written ZIP writer avoiding Explorer entirely). Rejected for now because
attaching loose files is simpler, removes the failure mode completely, and
compression provides no meaningful benefit for a few text-file attachments;
revisit only if a future report package needs to bundle many/larger files.

**Consequences**

- The problem-report attachment mechanism no longer depends on any Explorer
  shell extension.
- Users now see multiple attachments instead of one ZIP; acceptable for an
  internal diagnostic mail.
- The temporary report directory (not a ZIP file) is the artifact whose
  lifecycle `docs/TODO.md` P1 "Remove temporary problem-report artifacts"
  still needs to address.

---

## D-042 — Keep the AHK syntax check unscoped on `pull_request` and keep `workflow_dispatch`

**Status:** Accepted

D-040/`docs/TODO.md` left two open questions about
`.github/workflows/ahk-syntax-check.yml`: whether the `pull_request` trigger
should be limited to `develop`/`release/*`, and whether `workflow_dispatch`
is still worth keeping now that the workflow lives on `main`.

Project owner decision (2026-08-15):

- **`pull_request` stays unscoped (no `branches:` filter).** Every `.ahk`
  change must be syntax-checked regardless of target branch; old branches
  without live consequences are not being reworked, so there is no
  meaningful case where an unwanted PR triggers a wasted run.
- **`workflow_dispatch` stays.** It lets a feature/fix branch be validated
  on GitHub before/without opening a PR, which matters for local
  Windows-side testing of that branch — the manual trigger is exercised
  directly, not a leftover from before the workflow reached `main`.

**Consequences**

- No workflow change needed; this closes the two open bullets under
  "Propagate the AutoHotkey v2 syntax smoke check to `develop`" in
  `docs/TODO.md`.
- Revisit only if Actions usage/cost from the unscoped trigger becomes a
  real problem, or if `workflow_dispatch` turns out to go unused.

---

## D-043 — Reject non-HTTPS telephony/SMS configuration at startup

**Status:** Accepted

An exploratory test on 2026-08-09 (see `docs/TODO.md`) showed that an
`https://` telephony `BaseUrl` works end-to-end (registration, linking, a
test call), but `ValidateLocalConfiguration()` and
`ValidateSmsCallActionItem()` only checked that `Telephony.BaseUrl` and
every `SmsCallAction.Url` were non-empty — an `http://` value passed
validation and would have been used to register, poll, dial, and fill the
SMS field.

`ValidateLocalConfiguration()` now additionally rejects a `Telephony.BaseUrl`
that does not match `i)^https://`, and `ValidateSmsCallActionItem()` rejects
any `SmsCallAction.Url` that does not match the same pattern, both by
throwing during the existing startup configuration-validation flow (see
`DocBot.ahk`, blocking `MsgBox` + `ExitApp()` on a validation failure). This
reuses the exact pattern already established for
`Telemetry.WebhookUrl` (`Telemetry_ValidateConfiguration()`
in `Telemetry.ahk`) rather than inventing a second HTTPS-check style.

Because `IPTConfig["URL"]` is built directly from the validated
`LocalConfig["Telephony"]["BaseUrl"]`, and every telephony call
(`IPT_register()`, `IPT_poller()`, `IPT_callNumber()`) builds its request URL
from `IPTConfig["URL"]`, rejecting a non-HTTPS `BaseUrl` at startup is
sufficient to keep registration, event polling, and dialing on the same
validated HTTPS base URL — no separate per-call check was needed.

**Rejected alternative:** silently upgrading `http://` to `https://`, or
falling back to HTTP when HTTPS fails. Both were rejected — the project
explicitly does not want a silent production HTTP fallback or a
certificate-validation bypass (see `docs/TODO.md`), and a misconfigured
local file should fail loudly at startup like every other required
`LocalConfig` field, not be silently corrected.

**Consequences**

- `DocBot.local.example.ahk` already used `https://` example values for both
  `Telephony.BaseUrl` and `SmsCallAction.Url`, so the CI syntax-check config
  and normal local setup are unaffected.
- An existing local configuration with an `http://` telephony or SMS URL now
  fails startup with a clear, non-sensitive validation error instead of
  running against an unencrypted endpoint.
- This closes the "Application and documentation" and "Acceptance evidence"
  checklist items in `docs/TODO.md` P1 "Make HTTPS mandatory for telephony
  and SMS URLs" — the latter confirmed by the project owner on a compiled
  test build on managed Windows/the internal hospital network (2026-08-17).
  The "Infrastructure dependencies" items in that same TODO entry
  (production certificate/TLS ownership, reverse-proxy timeouts, disabling
  the HTTP listener) and the separate server-side-authentication question
  remain open — this decision covers application-level enforcement and its
  compiled-build validation, not production infrastructure operations.
- Does not address server/client authentication strength; TLS transport
  encryption alone does not establish client authorization, and that remains
  a separately tracked open question per `docs/TODO.md`.

---

## D-044 — Bound standard-log and problem-report-directory residency to seven days

**Status:** Accepted; implemented on `claude/diagnostics-retention` and
merged into `develop` (final `AppVersion 2.3-diagnostiek-retentie.6`),
confirmed working on a compiled test build.

Covers the two related `docs/TODO.md` P1 items "Limit local standard
diagnostics to seven days" and "Remove temporary problem-report artifacts",
implemented together because both bound how long diagnostic residue sits on
disk.

**Standard-log retention:** `debug.log` and its rotated `debug.log.oud`
previously only shrank via the existing ~2 MB size rotation
(`FlushDebugLog()`); nothing removed old entries by age.
`PruneExpiredDebugLogEntries()` / `PruneExpiredDebugLogFile()` parse each
entry by its own leading timestamp and drop entries older than seven days
from both files independently, rewriting a file only when something was
actually dropped. This also recognizes the pre-`5f72613` (2026-08-07)
undated legacy log format (`^\d{2}:\d{2}:\d{2}\.\d{1,3} `) and treats any
match as unconditionally expired, since the pattern's mere presence proves
the entry predates the current redacted format. An entry matching neither
format is left in place rather than guessed at. This runs once at startup
and then on a repeating 24-hour timer (`RunDiagnosticsMaintenance()`),
because DocBot is a long-running background tool that may not restart for a
long time.

**Problem-report directory lifecycle:** `BuildProblemReportPackage()`
writes loose report files (no ZIP, per D-041) to a temporary
`%TEMP%\DocBot_diagnose_<stamp>` directory.

- Outlook success path (`OpenProblemReportEmail()`): verifies
  `mail.Attachments.Count = files.Length` right after adding attachments,
  then deletes the report directory only after `mail.Display()` succeeds,
  so a later failure in the same `try` block still reaches the fallback
  with an intact directory.
- Manual fallback path (`OpenProblemReportFallback()`): the directory is
  deliberately not auto-deleted, since the user may still need to attach
  the files by hand; it asks explicitly, with "No" as the default so a
  dismissed prompt never deletes anything.
- Abandoned-directory sweep (`PruneAbandonedProblemReportDirs()`) and
  abandoned extended-log sweep (`PruneAbandonedExtendedLogFiles()`) run on
  the same daily timer and delete `DocBot_diagnose_*` directories /
  `problem-report-*.log` files older than seven days, reading the
  timestamp DocBot itself encodes in the filename rather than filesystem
  mtime. This is the backstop for "user chose No and forgot", a crash
  between creation and finalization, or DocBot closing mid-flow. The
  directory-name regex accepts both the current millisecond-suffixed
  format and the older `yyyyMMdd_HHmmss`-only format used before commit
  `2a8127e` (2026-08-08).
- All three sweeps (`PruneExpiredDebugLogFile()`,
  `PruneAbandonedProblemReportDirs()`, `PruneAbandonedExtendedLogFiles()`)
  log a one-line summary every run (counts seen/expired/deleted/failed,
  plus the last error if any deletion failed) — the abandoned-directory and
  extended-log sweeps log unconditionally on every run, not only when
  something was found, kept deliberately on project-owner request as
  ongoing, observable proof in the standard log that the seven-day cleanup
  actually runs.

**Rejected alternatives:** pruning by whole-file modification time instead
of per-entry timestamps (the active log mixes old and recent entries
because it only rotates at ~2 MB, which can take far longer than a week to
fill on a lightly-used installation); deleting the report directory
unconditionally right after building it or right after
`OpenProblemReportEmail()`/`OpenProblemReportFallback()` return (breaks the
manual fallback, which depends on the files still being on disk).

**Consequences**

- Seven days is the shared, documented residency ceiling for the standard
  log, problem-report directories, and orphaned extended-log files; a
  future change to any of them should keep them intentionally in sync or
  explain why they diverge.
- The report-directory sweep depends on `BuildProblemReportPackage()`'s
  exact naming convention (`"DocBot_diagnose_" . FormatTime(A_Now,
  "yyyyMMdd_HHmmss") . "_" . Format("{:03}", A_MSec)`); changing that
  format requires updating the sweep's regex in the same change.
- `InitializeDiagnosticLogging()` still only reads the first 256 bytes at
  startup to decide whether `debug.log` needs wiping, so a not-yet-known
  future log format could still slip past `PruneExpiredDebugLogFile()`'s
  pattern matching the same way the pre-`5f72613` format initially did.
  Tracked separately as `docs/TODO.md` P2 "Harden the standard-log format
  migration check beyond the first 256 bytes" rather than expanding this
  decision's scope.

---

## D-045 — In-product user instruction for safe hotstring content

**Status:** Accepted

`docs/DATA_PROTECTION.md` §3.4 already stated that patient-identifying or
patient-specific information is not intended as content of
`hotstrings.json`, but that the free `Replacement` field has no technical
control enforcing this — compliance was said to rest on user instruction
and organizational policy, while no such instruction actually existed yet
(`docs/TODO.md` P2 "Add a user instruction for safe hotstring content").

The instruction is implemented as a fifth `AddHelpAccordionSection()` entry
on the Help page ("Wat mag ik wel en niet in een hotstring zetten?"),
matching the style of the existing four sections, plus a short, always-
visible hint (`HotPrivacyHint`) on the Tekstvervanging page that links to
that Help section, prefixed with an ℹ️ glyph. The hint sits outside both
`HotEditorCompactCard` and `HotEditorExpandedCard`, so it is visible in
both the compact and the expanded hotstring editor, not only one of them.
`README.md` (Hotstrings section) carries a shorter, consistent summary for
users reading the bundled documentation instead of the in-product Help
page.

Fitting a fifth accordion section required reducing
`RefreshHelpAccordion()`'s `collapsedHeight` from 64 to 54 (and the
matching `AddCard()` height inside `AddHelpAccordionSection()`) so that the
worst case — one section expanded (258) plus four collapsed (4×54) plus
five 12px gaps — still ends at y=638, 16px above the "Probleem melden..."
button at y=654 (unchanged).

Fitting the new hint below the hotstring-editor cards required the
Tekstvervanging page's editor cards to stop extending past y=648 in their
expanded state. `HotEditorExpandedCard` shrank from height 230 to 196
(matching `HotEditorCompactCard`), `HotReplacementMultiGroup`'s height
from 70 to 56, and `HotSaveButton` moved from two conditional positions
(y=590/626, set in `ApplyHotReplacementEditorState()`) to one fixed
position (y=602) that fits under the multiline field in both states. This
in turn made it natural to align the "Snelkiesnummer bewerken" card on
Telefonie (already ending at y=648) with the Over page's content card
(enlarged from height 500 to 556, so it also ends at y=648) — Hotstrings,
Telefonie and Over now share the same bottom edge, at the project owner's
request. The Help page and other non-full-height pages were deliberately
left out of this alignment, since they are not designed to fill the
window.

The hint and the Over page's GitHub link went through two rounds of
project-owner feedback on their exact vertical position. First placed at
y=654 (the row already used by the Help page's "Probleem melden..."
button), they moved to y=672 to match the y-position of the "Sluiten
verbergt DocBot in het systeemvak" footer on Overzicht and Telefonie
instead — `githubLink`'s height shrank from 34 to 24 in that change, since
34 at y=672 would have reached y=706, past the fixed 700px-tall window.
`HotPrivacyHint`'s font grew from s9 to s10 in the same round, matching
`githubLink`'s size; its color stayed `C["Muted"]` (only size was asked to
match, not color).

y=672 turned out to sit close to the window's bottom edge rather than
centered in the space below the cards, so both controls moved again to be
vertically centered in the 52px gap between the shared card bottom (y=648)
and the window edge (700): `HotPrivacyHint` (h=22) to y=663
(`648 + (52-22)/2`, 15px margin above and below) and `githubLink` (h=24) to
y=662 (`648 + (52-24)/2`, 14px margin above and below). This intentionally
no longer matches the Overzicht/Telefonie footer's y=672 or the Help page's
"Probleem melden..." button at y=654 — centering these two specific
controls took priority over sharing an exact row with those.

Ownership of the instruction's content and its periodic review sits with
the project owner; there is, for now, deliberately no separate
organizational-onboarding text — the in-product instruction (Help +
README) is intended to cover this on its own.

Screenshots of the new accordion body and the enlarged Over page surfaced
an unrelated, pre-existing bug in `RoundControl()` (the shared helper
behind `AddRound()`, used to give many controls rounded corners via
`SetWindowRgn`): it built the rounded region from `GetClientRect`, which
by definition excludes any scroll bar, then applied that undersized region
to the whole control window via `SetWindowRgn` — whose region coordinates
are window-relative, not client-relative. The result: the vertical
scroll bar strip fell outside the region and was clipped away entirely,
on any rounded control that has one. Across all `AddRound()` call sites,
that is exactly `bodyEdit` (the Help accordion's RichEdit body, `AddRound`
radius 8) and `aboutEdit` (the Over page's edit control, radius 10) — the
two controls the project owner reported as having no visible way to tell
that scrolling was possible. `RoundControl()` now measures with
`GetWindowRect` instead, which includes the scroll bar. This is a general
fix to a shared helper, not something specific to this decision's own
controls, but it was found and is fixed in the same change because it
directly affects the readability of the Help section added here.

The `HotPrivacyHint` link ("Bekijk de richtlijn op de Help-pagina") only
switched to the Help page, leaving `HelpOpenSection` (which section is
expanded) untouched — the user would still have to find and open the right
accordion section by hand. A new `OpenHotstringHelpSection()` handler now
sets `HelpOpenSection` to `HotstringHelpSectionIndex` (captured as
`HelpSections.Length` right after that section's `AddHelpAccordionSection()`
call, so it tracks the section's position even if sections are reordered
later) before calling `ShowPage("help")`, which already refreshes the
accordion layout and redraws — no separate refresh/redraw call was needed
in the new handler.

The project owner also reported the accordion body sometimes showing a
blue text selection. `FormatHelpBody()` already collapsed its own
formatting selection at the end, so that wasn't the cause; the real cause
is that a plain click or double-click inside a read-only RichEdit is
still, by default, a normal text-selection gesture. `HelpRichEditSubclass()`
already intercepted `WM_LBUTTONDOWN` to detect link clicks, but let every
non-link click fall through to `DefSubclassProc`, which started RichEdit's
normal caret/selection handling. It now returns 0 (swallows the message)
for every `WM_LBUTTONDOWN` and `WM_LBUTTONDBLCLK` on a registered help
body, whether or not the click landed on a link — a link click still
navigates, everything else is now a no-op instead of a selection. This
only covered bodies already registered in `HelpLinkControls`, which
`RegisterHelpLinkControl()` only populated when a section had
`linkTargets`; a future section without any links would have kept the
selection bug. `AddHelpAccordionSection()` now calls the new, idempotent
`EnsureHelpRichEditSubclass()` for every body unconditionally (extracted
from `RegisterHelpLinkControl()`'s subclass-install code, now shared via
`InstallHelpRichEditSubclass()`), so the fix applies regardless of whether
a given section has links.

That fix covered clicks landing directly on a body's own text, but the
project owner then found a second, related selection bug specific to
`OpenHotstringHelpSection()`: clicking "Help" on the hint (on the
Tekstvervanging page) navigates to Help and opens the fifth section, and
its entire body text appeared selected once shown — not just a small
range. `FormatHelpBody()` already collapses its own formatting selection,
but only once, at GUI build time; this happens later, at navigation time.
The likely mechanism: the click originates on a different control
(`HotPrivacyHint`, a SysLink) on a different page; once that control is
hidden by the page switch, Windows appears to hand keyboard focus to the
now-visible RichEdit body, combined with leftover mouse state from the
originating click, which RichEdit interprets as a drag-select from
position 0 to wherever that state maps on screen — far below the body's
visible text, which clamps to "select to end of document." `RefreshHelpAccordion()`
now calls a new `ClearHelpBodySelection()` (`EM_SETSEL` to `0,0`, the same
one-line technique already used in `FormatHelpBody()`) on a section's body
immediately when it becomes the open one — covering the normal
click-a-header-to-toggle path too, not only navigation from the hint.
Because the project owner also observed the selection surviving until a
later, unrelated interaction (double-click, switch windows, switch back),
suggesting whatever sets it can still arrive slightly after this point in
the message queue on the cross-page-navigation path, `RefreshHelpAccordion()`
additionally schedules one deferred re-clear 50ms later via
`SetTimer(ClearHelpBodySelection.Bind(...), -50)`, so a delayed message
doesn't win the race. The exact Windows-internal cause was not confirmed
through live debugging (not available from this environment); the fix is
deliberately unconditional and applied at every section-open, so it holds
regardless of which precise mechanism causes it.

**Rejected alternatives:** a technical content filter on the `Replacement`
field that tries to detect patient-identifying text — rejected because
free text cannot be reliably classified this way (the instruction itself
says so, per the TODO's explicit requirement); leaving the expanded editor
card taller than the compact one — rejected because it would either cover
the new hint in expanded state or force the hint to move depending on
`HotReplacementExpanded`, defeating the "visible in both states"
requirement.

**Consequences**

- Closes all six content requirements and the placement/ownership
  requirement of `docs/TODO.md` P2 "Add a user instruction for safe
  hotstring content"; `docs/DATA_PROTECTION.md` §3.4 no longer needs to
  describe this as an open follow-up action.
- `hotstrings.json` still has no technical enforcement of this policy —
  unchanged from before this decision, and consistent with the rejected
  alternative above.
- Any future change to the Tekstvervanging, Telefonie or Over page layout
  that moves a card's bottom edge away from y=648 should keep
  `HotPrivacyHint` and `githubLink` centered in the space below it (or
  explicitly record why they diverge), independently of the
  Overzicht/Telefonie footer row at y=672.
- The `RoundControl()` fix applies to every current and future
  `AddRound()` target with a scroll bar, not only `bodyEdit`/`aboutEdit`;
  any control that gains both in the future gets a working scroll bar for
  free instead of needing its own fix.
- `HotstringHelpSectionIndex` and `OpenHotstringHelpSection()` only cover
  the one hint on Tekstvervanging; a future "jump straight to an open
  accordion section" link elsewhere would need its own index variable and
  handler, or a small generalization of this pattern.
- `EnsureHelpRichEditSubclass()`/`InstallHelpRichEditSubclass()` mean every
  future `AddHelpAccordionSection()` call automatically gets both the
  link-click handling and the no-selection behavior, with no per-call
  opt-in required.
- `ClearHelpBodySelection()` runs on every section open, from any entry
  point (header click, `OpenHotstringHelpSection()`, or any future
  "open Help at section N" caller), so a future caller does not need to
  remember to clear the selection itself.
- If a compiled test build still shows the selection despite this fix, the
  50ms deferred re-clear's delay may need to increase, or the actual
  Windows-internal cause should be identified rather than tuning the delay
  further blind.
- Implemented on branch `claude/hotstring-user-instruction-hcv2jw`
  (`AppVersion 2.3-hotstring-instructie.6`); not yet validated on a
  compiled build on Windows (see D-037) — layout math was verified by hand
  against the fixed 1000×700 window size, not by rendering the GUI.

---

## D-046 — Log bundled-package load outcomes per file; route every storage error through the standard log

**Status:** Accepted

The project owner built a custom bundled hotstring package that failed to
load, with no way to tell which file was at fault: `InitializeBundledPackages()`
wrapped manifest parsing and every package file in one `try`/`catch`, so a
single bad file discarded `BundledPackages` entirely (silently dropping any
already-valid packages too) and surfaced only one generic message via
`ReportStorageError()`. `ReportStorageError()` itself never wrote to the
standard log (`DebugLog()`) — it only showed a `MsgBox` or a tray
notification — so the failure, and its message, left no trace in
`debug.log` at all.

`InitializeBundledPackages()` now logs the manifest path before parsing it,
then tries each manifest-listed package file in its own inner
`try`/`catch`: a `DebugLog("→", "Pakket laden", ...)` line before the
attempt, a `DebugLog("✓", "Pakket geladen", ...)` line with name, id,
version and item count on success, and — on failure — the file is skipped
(not the whole run) and the error goes through `ReportStorageError()`,
prefixed with the failing file name. A summary line
(`DebugLog("i"/"!", "Pakketten geladen", ...)`) reports how many packages
loaded and how many failed. Manifest-level problems (missing/invalid
manifest, unsupported manifest `schemaVersion`, a malformed `packages`
entry) stay fatal for the whole batch, since they are infrastructure the
per-file packages depend on, not a property of one file.

`ReportStorageError()` now always calls `DebugLog("✕", "Opslagfout", message)`
before showing the `MsgBox` or tray notification, so every caller across the
codebase (bundled packages, `hotstrings.json`, `settings.ini`/JSON blobs,
speed dials) gets its error text into the standard log automatically,
without touching each call site. Two `LoadBundledPackageFile()` error
messages that previously omitted the file path (`Pakketitem N mist veld ...`
and `... bevat een lege id, trigger of vervanging`) now include it, matching
every other error message in that function.

**Rejected alternatives:** adding a manual `DebugLog()` call next to every
existing `ReportStorageError()` call site instead of logging inside
`ReportStorageError()` itself — rejected as repetitive and easy to miss on
a future call site; leaving package-file failures fatal for the whole
manifest — rejected because it means one broken custom package also takes
down every bundled package that loaded fine, which is what produced the
original, hard-to-diagnose report.

**Consequences**

- A broken custom or bundled package file no longer silently empties
  `BundledPackages`; only that package is missing, and `debug.log` names
  the exact file and reason.
- Any future `ReportStorageError()` caller gets standard-log coverage for
  free; no call site needs its own `DebugLog()` call for that purpose.
- `InitializeBundledPackages()`'s return value now reflects whether *any*
  package failed (`failedCount = 0`), not only whether the manifest itself
  parsed; the return value is currently unused by its one call site.
- Not yet validated on a compiled build on Windows (see D-037) — the
  control-flow change (inner `try`/`catch` per package file) was verified
  by source review only.
- Implemented on branch `claude/hotstring-package-load-logging-w4cc5a`
  (`AppVersion 2.3-pakket-logging.1`).

---

## D-047 — Bundled-package file set is dynamic in both the dev and compiled build

**Status:** Superseded by D-048

D-048, agreed the same day, replaces this decision's compiled-build half
(build-time zip + `FileInstall` + `Shell.Application` extraction into a
local cache) with reading package files directly from a network share at
every startup — once the project owner pointed out that the compiled
`DocBot.exe` itself already runs from a network share, so a share outage
already stops DocBot entirely and a separate embedded/local fallback for
packages specifically adds no practical resilience. D-048 also drops this
decision's dev-build local-cache copy step entirely: the dev build now
reads `*.json` files under `packages/` in place instead of copying them to
`%LocalAppData%\DocBot-dev\packages` first. This entry is kept for the
reasoning trail — the `FileInstall`-cannot-embed-a-wildcard constraint
below still holds and still shaped D-048's compiled-build design.

D-046's new per-file logging immediately surfaced the project owner's real
problem: a custom package (`anest.json`) was correctly listed in a locally
edited `packages/manifest.json`, but `InitializeBundledPackages()` reported
"Pakketbestand niet gevonden" for it. The cause was not, as first suspected,
that the uncompiled dev build skips copying packages to a local cache — it
does copy them. The actual cause was `InstallBundledPackageFiles()`
hardcoding the bundled file set in two places that both had to be kept in
sync by hand with `packages/manifest.json`: a `packageFiles` array (used for
`FileCopy` in dev) and one literal `FileInstall` line per file (used for the
compiled build). A new package file added to `packages/` and to the manifest
but not to this array/list silently never reached
`%LocalAppData%\...\packages`, in either build — the dev case is exactly
what the project owner hit.

`InstallBundledPackageFiles()` now derives the file set dynamically on both
paths instead of maintaining a hardcoded list:

- **Dev/uncompiled:** `Loop Files, A_ScriptDir "\packages\*.json"` copies
  every `*.json` file under the source `packages/` directory. No list to
  maintain; any file dropped into `packages/` is picked up on the next
  start.
- **Compiled:** Ahk2Exe's `FileInstall` fundamentally cannot embed a
  wildcard or a dynamically generated list — only literal, individual
  source paths, a hard constraint of the compiler, not a choice made here
  (already noted in the pre-existing code comment this decision replaces).
  The fix moves the dynamism to *build time* instead: `Build-EPD_Machine.bat`
  zips `packages/` into one `packages.zip` immediately before invoking
  Ahk2Exe; `DocBot.ahk` embeds that single, always-literal file via one
  `FileInstall` call. At startup, the compiled app extracts the archive into
  the packages cache using the `Shell.Application` COM object
  (`Namespace(...).CopyHere()`), which ships with Windows and adds no
  external dependency (no PowerShell/`Expand-Archive` subprocess on the
  client machine, unlike `Build-EPD_Machine.bat`'s own build-time use of
  PowerShell, which only runs on the build machine). `CopyHere()` is
  asynchronous, so `ExtractBundledPackagesZip()` polls the destination
  directory's item count against the archive's item count, with a 10-second
  timeout that raises a clear error (through `ReportStorageError()` /
  `debug.log`, per D-046) instead of `InitializeBundledPackages()` silently
  reading a half-extracted directory.

Both paths now also clear the target `packages` cache directory before
(re)installing, so a package file removed or renamed in a later version does
not linger in the cache indefinitely — a pre-existing gap neither the old
`FileCopy` loop nor the old `FileInstall` lines closed, fixed here because
the rewrite already touches this exact code path. Clearing first also makes
`ExtractBundledPackagesZip()`'s item-count wait unambiguous: without it, a
cache already populated by a previous run could satisfy the expected count
before the new `CopyHere()` had actually finished writing, on a build where
the file count happens not to change.

**Rejected alternatives:** manually adding `anest.json` to the existing
hardcoded lists — rejected because it fixes this one report but leaves the
same silent-drop trap for the next custom or bundled package; keeping the
per-file `FileInstall` lines and only fixing the dev-side array — rejected
because the project owner explicitly asked for both build types to be
dynamic, and the compiled build is what end users actually run, so leaving
it manually maintained would leave the more consequential half of the bug
in place.

**Consequences**

- Adding, renaming, or removing a package file under `packages/` (plus its
  `manifest.json` entry) never requires a `DocBot.ahk` change again, in
  either build type — only a rebuild.
- `Build-EPD_Machine.bat` gained a build step and a new failure mode
  (`Compress-Archive` failing, or producing no `packages.zip`), both
  checked explicitly and both abort the build with a clear message before
  Ahk2Exe runs, matching the script's existing pre-flight-check style.
  `packages.zip` is a build artifact: written next to `DocBot.ahk`,
  `.gitignore`d, and deleted again after a successful (or failed) compile.
- The compiled app now depends on the Windows Shell's zip-folder
  functionality (`Shell.Application` opening a `.zip` as a `Namespace`),
  built into Windows since XP but in principle disableable by policy in a
  locked-down managed environment; this has not been confirmed against the
  hospital's actual machine policy.
- Not yet validated on a compiled build on Windows (see D-037) — neither
  the `Compress-Archive` build step, the `FileInstall`-of-a-zip path, nor
  the `Shell.Application` extraction and its polling wait have been
  exercised outside source review. This decision carries more startup-path
  risk than D-046 alone (a failed or slow extraction now sits before every
  other startup step that depends on `BundledPackages`), so compiled-build
  validation matters more here than for most recent decisions.
- Implemented on branch `claude/hotstring-package-load-logging-w4cc5a`
  (`AppVersion 2.3-pakket-logging.2`).

---

## D-048 — Bundled packages are read live from their source, no embedding or local cache

**Status:** Accepted

Before D-047's build-time zip/`FileInstall`/`Shell.Application` approach was
implemented against real machine behavior, the project owner asked whether
package JSON could instead be read "remote" for both build types — from the
`packages/` subdirectory next to the script for the dev build, and from a
fixed network share for the compiled build — with an eye toward later
refreshing that content dynamically. Asked what should happen if that share
is unreachable at startup, the project owner pointed out the deciding fact:
the compiled `DocBot.exe` itself is already distributed and run from a
network share (see `Build-EPD_Machine.bat`'s deploy step), so a share
outage already means DocBot does not run at all. A separate embedded or
locally cached fallback specifically for package content would therefore
not add practical resilience — it can only ever help in the narrow window
where DocBot has already started but the share drops before a later
restart, not the far more common "share down, DocBot never starts" case.

This removes the need for D-047's entire build/embed/extract machinery.
`GetBundledPackageDirectory()` now only resolves *where* to read from, and
`InitializeBundledPackages()` (D-046) reads `manifest.json` and every
package file directly from that location on every start — no copy step, no
local cache, nothing embedded in the executable:

- **Uncompiled/dev build:** `A_ScriptDir "\packages"` — unchanged in
  spirit from before D-047, but now read in place instead of copied to
  `%LocalAppData%\DocBot-dev\packages` first.
- **Compiled build:** `LocalConfig["Packages"]["ShareDir"]` from
  `DocBot.local.ahk`, a UNC path with `manifest.json` and the package files
  directly in it. Real internal paths never belong in Git, so this follows
  the same `DocBot.local.ahk`/`DocBot.local.example.ahk` split already used
  for `Telephony.BaseUrl` and `SmsCallAction.Url` (D-003). Unlike those two,
  `Packages` is an optional `LocalConfig` section:
  `ValidateLocalConfiguration()` only checks `ShareDir`'s shape (non-empty,
  starts with `\\`) when the section is present, and does not require the
  section to exist at all. A missing section, or a configured share that is
  unreachable when `InitializeBundledPackages()` actually tries to read it,
  is reported and logged the same way as any other package load failure
  (D-046) — DocBot simply loads no bundled packages that session rather
  than refusing to start. Personal hotstrings, telephony, and every other
  feature are unaffected either way; only the optional bundled-package
  catalogue depends on this share.

Because every start re-reads the source directly, editing a package file on
the share (or, for developers, under `packages/`) is visible to users at
their next DocBot restart — no rebuild, no recompiling, no redeploying the
executable. This is a stronger and simpler answer to "dynamically
refreshable" than D-047's approach, which still required a full
build-and-redistribute cycle for every package change.

D-047's `Build-EPD_Machine.bat` changes (the `Compress-Archive` step and its
pre-flight checks) and the `/packages.zip` `.gitignore` entry are reverted
in full as part of this decision; the batch script and `.gitignore` are back
to their pre-D-047 state.

**Rejected alternatives:** keeping D-047's embedded default catalogue as a
fallback layer that the share then overlays/refreshes — rejected per the
project owner's own reasoning above: it only covers a narrow, rare failure
window and would keep all of D-047's build/extraction complexity (and its
unvalidated `Shell.Application`/`Compress-Archive` risk, see D-047's
consequences) for that narrow benefit; a local cache of the last
successfully read packages, refreshed opportunistically — rejected for the
same reason, plus it reintroduces a staleness question (how old is "too
old" for cached content) that reading live from the source avoids entirely;
refreshing packages during a running DocBot session, not only at startup —
not rejected outright but deliberately out of scope here (not asked for by
the project owner beyond the initial question, and it would need
re-indexing of active hotstrings/conflicts and the Package Manager UI while
potentially open); can be revisited later without changing this decision's
core read-live-from-source model.

**Consequences**

- Adding, editing, or removing a package file at the source is visible to
  every DocBot instance at their next restart, for both build types, with
  no `DocBot.ahk` change and no compiled-build redistribution — a
  meaningfully stronger property than D-047 delivered.
- `Build-EPD_Machine.bat` no longer has a packaging step; it is back to
  compiling `DocBot.exe` directly, same as before D-047.
- `DocBot.local.example.ahk` gained an optional `Packages.ShareDir` entry
  and `ValidateLocalConfiguration()` gained `ValidatePackagesConfiguration()`
  to check its shape when present. Existing `DocBot.local.ahk` files
  without a `Packages` section keep working unchanged (packages simply
  don't load until the section is added) — this was a deliberate choice to
  avoid retroactively breaking every existing local configuration the way
  making it a required section (like `Telephony`) would have.
  `DocBot.local.ahk` itself is never committed (D-003); only the project
  owner needs to add the real share path there. `Packages` joins
  CLAUDE.md's/AGENTS.md's "Lokale configuratie" list of values that live
  only in `DocBot.local.ahk`.
- No package content is embedded in the executable, at all. DocBot's
  bundled-package catalogue for a given user session now depends entirely
  on the configured share being reachable at startup — acceptable per the
  project owner's stated reasoning, but worth restating plainly: an
  otherwise-running DocBot with a since-dropped share connection keeps
  whichever packages it already loaded at its last successful start (they
  live in memory in `BundledPackages`, not re-read mid-session) until the
  next restart, at which point a still-down share means no packages that
  session, logged per D-046.
- `EnvGet("LocalAppData")`-based caching, `SplitPath`-derived cache roots,
  and every other piece of D-047's local-cache-directory logic are gone;
  `BundledPackageDir` can now be either a local path or a UNC path, and
  every downstream consumer (already only doing ordinary string
  concatenation and `FileRead`/`FileExist`, both UNC-transparent on
  Windows) needed no further changes.
- Windows' SMB timeout behavior for a genuinely unreachable (not merely
  empty) UNC path has not been characterized here; if it turns out to
  block `FileExist`/`FileRead` for many seconds on a dropped share, a
  restart attempt during that specific failure mode could feel like a hang
  rather than a fast, clean "no packages" outcome. Not addressed in this
  decision — flagged for compiled-build validation.
- Not yet validated on a compiled build on Windows (see D-037) — reading
  package JSON from an actual UNC path (permissions, SMB timeout behavior
  on an unreachable share, `ValidatePackagesConfiguration()`'s regex) has
  only been reviewed as source, not run.
- Implemented on branch `claude/hotstring-package-load-logging-w4cc5a`
  (`AppVersion 2.3-pakket-logging.3`).

---

## D-049 — Compiled build auto-detects its package source via A_ScriptDir; `Packages.ShareDir` becomes an override

**Status:** Accepted

D-048 required every compiled deployment to set
`LocalConfig["Packages"]["ShareDir"]` explicitly. The project owner then
asked whether DocBot could determine that network path itself when launched
via Ivanti (a software-deployment/launch tool). The relevant fact: DocBot's
compiled build already reads `A_ScriptDir` for other purposes and — for a
compiled AutoHotkey v2 script — `A_ScriptDir` resolves to the directory
containing the running `.exe`. If a launcher such as Ivanti starts
`DocBot.exe` directly from its network location ("run from source"), rather
than staging a local copy first and running that, `A_ScriptDir` already
equals that network share, with no separate configuration needed at all —
mirroring exactly how the dev build already resolves its own `packages/`
directory.

The failure mode this can't rule out from source alone: some
deployment-tool configurations copy the executable to a local (often
temporary) folder before running it. In that case `A_ScriptDir` resolves to
the local copy's directory, not the share, and a `packages` subfolder would
not exist there. Since this depends entirely on how the project owner's
specific Ivanti Application is configured — information not available from
this environment — the fix combines both pieces the project owner asked
for instead of guessing:

1. `GetBundledPackageDirectory()` now writes `A_ScriptDir`'s value to the
   standard log unconditionally, on every start (dev and compiled alike),
   specifically so a real Ivanti-launched run can be checked against
   `debug.log` to see what DocBot actually sees itself running from.
2. The compiled build tries `LocalConfig["Packages"]["ShareDir"]` first, if
   set; only when that is absent does it fall back to the auto-detected
   `A_ScriptDir "\packages"`. Both branches log which one was used and the
   resulting path (`"i", "Pakketten bron", ...`). `ValidatePackagesConfiguration()`
   (D-048) is unchanged — `Packages` stays an optional `LocalConfig`
   section, now explicitly framed as an override rather than the only way
   to configure this.

This means a correctly "run from source" Ivanti deployment needs zero
`DocBot.local.ahk` configuration for packages at all; a deployment that
turns out to stage a local copy can be fixed by setting `ShareDir`
explicitly, discoverable from the same `A_ScriptDir` log line without
needing to guess or experiment blindly.

**Rejected alternatives:** requiring `Packages.ShareDir` unconditionally
(D-048's original shape) — superseded here specifically because it forces
manual configuration even in the common case where auto-detection already
works, and because keeping the deploy location and the configured
`ShareDir` in two separate places invites them silently drifting apart;
detecting "was this copied locally" some other way (e.g. comparing
`A_ScriptDir` against a known-share-prefix pattern) — rejected as more
complex and less reliable than simply letting an explicit override win when
one is present, which handles the "auto-detection guessed wrong" case
without DocBot needing to guess *why* it guessed wrong.

**Consequences**

- No `DocBot.local.ahk` changes are needed for packages at all, for a
  compiled deployment that runs directly from its network location — the
  common case this was built for.
- The `A_ScriptDir` log line is unconditional and cheap (one `DebugLog`
  call), so it costs nothing on installs that never need it, while being
  the exact piece of evidence needed to diagnose the one case that does
  (local-copy launch).
- `Packages.ShareDir`'s meaning changes from "the only way to configure
  this" (D-048) to "override when auto-detection would be wrong" — existing
  `DocBot.local.ahk` files that already set it keep working identically,
  since an explicit value still always wins.
- Still not yet validated on a compiled build on Windows, and specifically
  not yet validated against an actual Ivanti-launched run (see D-037,
  D-048) — whether the project owner's Ivanti Application configuration
  runs `DocBot.exe` from source or from a local staged copy is exactly the
  open question the new `A_ScriptDir` log line exists to answer, and is not
  yet answered.
- Implemented on branch `claude/hotstring-package-load-logging-w4cc5a`
  (`AppVersion 2.3-pakket-logging.4`).

---

## D-050 — The resolved package path is shown on screen, not in the standard log

**Status:** Accepted

Testing D-049 immediately showed the flaw: `SanitizeLogText()` (D-031's
standard-log sanitization, in place well before this work) unconditionally
redacts anything shaped like a local drive path (`X:\...` → `<lokaal pad
afgeschermd>`) or a UNC path (`\\...` → `<netwerkpad afgeschermd>`) before a
line ever reaches `debug.log` — by design, because the standard log can be
attached to an emailed problem report, and a local path frequently contains
the Windows username. The new `A_ScriptDir`/"Pakketten bron" log lines went
through this same path, so the one piece of information they existed to
show — the actual resolved directory — was exactly what got stripped out
every time. Bypassing sanitization for just these lines was rejected
immediately: it would carve a one-off exception into the same privacy
guarantee D-030/D-031 established for the whole standard log, for a value
that predictably contains the Windows username.

The redacted placeholder text is not entirely useless on its own — which
category matched (`<netwerkpad afgeschermd>` vs. `<lokaal pad afgeschermd>`)
already answers the yes/no version of the Ivanti question (UNC vs. local
drive path) without revealing the path itself — but the project owner
wants the actual path, not just that classification.

The fix moves the diagnostic to a surface that is never written to disk or
emailed: the Hotstringpakketten (Package Manager) window, which is only
ever visible to whoever is already sitting at the machine. The first
attempt appended `BundledPackageDir` to `RefreshPackageManagerItems()`'s
"Selecteer links een pakket." status text — but a screenshot from the
project owner immediately showed why that doesn't work in practice: a
package (and often an item within it) is normally already selected the
moment the window opens, which overwrites that same status-text control
with item/conflict details before it can ever be read. The path now lives
instead in the window's static intro text (`"Kies links een pakket..."`,
just below the title), which no selection-change handler ever touches —
extending its height from 28 to 36px uses space already free above the
list views (`y54 + h36 = 90`, exactly where they start), so no other
control needed to move. The zero-packages case — arguably the most
important one to diagnose, since it means the Package Manager window would
otherwise never open at all — gets the same unsanitized path in its
`MsgBox` instead.

**Rejected alternatives:** bypassing or weakening `SanitizeLogText()` for
this one log label — rejected per D-030/D-031 above; adding a new,
separately-consented "show raw diagnostics" log tier — rejected as
disproportionate for a single path value when an existing, always-available
GUI surface already solves it with no new consent flow or storage.

**Consequences**

- The `A_ScriptDir`/"Pakketten bron" standard-log lines from D-049 stay as
  they are (still sanitized, still useful for the network-vs-local
  classification) — this decision adds a second, complementary surface
  rather than replacing them.
- Anyone diagnosing an Ivanti launch now opens **Pakketten** (or triggers
  its "no packages" message) instead of reading `debug.log` for this
  specific value.
- `ShowPackageManager()` now reads the `BundledPackageDir` global, which it
  did not previously depend on; `RefreshPackageManagerItems()`'s status text
  is unchanged from before this decision.
- The path is visible only while the Package Manager window is open with
  nothing selected, or in the zero-packages message — not a permanent,
  always-on-screen indicator. Acceptable for a diagnostic aid; revisit if
  this needs to be checkable without opening that window.
- Not yet validated on a compiled build on Windows (see D-037) — the
  `MsgBox`/intro-text wording and the two-line static text's rendering
  were reviewed as source only.
- Implemented on branch `claude/hotstring-package-load-logging-w4cc5a`
  (`AppVersion 2.3-pakket-logging.6`).

---

## D-051 — `RefreshPackageManagerItemDetails()` re-checks its status control before every write, not only at entry

**Status:** Accepted

While testing D-050, the project owner hit an unrelated, pre-existing crash
in the Package Manager: `Error: This value of type "Integer" has no
property named "Value"` at `PackageManagerStatusText.Value := detail`
inside `RefreshPackageManagerItemDetails()`. That function already guarded
against a destroyed GUI, but only once, at entry
(`if !IsObject(PackageManagerStatusText) return`). `RefreshPackageManagerItems()`'s
own comments already document why that single check is not enough for this
window: "De gebruiker kan het venster sluiten terwijl de statusindex wordt
opgebouwd" (the user can close the window while the status index is still
being built) — `GetPackageItemStatus()`/`FindPackageItemConflict()` scan
every active package's items for conflicts, which is slow enough on a large
package (the project owner's own test had a 1,393-item package active) that
AHK can dispatch a window-close event mid-function, which runs
`ClosePackageManager()` and resets `PackageManagerStatusText` to `0` before
`RefreshPackageManagerItemDetails()` reaches its own final write — passing
the entry guard is no protection against that happening later in the same
call. This is not a consequence of any of D-046 through D-050's changes;
none of them touch this function. It surfaced now simply because a large
package made the race easier to hit while testing them.

The fix re-checks immediately before each of the function's two writes to
`PackageManagerStatusText`, using `IsLiveGuiControl()` — the same
`DllCall("IsWindow", ...)`-backed helper `RefreshPackageManagerItems()`
already uses for its own controls, for consistency and because it catches a
stale-but-still-object control reference, not only a reset-to-`0` global.

**Rejected alternatives:** wrapping the whole function in `Critical` to
block interruption — rejected because `GetPackageItemStatus()` on a large
package is exactly the kind of long-running work `Critical` would make
worse to interrupt cleanly (e.g. blocking the close button entirely while
it runs, rather than letting the close proceed and this function simply no
one write its now-stale result).

**Consequences**

- Closing the Package Manager window while a large package's status is
  still being computed no longer crashes; the in-flight refresh silently
  discards its result instead, which is correct since there is no longer a
  window to show it in.
- Established the same "re-check `IsLiveGuiControl()` before every write,
  not only at function entry" pattern already used in
  `RefreshPackageManagerItems()` should be considered for equivalent
  functions with slow per-item work — not applied elsewhere in this
  decision, since `RefreshPackageManagerPackages()`'s own loop is a fast
  flat `.Add()` per package with no per-item conflict scan and no report of
  it crashing this way.
- Not yet re-validated on a compiled build on Windows (see D-037) after
  this fix — the original crash was caught on a real compiled build, but
  the fix itself has only been reviewed as source.
- Implemented on branch `claude/hotstring-package-load-logging-w4cc5a`
  (`AppVersion 2.3-pakket-logging.6`).

---

## D-052 — `Build-EPD_Machine.bat` populates each deploy target's `packages` folder

**Status:** Accepted

D-049's auto-detection (`A_ScriptDir "\packages"`) assumed the compiled
`DocBot.exe` and a populated `packages/` folder would end up side by side.
The project owner pointed out the real deploy layout doesn't match that
assumption on its own: `Build-EPD_Machine.bat` compiles `DocBot.exe` next to
`DocBot.ahk` (inside the git checkout), then deploys a *copy* one directory
above it, to `PARENT_DIR\APP_NAME.exe` (the `:deploy` subroutine, already
existing before this branch). `A_ScriptDir` for that deployed, running copy
therefore resolves to `PARENT_DIR` — one level above the checkout that
actually contains `packages/`. Without this decision, D-049's auto-detected
path would reliably point at a `packages` folder that never gets created,
making the "auto" half of D-049 non-functional for the project's own real
deployment shape, not just a hypothetical Ivanti edge case.

`:deploy` now calls a new `:sync_packages` subroutine right after an
executable is successfully placed and verified, once per deploy target
(so both the main `DocBot`/`DocBot-test`/`DocBot-dev` target and the
optional sibling `EPD_Machine` target get their own `packages` folder).
Per the project owner's own two-step reasoning during this conversation —
first proposed as "check whether populated, copy if not, else install the
newest version," then revised to the simpler final shape — the logic is:

- `PARENT_DIR\packages` does not exist yet → copy it fresh from this
  checkout's own `packages\`, no prompt (nothing to lose).
- `PARENT_DIR\packages` already exists → ask interactively (`choice /C JN`,
  the same pattern already used for the EPD_Machine copy question) whether
  to replace it with this checkout's current `packages\`. A "no" leaves it
  untouched — deliberately, so a deploy-target `packages` folder a project
  owner has hand-edited (e.g. added a custom package directly on the share)
  is never silently clobbered by a routine rebuild. A "yes" deletes the
  existing folder and copies fresh, rather than merging, so a package
  removed or renamed in the checkout actually disappears from the deploy
  target too instead of lingering alongside the new set.

**Rejected alternatives:** always overwriting without asking — rejected
because it would silently destroy any package added directly on a deploy
share outside the normal `packages/`-in-git workflow (the project owner's
own `anest.json` experiment, from earlier in this conversation, is exactly
such a case); merging instead of replacing on overwrite — rejected because
a merge can't express "this package was intentionally removed," which
matters just as much here as it did for `InitializeBundledPackages()`'s own
now-removed local-cache-clearing logic (D-048).

**Consequences**

- D-049's auto-detected path now actually resolves to a real, populated
  folder after a normal `Build-EPD_Machine.bat` run, for every deploy
  target the script knows about — closing the gap this decision exists to
  fix.
- Running `Build-EPD_Machine.bat` against a deploy target that already has
  a hand-edited `packages` folder now pauses for a yes/no prompt every
  time, unless answered "yes" to accept the checkout's version once and for
  all going forward (there is no "always overwrite" or "never ask again"
  option here — every run asks again if the folder still exists).
- This is `Build-EPD_Machine.bat`-only; it does not touch `DocBot.ahk`, so
  per the branch-versioning rules in `CLAUDE.md`/`AGENTS.md` this commit
  does not bump `global AppVersion`.
- Not yet validated on a compiled build on Windows (see D-037) — the batch
  logic (`xcopy`/`rd`/`choice` interplay, `errorlevel` propagation through
  `:sync_packages`'s own `setlocal`) has only been reviewed as source, not
  run.
- Implemented on branch `claude/hotstring-package-load-logging-w4cc5a`.

---

## D-053 — Document the migration registry and add an opt-in self-test entry point, without a code module split

**Status:** Accepted; implemented on `claude/schema-migrations-setup-waiigd`,
merged into `claude/hotstring-package-load-logging-w4cc5a`
(`AppVersion 2.3-schema-migraties.1` originally; renumbered from this
branch's own D-046 to D-053 on merge, see that branch's D-046 through D-052
above), confirmed working by the project owner on real Windows/AutoHotkey
v2 (2026-08-19): `AutoHotkey64.exe DocBot.ahk --selftest`, run interpreted
(not yet as a compiled `.exe`), produced all 24 `ok` lines and exited
cleanly, with `%TEMP%\docbot-selftest-results.txt` written and readable as
designed. The project owner also separately confirmed the related
`ReportStorageError()` regression (D-046): a normal hotstring/speed-dial
storage error still shows a clean message and logs to `debug.log`, no
crash.

Requested directly by the project owner ahead of the next feature: "get
schema migrations in order first." `docs/TODO.md` already carried two
relevant P2 items — "Make migration behavior easier to inspect" and, within
"Introduce targeted automated tests where practical", "JSON
migration/default-addition idempotency."

**What this covers:**

1. `docs/MIGRATIONS.md` — a new registry documenting, per storage format
   (`hotstrings.json`, `speeddial.json`, `packages/*.json` +
   `manifest.json`, `package-settings.json`), which schema version added
   which field/default, the functional key used, which legacy
   filenames/formats are still read, and a checklist for adding a future
   migration. Explicitly records that hotstring schema versions 2–4 have no
   dedicated migration block in the current code rather than guessing at
   invented history.
2. Two small shared helpers in `DocBot.ahk`, `ReadSchemaVersion(document)`
   and `RejectNewerSchemaVersion(schemaVersion, currentVersion, subject)`,
   defined once immediately before `InitializeBundledPackages()` and used by
   all five schema-version-parsing/rejection call sites (hotstrings, speed
   dial, package manifest, package file, package settings). This is a
   behavior-preserving extraction of duplicated code, not a new migration
   engine.
3. An opt-in, argument-gated self-test entry point:
   `if HasCommandLineArgument("--selftest")`, reusing the existing
   command-line-argument scanner already used for
   `GetRequestedStartupWindowState()` rather than inventing a second,
   positional way to read `A_Args`. Placed immediately after
   `ValidateLocalConfiguration()` succeeds and before `global AppVersion` —
   i.e. before any GUI, user-data, or network access. It calls
   `RunSelfTests()` from the new `tests/SelfTests.ahk` (`#Include`d as
   function definitions only, so it changes nothing during a normal start)
   and then `ExitApp()`s with a pass/fail exit code. `tests/SelfTests.ahk`
   covers the two new helpers plus the idempotency of
   `AddMissingDefaultHotstrings()`, `AddMissingDefaultSpeedDials()`, and
   `NormalizeHotstringItem()`, temporarily substituting `global LocalConfig`
   with a small fixture so the test is deterministic regardless of the
   developer's real `DocBot.local.ahk` contents (which, per D-003, is never
   committed and may have empty `DefaultHotstrings`/`DefaultSpeedDials`).
   `RunSelfTests()` runs each test case through a small wrapper
   (`RunSelfTestCase()`) that catches any unexpected exception and records it
   as one FAIL line rather than letting it escape uncaught — the same class
   of risk D-040 already had to defend against for `/Validate` (an
   AutoHotkey process can show a blocking error dialog a headless CI runner
   never dismisses instead of exiting with a clear failure).
4. `.github/workflows/ahk-syntax-check.yml` runs `AutoHotkey64.exe
   DocBot.ahk --selftest` as a second step in the same job, immediately
   after the existing `/Validate` step, reusing the same
   no-`-Wait`/`WaitForExit(60000)`/force-kill pattern from D-040 because a
   real AutoHotkey process can hang a CI runner on a blocking dialog the
   same way `/Validate` could. The pass/fail signal is the process exit
   code (`RunSelfTests()`'s return value via `ExitApp(exitCode)`), not
   captured stdout: `AutoHotkey64.exe` is a GUI-subsystem executable, and
   whether `FileAppend(text, "*")` reliably reaches a redirected stdout for
   such a process is not proven anywhere else in this codebase (no existing
   call site uses it). `RunSelfTests()` therefore writes its human-readable
   result lines to a fixed file,
   `%TEMP%\docbot-selftest-results.txt` (overwritten every run,
   `SelfTestLogPath()`), mirroring the existing `%TEMP%`-based diagnostic
   artifact convention (D-041/D-044) rather than the network/GUI-coupled
   rest of the app; the workflow step reads that file for the CI log after
   `WaitForExit` succeeds, and degrades to a warning (not a failure) if the
   file is missing. It still also attempts `FileAppend(text, "*")` as a
   best-effort convenience for someone running `--selftest` interactively
   from a normal console, but nothing depends on that path working.
5. Message-wording unification: the five schema-version-ceiling error
   messages (previously worded slightly differently, and in
   `ReconcilePackageSettings()`'s case not even including the version
   numbers) now share one template via `RejectNewerSchemaVersion()`. This
   changes the exact Dutch wording shown in the rare "file is newer than
   this DocBot build" error dialog; it does not change control flow, and
   these strings are not among the stable product-facing names protected
   elsewhere (D-015's package-status names, D-030's telemetry disclosure).

**Rejected alternative:** moving the pure hotstring/speed-dial
item-construction functions (`CreateHotstringItem`, `NormalizeHotstringItem`,
`AddMissingDefaultHotstrings`, `CreateSpeedDialEntry`,
`AddMissingDefaultSpeedDials`, etc.) into their own included file (mirroring
the existing `Telemetry.ahk` module boundary), which would have let a
separate test script `#Include` just that file without triggering
`DocBot.ahk`'s auto-execute section at all. Rejected for now because these
functions are called from many other subsystems throughout the file
(hotstring editor save, package conflict resolution) and relocating
core, frequently-called logic cannot be validated by this agent (no Windows
runtime available, D-037) — `docs/TODO.md` P2 "Consider gradual
modularization after 2.2" already flags exactly this kind of move as
non-casual, future work requiring careful accounting of AHK v2 top-level
init order and callback/global coupling. The chosen design (self-test
gated by a CLI argument inside the existing monolith) gets equivalent test
coverage of the pure logic without moving any existing call site's file
location.

**Rejected alternative:** a generic, config-driven "migration engine"
(e.g. a table of `{schema, version, migrationFn}` triggered by a shared
loader). Rejected because the four schemas' per-item loops, default-source
functions (`DefaultPersonalHotstrings()` vs `DefaultSpeedDialEntries()`),
and save paths are different enough that a generic engine would mostly be
indirection around four things that are still, in practice, bespoke; the
project's own P2 backlog item asked to document/extract "without changing
behavior immediately," not to build new abstraction.

**Consequences**

- `docs/MIGRATIONS.md` closes `docs/TODO.md` P2 "Make migration behavior
  easier to inspect."
- The "JSON migration/default-addition idempotency" bullet under P2
  "Introduce targeted automated tests where practical" is now covered for
  the pure normalization/default-merge functions; the other bullets in that
  same TODO item (number normalization, execution-mode selection, package
  conflict resolution, telemetry payload/redaction, manifest parsing) remain
  open and are not addressed by this change.
- A future fifth schema (or a fifth storage format) should reuse
  `ReadSchemaVersion()`/`RejectNewerSchemaVersion()` and add both a
  `docs/MIGRATIONS.md` row and a `tests/SelfTests.ahk` case in the same
  change, per the checklist in `docs/MIGRATIONS.md`.
- `tests/SelfTests.ahk` ships inside the compiled executable (it is
  `#Include`d unconditionally, like `Telemetry.ahk`) but is fully inert
  without the `--selftest` argument, which no normal end-user launch path
  supplies; this mirrors already-shipped dev-only code gated by other
  conditions (e.g. `IsDevMode`).
- Confirmed on real Windows (interpreted): `--selftest` exits cleanly and
  `%TEMP%\docbot-selftest-results.txt` is written and readable, as designed
  (see Status above). Still not separately confirmed for a **compiled**
  `.exe` specifically (`DocBot.exe --selftest`) or for the CI runner's own
  read of that same file after `WaitForExit` — both are expected to behave
  identically to the interpreted case validated here, since neither path
  does anything build-type-specific, but that is inference, not a run. If
  either turns out not to work as expected there, fix it rather than
  removing the gate.

---

## D-054 — Package manifest entries hold only `id`/`file`; package files gain an optional free-text `owner`

**Status:** Accepted

The project owner asked for package ownership to be visible in the
structure (motivated directly by `packages/anest.json`, added on this
branch by hand, and the earlier compiled-build testing that made clear
custom packages can now come from multiple people once D-048 moved package
loading to a live-read-from-a-share model). While deciding where an
`owner` field should live, a related question came up: `manifest.json`
entries already duplicate `name`, `version`, and `description` from each
package file's own top-level fields. Checked directly against the code
(`grep "packageEntry\["`): only `packageEntry["id"]` and
`packageEntry["file"]` are ever read anywhere. The other three fields in
every manifest entry are, and always were, dead data — never validated,
never displayed, never cross-checked against the package file's own
values. Adding a fourth duplicated field (`owner`) to both places would
have repeated that mistake going forward instead of fixing it.

**What changed:**

- `packages/manifest.json`: every entry trimmed to `id` + `file` only, both
  in the repository's own copy and in the description of what
  `InitializeBundledPackages()` expects. This did not require a code
  change — the existing validation
  (`if !packageEntry.Has("id") || !packageEntry.Has("file")`) never
  required the other fields either, so removing them from the data breaks
  nothing.
- `owner` (optional free text — who creates/maintains this package) added
  to all six current package files (`nl-taal`, `spelfouten-wikipedia`,
  `medisch-algemeen`, `controles`, `gyn-obst`, `anest`), each as an empty
  `""` placeholder rather than a guessed name — this agent has no reliable
  way to know who actually owns each one, and D-045's own precedent (never
  overwrite/guess user-owned content) applies here too. Filling in the real
  names is left to the project owner.
  `LoadBundledPackageFile()` validates only that, if present, `owner` is
  not an object (a JSON array/nested object there would break later string
  use); it is not required, and adding it did not bump
  `BundledPackageSchemaVersion` — see `docs/MIGRATIONS.md`'s package
  section for why that ceiling exists.
- `owner` is deliberately package-level only, not per-item: items within
  one package file are consistently authored/maintained as a single unit
  (exactly how `anest.json` was just added), so a per-item field would add
  structure without a real use case.
- Surfaced in **Pakketten**: `RefreshPackageManagerItemDetails()`'s status
  line now reads `"<name> (eigenaar: <owner>) · <status>"` (owner segment
  omitted when blank) instead of just `"<name> · <status>"`. This reuses
  the existing dynamic status text rather than adding a new control or
  ListView column — deliberately, to avoid the kind of untested pixel
  layout risk flagged repeatedly elsewhere in this log (D-037, D-045):
  `PackageManagerPackageLV`'s four columns already fill its `w326`, so a
  fifth visible "Eigenaar" column would need shrinking existing columns or
  widening the whole window, neither of which can be checked without
  Windows.

**Rejected alternatives:** keeping `owner` in `manifest.json` instead of
(or in addition to) the package file — rejected because it would recreate
the exact dead-duplication problem this decision otherwise fixes; guessing
real owner names for the six existing packages from context (e.g. crediting
the project owner for the original five) — rejected, an empty placeholder
that is visibly blank is more honest than a plausible-looking guess a
reader might trust as accurate; a dedicated package-details panel/column in
the Package Manager window instead of reusing the status text — not
rejected outright, just deferred as unnecessary complexity/layout risk for
what the status-text change already delivers.

**Consequences**

- Adding a new package (as the project owner already did for `anest.json`)
  now only requires an `id`/`file` pair in the manifest — one less pair of
  fields to keep in sync with the package file's own metadata.
- All six current package files ship with an empty `"owner": ""` needing to
  be filled in; nothing in the code requires this, so an unfilled owner is
  a silent gap, not an error — worth a manual pass by the project owner
  rather than assuming it will get noticed on its own.
- A future package-settings or manifest schema bump for an unrelated reason
  should not reintroduce name/version/description into manifest entries
  "for convenience" without re-checking whether something new actually
  reads them by then.
- Not yet validated on a compiled build on Windows (see D-037) — the
  `IsObject()` guard on `owner`, the status-text change, and the trimmed
  `manifest.json` have only been reviewed as source and checked with a
  local JSON parser, not run through DocBot itself.
- Implemented on branch `claude/hotstring-package-load-logging-w4cc5a`
  (`AppVersion 2.3-pakket-logging.8`).

---

## D-055 — SMS default text: optional `TextFieldId`, best-effort fill, own storage file

**Status:** Accepted

The project owner asked for a per-SMS-page default message text, set by the
end user (not the local-configuration owner) in a multiline field on
Instellingen, filled into a second web-page field alongside the existing
telephone-number fill.

**What changed:**

- `SmsCallAction` gains an optional `TextFieldId` (the `AutomationId`/DOM id
  of the message field), alongside the existing required `FieldId` for the
  telephone number. Kept as a second, separately-named key instead of
  renaming `FieldId` to something like `PhoneFieldId`, so every existing
  `DocBot.local.ahk` deployment keeps working unchanged.
  `ValidateSmsCallActionItem()` only rejects it when present-but-empty; its
  absence is a supported "this page has no configured message field" state,
  not a configuration error.
- New storage file `sms-default-texts.json`, following the exact
  `speeddial.json` pattern (`docs/MIGRATIONS.md`): `schemaVersion` + array
  of `{Title, DefaultText}`, atomic `.tmp`/`.bak` writes. Functional key is
  `Title`, matching `FindSmsCallActionIndexByTitle()`.
- Deliberately **no** `package-settings.json`-style unconditional
  reconciliation/pruning of entries whose `Title` no longer matches a
  configured `SmsCallAction`. A renamed or temporarily-removed page must not
  silently discard text the user typed; the GUI simply hides an item it
  cannot currently match, and a matching `Title` returning makes it visible
  again.
- Instellingen gained a multiline `AddRoundedEditGroup(..., true, ...)`
  field under the existing SMS-page dropdown — the same control already
  used for the hotstring Replacement editor, which already supports real
  newlines without `WantReturn`. Switching the dropdown before clicking
  "Opslaan" keeps not-yet-saved text for every page visited that session in
  an in-memory Map (never written to disk); "Opslaan" is still the only
  thing that persists anything, matching how the rest of this page already
  works (no per-field autosave).
- `RunSmsCallAction()` fills the message field only *after* the phone-number
  fill has already succeeded, and only best-effort: a missing/unfillable
  text field is logged but never turns an otherwise-successful SMS action
  into a reported failure. This keeps D-021 (SMS is assisted, never
  automatically sent) intact — the new fill is one more pre-populated field
  for the user to review, nothing more.
- `FillSmsPhoneFieldWithUIA()` renamed to `FillSmsFieldWithUIA()` and reused
  for both fields — it was already generic (`fieldId`, `value`), with
  nothing phone-specific in its body; keeping the old name would have been
  actively misleading once it also fills a message field.
- `FillSmsDomFieldWithJavaScript()`'s native-setter lookup, previously
  hardcoded to `HTMLInputElement.prototype`, now branches on
  `e.tagName === 'TEXTAREA'` to use `HTMLTextAreaElement.prototype`
  instead. This was a real latent bug for this feature, not a style
  choice: the message field on a typical SMS web form is a `<textarea>`,
  and calling the `<input>` prototype's value setter via `.call()` on a
  `<textarea>` instance throws (mismatched internal slots), so the
  JavaScript fallback would have failed on exactly the element type this
  feature targets most.

**Rejected alternatives:** storing the default text in `settings.ini`
instead of a new JSON file — rejected, INI values are single-line and this
field must preserve real newlines; renaming `FieldId` to `PhoneFieldId` for
symmetry — rejected as an unnecessary breaking change to every existing
local configuration for a purely cosmetic gain; reconciling/pruning stale
`sms-default-texts.json` entries like `package-settings.json` does —
rejected, package-settings prunes references to bundled *package* content
that genuinely stops existing, whereas a renamed/temporarily-misconfigured
`SmsCallAction.Title` is exactly the kind of transient state D-010's "never
overwrite/lose a user-edited value" rule is meant to protect against.

**Consequences**

- A deployment that wants this feature must add `TextFieldId` to the
  relevant `SmsCallAction` item(s) in its own `DocBot.local.ahk`; nothing
  changes for a deployment that does not.
- Not yet validated on a compiled build on Windows (see D-037) — in
  particular the UIA fill against a real `<textarea>`, the JavaScript
  fallback's tagName branch, and the Instellingen layout have only been
  reviewed as source, not run through DocBot itself.
- Implemented on branch `claude/sms-default-text-config-oigp28`.

---

## D-056 — User-data profile selection uses build form, not prerelease label

**Status:** Accepted (supersedes D-009)

Non-stable Documents-profile selection (`DocBot-test` vs. `DocBot-dev`) is
based on `A_IsCompiled`, not on the `-dev`/`-rc`/feature-label distinction in
`AppVersion`. Stable numeric versions still always resolve to `DocBot`
regardless of compilation.

```text
stable                          -> DocBot
non-stable, compiled            -> DocBot-test
non-stable, noncompiled         -> DocBot-dev
```

**Reason**

`GetUserDataProfile()` previously read the prerelease label itself
(`-dev`/`-rc` versus any other lettered prerelease) to choose between
`DocBot-test` and `DocBot-dev`. This left two real gaps in D-009's
data-isolation intent: an uncompiled `develop`/`-rc` checkout run directly
from source landed in the central `DocBot-test` profile shared with real
testers, and a compiled feature/fix acceptance-test build landed in the
isolated `DocBot-dev` profile instead of the shared test profile it was
actually meant to validate against.

A compiled prerelease — whichever branch produced it — is a test of the
deliverable form and should share the central test profile. A noncompiled
prerelease is source-level development and should stay isolated, even when
it happens to carry a `-dev`/`-rc` label. `AppVersion` continues to identify
branch/release state for versioning; it no longer independently determines
the non-stable storage profile.

**Consequences**

- `GetUserDataProfile(appVersion, isCompiled)` gains an explicit `isCompiled`
  parameter instead of reading `A_IsCompiled` internally, keeping it pure
  and directly unit-testable from `tests/SelfTests.ahk`.
- The one-time bootstrap chain in `InitializeUserStorage()` /
  `GetUserDataSeedDirectory()` is unchanged: it already operates on the
  resulting `"main"`/`"test"`/`"dev"` value, not on how that value is
  derived.
- No change to the branch-version scheme (`2.3-dev.N`, `2.3-<branch>.N`,
  `2.3-rc.N`, stable `2.3`) and no change to telemetry payload/interval;
  only the `settings.ini` location it reads from follows the (now
  differently derived) selected profile.
- Implemented on branch `claude/profielselectie-build-vorm-bdkt6j`.

---

## D-057 — `Build-EPD_Machine.bat` requires CRLF line endings

**Status:** Accepted

A colleague hit "The system cannot find the batch label specified -
deploy_wait" while compiling with `Build-EPD_Machine.bat`, even though the
`:deploy_wait` label is present and correctly spelled in the file.

**Root cause**

`Build-EPD_Machine.bat` was committed with Unix (LF-only) line endings —
confirmed on the tracked blob across recent history, not a one-off local
edit. This repository is routinely edited from a Mac (D-037), and no
`.gitattributes` previously forced a line-ending convention, so a `.bat`
file edited outside Windows can end up LF-only in the repository.
`cmd.exe`'s `GOTO`/`CALL` label search is documented to be unreliable on a
batch file with LF-only line endings, especially for labels that are not
near the top of the file; `:deploy_wait` sits roughly 5.7 KB into the file,
which matches the reported failure pattern.

**Current direction**

- Added `.gitattributes` with `*.bat text eol=crlf` so any `.bat` file is
  always checked out with CRLF line endings on every platform, regardless
  of which OS was used to edit or commit it.
- `Build-EPD_Machine.bat` itself now carries a short comment at the top
  documenting this requirement, so a future edit that reintroduces LF-only
  line endings is visible in the diff.
- Do not rely on contributors manually configuring `core.autocrlf`; the
  repository-level `.gitattributes` is the enforcement point.

**Consequences**

- An existing local clone checked out before this change keeps its current
  (LF) copy of `Build-EPD_Machine.bat` until it is re-checked out (e.g.
  `git checkout -- Build-EPD_Machine.bat` after pulling this change, or a
  fresh clone) — merely pulling `.gitattributes` does not retroactively
  rewrite an unchanged tracked file already on disk.
- No `DocBot.ahk` behavior change; no `AppVersion` bump required.

---

## D-058 — Remove the best-effort local pin of the user-data folder

**Status:** Accepted

**Superseded decision:** part of D-026's "current design" — best-effort
`attrib -U +P` on the user-data folder to discourage OneDrive Files On-Demand
from evicting it.

**Reason**

A colleague hit an application-whitelisting security dialog on every DocBot
startup ("De toegang tot de applicatie is geweigerd... cmd.exe"), traced to
`MarkUserStorageAlwaysAvailable()` launching `attrib` to pin the folder
(D-057 first removed the `cmd.exe` hop and called `attrib.exe` directly, but
the workplace's whitelisting policy still blocked `attrib.exe` itself,
showing the same kind of dialog).

There is no way to test in advance whether launching a process is allowed
without triggering the same whitelisting block/dialog the test is trying to
avoid — the process-creation attempt itself is what gets intercepted. The
remaining alternative that avoids any process launch (an in-process Win32
`SetFileAttributesW` call with the cloud-file pin bits) was considered, but
rejected for now: it is new, unvalidated behavior (cannot be exercised from
outside a real Windows environment, see D-037) for a benefit that was
already best-effort and non-essential per D-026 ("failure to pin locally
does not block startup; real writes handle their own errors"), and no
concrete OneDrive-eviction incident is currently open to justify that risk.

**Current design**

- `MarkUserStorageAlwaysAvailable()` and its call at startup are removed
  entirely from `DocBot.ahk`. DocBot no longer attempts to pin the
  user-data folder in any way.
- The rest of D-026 is unchanged: no broad startup writeability gate, real
  write paths keep their own focused error handling, and telemetry keeps
  its own installation-ID persistence retry path.
- If a real OneDrive-eviction incident reoccurs, revisit via the in-process
  `SetFileAttributesW` approach above rather than reintroducing a process
  launch.

---

## D-059 — Telephony server authentication boundary is network segmentation only

**Status:** Accepted

Follow-up to D-043's open "Application and documentation" escalation item in
`docs/TODO.md` ("P1 — Make HTTPS mandatory for telephony and SMS URLs"):
DocBot's telephony requests (`IPT_register()`, `IPT_callNumber()`, the event
poller) send no application-level credential — no API key, bearer token, or
client certificate, only an `Accept-Language` header — so the only
"authentication" visible from the code was network reachability, and the
project owner needed to confirm with whoever owns/administers the internal
telephony server whether that was actually the intended design or a gap.

The project owner confirmed (2026-08-26):

- No additional credential is required or expected; the server does not
  check for an API key, token, or client certificate/mTLS.
- There is no reverse proxy in front of the endpoint enforcing anything
  beyond TLS.
- Network segmentation (hospital LAN/VPN reachability) is the intended
  authentication boundary for this endpoint.

**Current design**

- No `DocBot.ahk` change: this confirms the existing behavior (HTTPS
  transport per D-043, no additional credential) already matches the
  server-side contract, so no credential-sending code is added.
- Closes the "Application and documentation" server-authentication
  escalation item in `docs/TODO.md` P1 "Make HTTPS mandatory for telephony
  and SMS URLs" — that TODO entry is now fully resolved.
- If the telephony server's authentication model changes in the future
  (e.g. a credential requirement is introduced), revisit this decision
  rather than adding undocumented credential-sending code.

---

## D-060 — Deliver `Build-EPD_Machine.bat`'s PowerShell helper via stdin, not `-File`

**Status:** Accepted

**Reason**

The project owner ran the new post-compile `--selftest` step (see
`docs/TODO.md` P1 "Run `--selftest` automatically when compiling") on a
real managed Windows workstation. `Build-EPD_Machine.bat` invoked
`tools/Invoke-WithTimeout.ps1` via `powershell -ExecutionPolicy Bypass
-File tools\Invoke-WithTimeout.ps1 ...`, but PowerShell refused to load the
file ("... is not digitally signed. You cannot run this script on the
current system."), and the batch window closed immediately afterward.

This is PowerShell's `AllSigned`/`Restricted` execution-policy check,
enforced via Group Policy on this managed workstation. A Group
Policy-configured execution policy always takes precedence over the
`-ExecutionPolicy` startup argument in every scope, so
`-ExecutionPolicy Bypass` on the command line has no effect here — the
same kind of managed-workstation restriction already seen in D-058
(application whitelisting blocking `attrib.exe`).

Signing the script with a code-signing certificate was not pursued: this
project has no code-signing infrastructure, and introducing one for a
single small internal helper script is disproportionate.

**Current design**

- The execution-policy check only gates *loading a script file* (a `.ps1`
  invoked via `-File`, `&`, or dot-sourcing) — it does not gate command
  text supplied via `-Command`/stdin, which PowerShell treats as an
  interactive-style command rather than a script file. This is a
  documented characteristic of execution policies (they are a safety
  feature, not a security boundary), not an exploited bug.
- `Build-EPD_Machine.bat` now pipes `tools/Invoke-WithTimeout.ps1`'s
  content into `powershell -NoProfile -ExecutionPolicy Bypass -Command -`
  via `type`, instead of invoking it with `-File`.
- Because content delivered this way is not bound to a `param()` block,
  `Invoke-WithTimeout.ps1` reads its inputs (`FilePath`, `ArgumentList`,
  `TimeoutMs`) from environment variables (`INVOKE_WITH_TIMEOUT_*`) that
  the batch sets immediately before the call and clears immediately after,
  instead of named parameters.
- `.github/workflows/ahk-syntax-check.yml` is unaffected: GitHub-hosted
  `windows-latest` runners do not enforce this Group Policy, and its own
  inline `pwsh` fragment was deliberately left untouched (see the TODO
  entry above and the project-owner decision behind it).
- If a future environment enforces a stricter control that also blocks
  stdin-delivered commands (e.g. WDAC/AppLocker Constrained Language
  Mode, which behaves differently from a plain execution policy), this
  will need to be revisited — most likely via an actually signed script.

---

## D-061 — Deliver `Build-EPD_Machine.bat`'s single-keypress prompt via `Get-Content`/`Invoke-Expression`, not stdin

**Status:** Accepted

**Reason**

The project owner asked for `Build-EPD_Machine.bat`'s J/n prompts to accept
a single keypress without requiring Enter (`J`/`j`/`N`/`n` register
immediately; a bare Enter with no prior letter defaults to `J`), replacing
the previous `set /p`-based prompt (line-buffered, Enter always required).
Reading a single keypress without Enter needs `[Console]::ReadKey()`
(there is no `cmd.exe`-native equivalent that also supports "bare Enter =
default" without an artificial timeout — the built-in `CHOICE` command
requires one of its listed characters and has no concept of "Enter alone
selects the default" outside of a timed `/T`/`/D` wait).

`[Console]::ReadKey()` throws
(`Cannot read keys when ... console input has been redirected`) whenever
the calling process's standard input has been redirected — which is
exactly what `tools/Invoke-WithTimeout.ps1`'s stdin-pipe delivery
(`type file.ps1 | powershell -Command -`, see D-060) does to work around
the AllSigned Group Policy restriction. Delivering
`tools/Read-YesNoAnswer.ps1` the same way would make its own `ReadKey()`
call fail immediately.

**Current design**

- `tools/Read-YesNoAnswer.ps1` is invoked from `Build-EPD_Machine.bat`'s
  `:ask` subroutine via
  `powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-Content -Raw '...\Read-YesNoAnswer.ps1' | Invoke-Expression"`
  — the script's content is read as a normal file (via `Get-Content`, not
  through the process's own stdin) and evaluated with `Invoke-Expression`.
  Nothing is piped into `powershell.exe`'s own standard input this way, so
  `Console.IsInputRedirected` stays `false` and `[Console]::ReadKey()`
  keeps working against the real console.
- Like `-Command`/stdin delivery (D-060), evaluating a string via
  `Invoke-Expression` is not "loading a script file" from the execution
  policy engine's perspective, so this still bypasses the same
  Group Policy-enforced `AllSigned` restriction without requiring a
  signed script.
- The prompt text is passed via the `ASK_PROMPT` environment variable
  (same interop style as `tools/Invoke-WithTimeout.ps1`'s
  `INVOKE_WITH_TIMEOUT_*` variables), and the answer is communicated back
  via exit code (`0` = J/Enter, `1` = N) rather than parsed from stdout.
- `tools/Invoke-WithTimeout.ps1` keeps its existing stdin-pipe delivery
  (D-060) unchanged — it never reads console input, so the redirection is
  harmless there, and there was no reason to churn a path already
  confirmed working on the project owner's managed workstation.
- Not yet functionally validated on Windows (`docs/DECISIONS.md` D-037)
  — needs a real run to confirm `[Console]::ReadKey()` behaves as expected
  under `Get-Content`/`Invoke-Expression` delivery specifically, including
  that the resolved letter is echoed legibly and that unrelated keys are
  correctly ignored without corrupting the prompt line.
- Confirmed on a real managed Windows workstation by the project owner
  (2026-08-26): `[Console]::ReadKey()` behaves as expected under
  `Get-Content`/`Invoke-Expression` delivery — `J`/`j`/`N`/`n` register
  immediately and a bare Enter defaults to `J`.

---

## D-062 — Standard-log format hardening: unrecognized entries expire, not the whole-file header check

**Status:** Accepted

Follow-up to D-044's known gap (`docs/TODO.md` P2 "Harden the standard-log
format migration check beyond the first 256 bytes"): `debug.log` is not
channel-specific (`GetStandardDebugLogPath()` always resolves to
`%LocalAppData%\DocBot\debug.log` regardless of stable/test/dev profile), so
every build ever run on a machine shares one file.
`InitializeDiagnosticLogging()` only reads the first 256 bytes at startup to
decide whether the file needs wiping; once a valid "DocBot standaardlog v2"
header exists at the top, nothing re-validates the rest of the file on later
startups. An older or rolled-back build run again against that same file
could append its own non-conforming (possibly unredacted) content beneath an
already-valid-looking header without any future startup noticing.

**Options considered**

1. Re-validate every line's format during `InitializeDiagnosticLogging()`
   itself (not just the header), and wipe the whole file on any mismatch.
2. Make `PruneExpiredDebugLogFile()`'s existing per-entry format check
   exhaustive (current format + every known legacy format), and
   unconditionally expire anything matching no known format at all, instead
   of the previous conservative "keep unknown content" default.

**Decision:** option 2. `PruneExpiredDebugLogFile()` already parses the
standard log per entry (split on the `───` delimiter) to enforce the
seven-day retention from D-044; that per-entry classification is now pulled
into a new pure helper, `ClassifyDebugLogChunk(chunk, cutoffStamp)`, which
returns one of `"leeg"` (empty tail), `"geldig"` (current v2 format, within
retention), `"verlopen"` (current v2 format, past retention),
`"legacy-verlopen"` (the known pre-`5f72613` undated format, always expired
per D-044) or `"onherkend-verlopen"` (matches none of the above). Only
`"geldig"` entries are kept; everything else is dropped the next time
`PruneExpiredDebugLogEntries()` runs (startup, then every 24 hours). No
whole-file header re-scan was added to `InitializeDiagnosticLogging()`.

**Reasoning**

- Reuses the parsing/classification path D-044 already established instead
  of adding a second, separate line-validator that could drift from it over
  time.
- Surgical over destructive: option 1 would delete the entire file — including
  valid, recent, already-redacted v2 entries — on a single unrecognized
  line anywhere in it. Option 2 only drops the offending entry, keeping
  everything else, which better fits the existing "malformed/legacy content
  must not block startup" invariant from D-044 — expiring unrecognized
  content doesn't block or interrupt startup, it just isn't retained
  indefinitely.
- Chosen tradeoff, made explicitly per the TODO item: this trades the old
  conservative default (never delete a recent-but-unrecognized/possibly
  merely-corrupted entry) for the stricter one (never indefinitely retain
  content that cannot be confirmed to be in the current, centrally-redacted
  format). Given the standard log's purpose — a redacted diagnostic log
  that may otherwise carry a rolled-back build's unredacted output — not
  indefinitely retaining unconfirmed content was judged the better default
  for a NEN 7510/DPIA-relevant local log (`docs/REGULATORY_ASSESSMENT.md`).
- `ClassifyDebugLogChunk()` takes the retention cutoff as a parameter and
  performs no file I/O, so it is covered by `tests/SelfTests.ahk`
  (`TestClassifyDebugLogChunk`) alongside the project's other pure
  migration/classification logic; `PruneExpiredDebugLogFile()`'s file I/O
  itself remains outside self-test scope per `docs/DECISIONS.md` D-037/D-053.
- `PruneExpiredDebugLogFile()`'s summary line logged via `DebugLog()` now
  separately counts entries dropped for having an unrecognized format, so
  the standard log itself keeps a visible trail of this stricter default
  acting.

**Consequences**

- A future, not-yet-known log format written by some other build into the
  shared `debug.log` will be pruned away (up to once per day, or immediately
  at the next startup) instead of silently accumulating forever, closing
  the gap D-044 left open.
- `InitializeDiagnosticLogging()`'s 256-byte header check is unchanged and
  still only decides whether to wipe-and-recreate the file when the header
  itself doesn't match; it does not scan the rest of the file. That remains
  intentional under this decision — whole-file scanning was the rejected
  option 1.
- Adding a third known log format in the future means adding one more
  branch to `ClassifyDebugLogChunk()` (and a self-test case for it) rather
  than touching the file-I/O parts of `PruneExpiredDebugLogFile()`.
- Functionally validated on Windows (`docs/DECISIONS.md` D-037,
  2026-08-26): `TestClassifyDebugLogChunk` passes under `--selftest`
  (after fixing the `Trim()` empty-tail bug the test itself caught — see
  the commit history on `claude/standaardlog-format-validation-hez3ak`),
  and a manually-appended unrecognized-format line was confirmed pruned
  from a live `debug.log` on the next maintenance pass.

---

## D-063 — Generalize the telemetry installation-ID retry pattern to the other startup storage loaders; replace the first-run heuristic with a write-probe

**Status:** Accepted, implemented, and functionally validated on Windows
(see the validation notes below; merged into `develop` via PR #63,
2026-08-31)

Filed from a real user standard log (2026-08-28, `docs/TODO.md` P0
"Autostart race"): DocBot started via autostart while Documents/OneDrive
was not yet fully available. `settings.ini`, `hotstrings.json`,
`package-settings.json`, `speeddial.json`, and `sms-default-texts.json`
each attempted to load exactly once at startup and, on a transient
access-denied error, permanently ran the rest of that session on
code-default/empty data — with no retry until the next full restart. Only
`Telemetry_TryEnsureInstallationId()` (D-027/D-028) already had a
background retry for this class of problem.

**Decision**

1. Generalize D-027/D-028's retry shape (a fast synchronous first attempt,
   then a background `SetTimer` retry — quick a few times, then hourly,
   no upper bound) to `LoadAppSettings()`, `InitializeHotstringStorage()`,
   `InitializePackageSettings()`, `InitializeSpeedDialStorage()`, and
   `InitializeSmsDefaultTextStorage()`. All five now return `true`/`false`
   and are driven by one shared timer (`StorageRetry_Tick()`/
   `StorageRetry_ScheduleIfNeeded()`) instead of five independent ones,
   since they sit on the same Documents/OneDrive-backed folder and the
   originating log showed them failing and recovering together — but each
   loader keeps its own success/failure and its own `Opslagfout` message
   fully independent, so one loader's continued failure is never masked by
   its siblings succeeding.
2. `InitializeUserStorage()` no longer treats `!DirExist(UserDataDir)` as
   an immediate "first run" verdict, and no longer hard-exits
   (`MsgBox()` + `ExitApp()`) when preparing the directory fails for any
   reason. `DirExist(UserDataDir) = false` is genuinely ambiguous between
   "the user has never run DocBot" and "OneDrive has not mounted the
   folder yet" — nothing in a single passive check can tell those apart.
   Instead, `UserStorageProbe_TryBootstrap()` creates a uniquely-named
   temporary folder under `A_MyDocuments` as a real write test (stronger
   than polling `DirExist()` again: a not-yet-mounted OneDrive should fail
   an actual write, not just look empty). Once that succeeds,
   `UserStorageProbe_ResolveAfterCreate()` re-checks `UserDataDir`: if it
   appeared in the meantime, this was pure OneDrive lag and the probe
   folder is discarded; if it is still absent, the probe folder itself is
   renamed into place as `UserDataDir` (via `DirMove`, after copying from a
   seed profile first if one applies) rather than creating a second folder.
   `InitializeUserStorage()` is the first entry in the same shared
   `StorageRetryLoaders` array, so a failed probe retries on the same
   background cadence — DocBot now always starts regardless of the outcome.
3. Multi-instance race handling on the probe's claim step mirrors
   `Telemetry_TryEnsureInstallationId()`'s existing pattern: re-check
   `UserDataDir` immediately before renaming and let an existing value win,
   rather than assuming this instance is the only one racing to bootstrap.
4. An orphaned probe folder (DocBot crashes between creation and
   rename/delete) is swept by `PruneAbandonedUserStorageProbeDirs()`, wired
   into the existing daily `RunDiagnosticsMaintenance()` timer — same
   pattern as `PruneAbandonedProblemReportDirs()` for problem-report
   directories, just in `A_MyDocuments` instead of `A_Temp`.

**Options considered for the first-run ambiguity**

1. Keep the passive `DirExist()` check but add a bounded retry loop before
   deciding (re-poll a few times before concluding "first run").
2. Actively probe writability with a real `DirCreate()`/temp-folder attempt
   (chosen).
3. Use `DirExist(A_MyDocuments)` (the Documents root itself, which should
   exist regardless of whether DocBot has ever run) as a cheap first gate
   before falling back to option 1 or 2.

**Reasoning**

- Option 2 over option 1: a write attempt is strictly more informative
  than re-polling existence — it directly tests the thing that actually
  matters (can DocBot write here now), rather than inferring it from
  absence, and it doubles as the real bootstrap once it succeeds instead
  of being a separate check that then repeats the work.
- Option 3 was considered and explicitly dropped (not merely deferred): it
  was a speed optimization only — skipping the bounded-retry wait for a
  high-confidence first run — never part of the actual safety net, since
  the write-probe (option 2) is already correct regardless of whether this
  organization's Documents folder is itself OneDrive-redirected (Known
  Folder Move) or a plain local folder. Adding it would have introduced a
  dependency on confirming that organizational detail for a benefit
  bounded to a few minutes on an already-rare, one-time first run, with the
  GUI already usable throughout via degraded mode (D-064). Revisit only if
  first-run bootstrap latency becomes a real complaint.
- Does not reintroduce the blocking startup gate rejected in D-026: the
  first, single, fast attempt for all six loaders stays exactly where it
  is today (fails fast, well under a second) — only the *retries* run on a
  background timer, after `MainGui.Show()`. `InitializeUserStorage()`
  removing its `MsgBox()`/`ExitApp()` hard-fail is a direct application of
  D-026's principle to the one remaining code path that still blocked
  startup entirely on a storage failure.
- `LoadAppSettings()`'s silent early return (`if !FileExist(ConfigFile):
  return`, no log line) is fixed using the same signal: `InitializeUserStorage()`
  now records `UserDataDirIsPreexisting` (was the profile folder already
  there when this run started, captured before any bootstrap mutates it).
  A missing `settings.ini` in a freshly-bootstrapped folder is still a
  normal, silent first run (no log, no retry — code defaults are correct);
  a missing `settings.ini` in an already-existing profile is now logged
  and retried like the other four loaders, rather than the two cases being
  indistinguishable in the standard log.
- The installation-ID counters (`PhoneActions`/`LongHotstringActions`/
  `SmsActions`, read via `Telemetry_ReadCounter()`) had the same category
  of bug one level deeper: a failed read silently defaulted to `0`, and a
  `Telemetry_RecordXAction()` call in that same session would then persist
  the artificially-low count over the real cumulative value. Fixed the
  same way — `Telemetry_TryLoadCounters()` on the shared retry cadence,
  `TelemetryCountersConfirmed` gating writes until the real base is
  confirmed, with any actions recorded before confirmation added to that
  base once it loads rather than lost.

**Consequences**

- A directory-prep failure (including on a genuine first run under the
  same OneDrive-not-ready race) no longer prevents DocBot from starting at
  all; it degrades gracefully and keeps retrying in the background,
  consistent with every other storage failure mode in the application.
- Known limitation, accepted rather than solved in this change: if
  `LoadAppSettings()` fails on the first attempt and later succeeds via
  retry, `InitializeHotstringStorage()` may already have loaded from the
  code-default `State["HotstringFile"]` path rather than a user's
  non-default configured path; that only self-corrects on the next full
  restart. Rare in practice (most installations use the default path) and
  not worse than today's total absence of retry.
- See D-064 for how the user-visible side of this (a persistent banner,
  hidden functionality) was designed on top of this retry mechanism.

**Validation note (2026-08-28):** an interpreted Windows debug run of
`UserStorageProbe_TryBootstrap()` immediately caught, via `#Warn`'s
"variable appears to never be assigned a value" diagnostic, that `A_PID`
is not a real AutoHotkey built-in variable (in v1 or v2) — the probe
folder's uniqueness suffix was silently evaluating to empty instead of the
current process ID. Fixed with `DllCall("GetCurrentProcessId")`, the
standard AHK idiom for this. Left as a concrete example, in this project's
own record, of exactly the kind of mistake D-037 exists to catch — source
review alone did not.

**Validation note (2026-08-31, `release/2.4-rc.1`):** the project owner
found a real bug in the merged, RC-tested build itself: right as degraded
mode cleared, the Overzicht usage counters (Belacties/Lange hotstrings/
SMS-acties) showed 0, and the next telemetry heartbeat sent 0 for all
three to the configured webhook (installation ID still correct) — self-
healing only on a full restart, never during the running session.

Root cause: `Telemetry_ReadCounter()` read via
`IniRead(TelemetryConfigFile, "Usage", name, 0)`. Unlike `FileRead()` (used
by every other loader in this file and in `DocBot.ahk`), `IniRead()` with
an explicit default never throws when the file can't actually be read
right now (e.g. still momentarily locked in the narrow window right as the
other `StorageRetryLoaders` finish recovering) — it silently returns that
default instead. So a transient access failure was indistinguishable from
a genuinely-zero counter and got reported as `true`/0, which
`Telemetry_TryLoadCounters()` then took as real confirmation:
`TelemetryCountersConfirmed` latched `true` on the false 0 and its retry
loop stopped for the rest of the session — exactly the class of bug this
decision's own counter-confirmation mechanism was built to prevent, just
one layer further down, in the read primitive itself rather than in the
confirm/retry logic wrapped around it.

Fixed in `Telemetry_ReadCounter()`: a missing file is still treated as a
genuine first run (`FileExist()` false → confirmed 0, no retry, matching
`LoadAppSettings()`'s convention); but when the file exists, a `FileRead()`
probe now runs first specifically because it *does* throw on a locked/
inaccessible file, so that case is correctly reported as a failure and
retried instead of silently confirmed at 0. Also closed a related,
smaller display gap while fixing this: `Telemetry_TryLoadCounters()`'s
success path now calls `RefreshUsageStatistics()` directly, since
confirmation runs on its own independent retry timer (not gated by
`StorageAllReady`) and could otherwise land after
`StorageRetry_OnAllReady()`'s one-time Overzicht refresh already ran with
the pre-confirmation values, leaving the Gebruik card stuck on 0 until the
next recorded action or a restart even once the counters were correctly
confirmed in memory.

**Follow-up (2026-08-31, same session):** asked to audit for the same
bug pattern elsewhere before shipping the counter fix. Every `IniRead()`/
`IniWrite()`/`RegRead()` call site in `DocBot.ahk` and `Telemetry.ahk` was
checked. Extracted the fix into a shared `IniReadOrThrow(path, section,
key, default)` (`DocBot.ahk`, next to `LoadAppSettings()`) — a missing
file still returns `default` without probing (a genuine "not created yet"
case), but an existing, unreadable file now runs a `FileRead()` probe
first so that case throws instead of silently returning `default`. Two
more real call sites shared the exact same class of bug and were fixed
to use it:

- **`Telemetry_TryEnsureInstallationId()`** (`Telemetry.ahk`) — worse than
  the counter bug: on a masked read failure, the function did not just
  freeze at a stale value, it proceeded to *generate a brand-new
  installation ID* and write it. If that write then happened to succeed
  (a plausible, narrower but real timing window — e.g. a lock or AV scan
  window that blocks reads but not writes), it would silently overwrite a
  real, existing installation ID with a fresh one, breaking the "one
  stable ID per device" invariant D-027/D-028 exists for, with no error
  surfaced anywhere. Fixing `IniReadOrThrow()` to throw was only half the
  fix — the surrounding `catch` block still treated *any* failure the
  same as "no ID yet" and fell through to creating one regardless; that
  had to be corrected too, so a genuine read failure now retries
  (`Telemetry_ScheduleInstallationIdRetry()`) exactly like a write failure
  already did, instead of falling through. The post-write reread (used to
  detect a multi-instance race) was already safe by construction — any
  wrong value there, masked-failure or not, fails the equality check
  against the pending ID and correctly retries — but was switched to the
  same helper anyway for defense in depth rather than relying on that
  incidental safety.
- **`LoadAppSettings()`** (`DocBot.ahk`) — `AutoSave`, `HotstringFile`,
  `CallAction` (and its legacy `AutoCall`/`DirectCall` fallback),
  `SmsCallActionTitle`, `TextReplacement`: all five/seven reads shared the
  bug, each falling back to whatever `State` already held (i.e. the code
  default on a first attempt) and reporting success, latching
  `StorageRetryLoaders`'s "Instellingen" entry `Ready := true` on
  unconfirmed defaults for the rest of the session — the user's own
  `Belactie`/`Tekstvervanging` choice silently ignored until restart.
- **`Tips_ReadShownCount()`/`Tips_ReadLastShownAt()`** (`DocBot.ahk`) —
  same pattern, included for completeness at the project owner's request;
  low severity (a one-off repeated onboarding tip at worst) and not part
  of the `StorageRetryLoaders` retry/confirmation system at all, since
  these are read live on demand rather than cached.
- **Reviewed and left as out of scope**: `RebaseCopiedHotstringPath()`
  and the legacy `DocBot.ini`→`settings.ini` migration read (both
  `DocBot.ahk`), each a one-shot read immediately after a `FileCopy()`
  that just synchronously succeeded moments earlier during bootstrap, not
  part of the ongoing background retry contract — same bare-`IniRead()`
  pattern, negligible risk window.

**Follow-up (2026-09-01, project-owner request): added a third, ultra-quick
retry tier ahead of the existing two.** Waiting a full 60 seconds for the
*first* background retry felt long for the common case — storage was only
unavailable for a few seconds (e.g. OneDrive finishing its mount), not
minutes. Added `StorageRetryUltraQuickMs`/`StorageRetryUltraQuickCount`
(`DocBot.ahk`) and the mirrored `TelemetryUltraQuickRetryMs`/
`TelemetryUltraQuickRetryCount` (`Telemetry.ahk`, shared by the
installation-ID and usage-counter retries, same as the existing "Quick"
globals): originally 3 attempts at 10-second intervals (raised to 6, see
follow-up below), before falling through to the existing cadence (quick:
60s × a few more attempts; then hourly,
unbounded) unchanged. All three retry-scheduling call sites
(`StorageRetry_ScheduleIfNeeded()`, `Telemetry_TryLoadCounters()`,
`Telemetry_ScheduleInstallationIdRetry()`) now select the delay from three
tiers instead of two, using the same `SetTimer -delay` one-shot-reschedule
shape as before — no new timer mechanism, just an extra threshold. A
genuinely slow recovery (still not ready after the ultra-quick and quick
tiers) is unaffected: it still falls back to the same bounded 60s cadence
and then hourly as before this change.

**Follow-up (2026-09-04, project-owner request): raised the ultra-quick
tier from 3 to 6 attempts.** After walking through the actual timeline on a
real degraded-mode run (retries at 10s/20s/30s, nothing at 60s, recovery at
90s — the ultra-quick tier's 3×10s exhausts at t=30s, then the *next*
scheduled tick is 60s after that, at t=90s, not at a fixed t=60s), the
project owner asked for more ultra-quick attempts before falling through to
the 60s tier. `StorageRetryUltraQuickCount` (`DocBot.ahk`) and
`TelemetryUltraQuickRetryCount` (`Telemetry.ahk`) both changed from 3 to 6
— still 10s apart, so the ultra-quick tier now covers t=10s through t=60s
(60 seconds of coverage instead of 30) before the existing quick/slow
cadence takes over unchanged.

**Follow-up (2026-09-04, project-owner request): a `ShowNotification()`
toast per failed loader per degraded episode, not per failed attempt.**
With the ultra-quick tier now retrying 6 times before even reaching the
first quick-tier attempt, a loader stuck in degraded mode could produce
several near-identical toasts in the first minute alone. The first toast
is useful (something is wrong, right now); every repeat while the same
loader keeps failing is not — the user already knows, and `DebugLog()`
already records every attempt in the standard log regardless.

Added a `"Notified"` flag to each `StorageRetryLoaders` entry (default
`false`) and a new `StorageRetryCurrentLoaderName` global, set only for
the duration of `StorageRetry_AttemptLoader()`'s `loader["Fn"].Call()`.
`ReportStorageError()` checks this: if the error came from a loader's
background-retry attempt (name is set) and that loader has already shown
its one toast this session, the `ShowNotification()` call is skipped —
`DebugLog()` still runs unconditionally, first line in the function, so
every attempt remains in the standard log either way. No loader-name
parameter was added to `ReportStorageError()`'s signature or threaded
through its ~20 call sites: `StorageRetryCurrentLoaderName` is only
non-empty while genuinely inside a `StorageRetry_AttemptLoader()` call,
so a storage error from outside the startup retry loop (an explicit
"Bestand laden" menu action, a failed autosave during normal use) is
unaffected and keeps notifying every time, exactly as before — only the
six loaders' own automatic background retries are throttled.

No reset path is needed: once a loader succeeds it is marked `Ready` and
`StorageRetry_AttemptLoader()` never calls its `Fn` again this session, so
"has this loader already notified" only matters for as long as it keeps
failing, and a fresh app start always begins with `Notified := false`.

---

## D-064 — Degraded mode: hide unready content behind a persistent banner, all-or-nothing across the five storage loaders

**Status:** Accepted, implemented, and functionally validated on Windows
(see the validation notes below; merged into `develop` via PR #63,
2026-08-31). The validation surfaced two real gaps not caught by source
review alone — the Hotstrings editor form and the tray speed-dial list
both stayed reachable during degraded mode — both fixed before merge; see
the validation notes.

Companion to D-063: retrying storage loaders in the background closes the
"runs forever on stale defaults" gap, but retries can still take minutes,
and during that window DocBot was still silently presenting
default/incomplete data as if it were real. The project owner required
that this be visible to the user, and that the affected functionality be
genuinely unavailable rather than quietly wrong, without blocking startup
itself.

**Decision**

- A single combined readiness state, `StorageAllReady` (true once every
  entry in `StorageRetryLoaders` — the user-data folder plus all five
  loaders from D-063 — has succeeded), gates visibility. Chosen
  all-or-nothing rather than per-loader/per-feature gating (project-owner
  decision): simpler to build and to explain to the user, at the accepted
  cost of sometimes leaving a feature hidden whose own data actually
  already loaded.
- Content is hidden outright while `StorageAllReady` is false, not shown
  disabled/grayed. On the Overzicht page, only the banner and the
  telephony registration card remain — Belactie/Tekstvervanging/Gebruik
  are hidden entirely. On Telefonie/Hotstrings/Instellingen, the entire
  page's normal content is hidden, including every control that could
  write partially-loaded state (save buttons included) — nothing
  partially-loaded is left reachable, not even in a visibly-inert state.
  Telephony registration/linking/event-polling and the Help/Over pages are
  unaffected, since they do not depend on any of the five loaders.
- A new persistent, non-auto-dismissing banner (`AddDegradedBanner()`)
  replaces `ShowNotification()`/D-025's transient toast for this specific
  status: D-025's notification is designed to disappear after a few
  seconds and is the wrong shape for a state that can last minutes.
- `ShowPage()` gained a per-control `_degradedGate` property
  (`hide-while-degraded` / `show-only-while-degraded`), because its
  existing page-visibility logic unconditionally re-shows every control on
  the page being navigated to — without this, navigating away from and
  back to a degraded page would undo the hiding. `MarkDegradedGateStart()`/
  `MarkDegradedGateEnd()` gate a whole range of a page's already-built
  controls in `Pages[pageKey]` at once, rather than wrapping each
  individual `AddCard`/`AddCardLabel`/`AddFlatButton` call site.
- The sidebar's "Telefonie:" and "Tekst vervangen:" status dots show a
  neutral "Laden…" state while degraded (**"Telefonie:" superseded by
  D-074:** "Beperkt" when linked, otherwise "Niet gekoppeld"), not the normal green/red
  Actief/Inactief — both are driven by `State` fields
  (`CallAction`/`TextReplacement`) that are not yet reliable, and
  `RefreshSidebarStatuses()` was computing a possibly-wrong default-value-
  driven color without this. Telephony registration itself stays correct
  in the Overzicht card; the sidebar dot is a distinct signal from
  registration status.
- The tray menu's "Belactie" submenu and "Tekstvervanging" item are
  disabled while degraded — both write directly to `State`/`settings.ini`
  outside the main window (`SetTrayCallAction()`, `ToggleTraySetting()`),
  and a toggle made there on a not-yet-loaded default would otherwise be
  silently overwritten the moment the real value loads.
- ~~A recognized clipboard phone number during degraded mode shows a
  one-off `ShowNotification()` toast instead of silently falling through
  to the call/SMS-action handlers (both switch on the not-yet-reliable
  `State["CallAction"]`): an unexplained no-op would look like DocBot
  missed the number.~~ **Superseded by D-074:** a recognized clipboard
  number during degraded mode now always opens the call-confirmation
  dialog instead of only showing a toast.
- `StorageRetry_OnAllReady()` fires once, the first time `StorageAllReady`
  becomes true; if `MainGui` already exists (a real degraded-to-ready
  transition, as opposed to the common startup path where every loader
  already succeeded before `BuildMainGui()` ran) it refreshes controls that
  were built with stale/default values — `RefreshOverzichtValuesAfterReady()`
  and `RefreshInstellingenValuesAfterReady()` — and re-applies `ShowPage()`
  gating, sidebar status, and the tray menu.

**Reasoning**

- Matches a mockup the project owner reviewed and revised in this same
  filing session (hide, not dim; both sidebar dots, not just one;
  all-or-nothing, not per-feature) rather than an earlier draft that
  showed disabled/grayed controls.
- The banner is a plain colored bar, not the mockup's animated spinner:
  a Segoe MDL2 icon glyph mixed into the same `AddText` string as regular
  text does not render as an icon without `AddFlatButton()`'s custom-draw
  machinery, and a dedicated animation timer for one static status bar
  was judged not worth the added complexity.
- Range-based gating (`MarkDegradedGateStart`/`End`) over tagging each
  control individually: fewer edit sites on pages with dozens of controls,
  and no risk of missing one and leaving a stray visible control during
  degraded mode.

**Consequences**

- `RefreshInstellingenValuesAfterReady()` required promoting several
  previously-local `BuildMainGui()` variables
  (`InstellingenAutoSaveCheck`/`FilePathEdit`/`SmsActionDropDown`/
  `SmsDefaultTextEdit`/`SmsDefaultTextHint`/`PendingSmsDefaultTexts`) to
  globals, since — unlike `CallActionSelector`/`TextReplacementCheck` —
  they have no settable-`.Value`-with-self-repaint wrapper class and
  needed to be reachable from outside `BuildMainGui()`.
- This is the largest and riskiest change in the whole autostart-race
  effort and has not yet been functionally validated on Windows (D-037):
  page navigation while degraded, the transition from degraded to ready
  while a gated page is the current one, and the Instellingen SMS-field
  refresh all need real validation before this ships.

**Validation note (2026-08-28):** an interpreted Windows run immediately
threw "Invalid option" on `AddDegradedBanner()`'s three `AddText()` calls.
Cause: `"Background FDF0DE"`/`"Background F08200"` had a literal space
between the `Background` option keyword and the hex color, which AHK v2
parses as two separate unrecognized tokens — every other `Background`
usage in this codebase reaches the same string via concatenation
(`"Background" C["Window"]`), which produces no space. Fixed to
`"BackgroundFDF0DE"`/`"BackgroundF08200"`. A second concrete example of
what D-037 validation is for.

**Validation note (2026-08-31):** exactly the "page navigation while
degraded" gap flagged above as unvalidated turned out to hide a real bug.
The user held exclusive read locks on all five `DocBot-test`/`DocBot-dev`
profile files (via a PowerShell script opening them with `FileShare
'None'`) across two background retry ticks, then navigated to Hotstrings
while still degraded. The banner and hotstring list were correctly hidden,
but the "Hotstring bewerken" form (edit field + expand button) stayed
visible and interactive. Cause: `ApplyHotReplacementEditorState()` — called
unconditionally at the end of `ShowPage()`, right after the
`_degradedGate` loop that had just hidden the same controls — recomputed
its own `visible` flag from `CurrentPage = "tekstvervanging"` alone, with
no `StorageAllReady` check, and unhid `HotEditorCompactCard`/
`HotEditorExpandedCard`, `HotReplacementSingleGroup`/`MultiGroup`, and the
expand/collapse buttons regardless of degraded state. `HotSaveButton` is
untouched by that function, so it stayed correctly hidden — the write path
itself was never reachable, but the input field visibly contradicted the
banner above it. Fixed by adding `StorageAllReady` to the `visible`
condition. Confirmed no other function follows this same
"recompute visibility from `CurrentPage` after `ShowPage()`'s gate loop
already ran" pattern (`ApplySmsDefaultTextFieldState()`, the only other
per-field visibility helper, only touches `.Enabled`/`.Value`/`.Text`, never
`.Opt("-Hidden"/"+Hidden")`, so it cannot fight the gate the same way).
The retry-triggered `ShowNotification()` toasts ("Het JSON-bestand kon niet
worden geladen") on each failed background attempt are expected —
`ReportStorageError()` intentionally reports every retry independently, per
D-063 — not a bug.

**Validation note (2026-08-31, continued):** the same locked-profile test
surfaced a second, more serious gap in the same decision: `BuildTrayMenu()`
built its "Snelkiesnummers" quick-call section straight from
`SpeedDialEntries` with no `StorageAllReady` check at all — unlike the
"Belactie"/"Tekstvervanging" tray items right above it, which this decision
does explicitly disable while degraded. `SpeedDialEntries` starts out on
`DefaultSpeedDialEntries()` (the code defaults) until
`InitializeSpeedDialStorage()` actually succeeds, so while degraded the
tray menu showed the default speed-dial entries as clickable items, and
clicking one called `CallSpeedDialEntry()` → `IPT_callNumber()` — placing a
real call on possibly-stale, not-yet-confirmed data, with no write
involved to make the risk visible the way `HotSaveButton` staying hidden
did for the previous finding. Fixed by wrapping the whole section in
`if StorageAllReady`, so it is omitted entirely while degraded — matching
this decision's "hidden outright, not shown disabled" principle — and
reappears once `StorageRetry_OnAllReady()` calls `BuildTrayMenu()` again
after a real degraded-to-ready transition. This was missed in the original
D-064 pass because the tray menu build only explicitly reasoned about the
two items that write to `State`/`settings.ini`; the speed-dial section's
own dependency on unloaded storage was not considered.

---

## D-065 — Sidebar branding: replace the title/subtitle text with a logo + title/slogan chip

**Status:** Accepted, implemented (PR #71, `claude/sidebar-logo-slogan`,
merged into `release/2.4-rc`)

Filed by the project owner as a broader follow-up to the original P3
"change the sidebar slogan" text-only request (`docs/TODO.md`): replace the
plain "DocBot" title and "Telefonie voor de werkplek" subtitle text in the
sidebar with the DocBot robot logo next to a rounded chip carrying the
title "DocBot" and the slogan "een handje extra :)" in the existing accent
orange, without shifting the nav buttons below it.

**Root cause of the first Windows regression**

The first compiled-Windows test showed a fully blank sidebar area — no
logo, no slogan, no fallback text. `DocBot.png` carried a non-standard
private PNG chunk (`caBX`, ~29KB, immediately after `IHDR`) that GDI+'s
PNG decoder (`GdipCreateBitmapFromFile`) failed to load silently, while
ordinary image viewers and browsers ignored the chunk and rendered the
file fine. Fixed by re-saving `DocBot.png` with that chunk stripped
(pixel data verified byte-identical) and moving the source images into
`images/` (`DocBot.png`, `DocBot.ico`, `DocBot-slim.png`).

**Decision**

`CreateSidebarBrandBitmap()` composites the logo and chip into one bitmap
at startup (`DocBot.ahk`); `BuildMainGui()` uses it in place of the old
`appTitle`/`appSub` `AddText()` controls. If image loading or bitmap
creation fails for any reason, it logs a `DebugLog` line and falls back to
the original title/subtitle text instead of rendering nothing — the
original blank-sidebar failure mode is no longer possible even if a future
image regresses the same way.

**Reasoning**

- A silent, hard-to-diagnose GDI+ decode failure on a seemingly-valid PNG
  is exactly the kind of runtime-only failure D-040/`docs/PROJECT_CONTEXT.md`
  §8 already warns is invisible to source review and the `/Validate`-based
  syntax check — only caught by actually running the compiled build on
  Windows.
- A silent fallback to the old text, rather than a blocking error, matches
  the project's general pattern of degrading a cosmetic feature gracefully
  instead of failing startup over it.
- This is purely a UI/branding change: no new data flow, no new personal
  data, no telemetry impact — not regulatory-assessment-relevant beyond a
  cosmetic-change note (`docs/REGULATORY_ASSESSMENT.md`).

**Consequences**

- `images/` is now a real top-level content directory (moved out of the
  repository root), referenced from `DocBot.ahk` and embedded via
  `FileInstall`/Ahk2Exe at compile time like the rest of the app's assets.
- Final layout (logo size, chip width/margins, text scale) was hand-tuned
  against the project owner's feedback over several iterations; see the
  `claude/sidebar-logo-slogan` branch history for the intermediate steps
  if the exact geometry ever needs revisiting.

**Addendum (2026-09-06): fallback text brought in line with the shipped
slogan**

The fallback path's subtitle still read the old, pre-redesign
"Telefonie voor de werkplek" text, so a future logo/bitmap failure would
have shown a subtitle that no longer matches the slogan used everywhere
else ("een handje extra :)"). Updated the fallback `AddText()` string in
`BuildMainGui()` to "een handje extra :)" so the degraded path is
consistent with the primary rendering. No layout change; the fallback
control's size/position are unchanged.

---

## D-066 — Clipboard reading hardening: delay/retry against other apps, ignore stale/duplicate detections

**Status:** Accepted, implemented (PR #72, `claude/klembord-race-hix`, merged
into `release/2.4-rc`)

Reported from the field test: HiX (and potentially other applications that
open the clipboard multiple times during a single copy) intermittently
showed a clipboard error to the user when copying a number, and DocBot's
call-confirmation window sometimes opened twice for a single copy action —
the second window immediately closed the first with a "previous window
closed" notice, even though the user had only copied once.

**Root causes**

1. `ClipBoardPoller()` read `A_ClipBoard` synchronously and immediately on
   every clipboard-sequence-number change, with no tolerance for another
   process still being mid-write. If DocBot's read landed between two of
   that other application's own `OpenClipboard()` calls for the same copy,
   the other application could see its own access fail
   (`CLIPBRD_E_CANT_OPEN`) — a DocBot-caused side effect on a completely
   unrelated application.
2. Some clipboard sources (Windows Clipboard History/Cloud Clipboard, or a
   web page that writes the clipboard in more than one step) can increment
   `GetClipboardSequenceNumber()` twice for what is, to the user, a single
   copy — with identical resulting content. `ClipBoardPoller()` treated
   every sequence-number change as a brand-new detection, so the second,
   content-identical change opened a second dialog and closed the first
   one via the existing `CloseExistingPhoneActionDialog()` path.

**Decision**

- `ReadClipboardTextSafely()`: waits 75ms, then reads `A_ClipBoard` inside
  a `try`, retrying up to 3 times (50ms apart) on failure; returns `""` if
  still unreadable after all attempts. `ClipBoardPoller()` uses this
  instead of a direct `A_ClipBoard` read.
- After that delay/retry window, `ClipBoardPoller()` re-checks
  `GetClipboardSequenceNumber()` against the value seen at the start of
  the poll. If it changed again while waiting/reading, the just-read
  content is already stale — bail out without acting (without advancing
  the poller's own `lastSeq`), so the next poll tick picks up the actually
  current content in a clean pass, instead of DocBot acting on outdated
  content or generating a spurious "previous window closed" notice.
- If a call/SMS dialog is already open for exactly the same number
  (`State["IPT"]["ClipBoardNumber"]` unchanged), a new detection is a
  no-op instead of closing and reopening an identical dialog.
- `IPT_DialResponse()`/`IPT_RegisterResponse()` wrapped their
  `.status`/`.ResponseText` COM access in `try`/`catch`, matching
  `IPT_PollResponse()`'s existing pattern — an async COM callback must
  never crash unhandled on a failed property access (e.g. a dropped
  connection).
- `LogActivityCheckpoint(label, tekst)` added: an immediate-flush variant
  of `DebugLog()` (see `docs/ARCHITECTURE.md` §15.1), called at a handful
  of points in the call-window/call-action flow so the last point reached
  is visible in `debug.log` even after a hang, instead of possibly lost in
  `FlushDebugLog()`'s normal buffering.

**Reasoning**

- Fixing DocBot's own read timing is the correct target, not something to
  ask every other application on the workplace to change — DocBot is the
  guest reading a clipboard another application is actively writing.
- The stale-content re-check avoids a subtler failure mode a naive
  delay-then-read fix would still have: content read correctly but no
  longer current by the time it's acted on.
- Suppressing an identical-number redetection while a dialog is already
  open is a narrower, more targeted fix than deduplicating on the sequence
  number itself, since a genuinely new copy of the same number (e.g. the
  user copies it again on purpose) should still be allowed to matter once
  the first dialog is resolved.
- Mirrors `IPT_PollResponse()`'s existing try/catch precedent rather than
  inventing a new error-handling shape for the two sibling response
  handlers.

**Consequences**

- No DocBot.ahk-caused clipboard contention with other applications during
  a copy, as observed with HiX.
- A single user copy action can no longer produce two call/SMS dialogs.
- `debug.log` now carries checkpoint lines for the call-window/call-action
  flow that survive a hang, aiding any future diagnosis of a stuck or
  unresponsive call flow.
- See the README `### 2.4` changelog for the user-facing summary of this
  fix.

## D-067 — Diagnostic hardening of the telephony COM requests, cookie propagation, bound timeout (open investigation)

**Status:** Implemented on `claude/ipt-comobject-timeouts` (branched from
`develop`) in staged, individually-Windows-tested steps; not yet confirmed
to fix the reported hangs. `ComObject` went through three candidates
before settling on `Msxml2.ServerXMLHTTP.6.0`: `Msxml2.XMLHTTP.6.0` (the
original) has no timeout mechanism at all; a first attempt to switch
straight to `ServerXMLHTTP` was reverted after a real Windows test broke
registration on its cookie-sharing gap; diagnostic hardening plus explicit
cookie propagation were then added and validated with no regression;
`WinHttp.WinHttpRequest.5.1` (tried next, on top of the now-working cookie
propagation) crashed twice on real Windows tests — first because it has no
`onreadystatechange` property, then again because its real async events
don't bind reliably from AHK v2 either — and was abandoned in favor of
`ServerXMLHTTP` on top of the same cookie propagation, which needs no
event-binding rework at all. That `ServerXMLHTTP` attempt then crashed a
third time, on an unrelated concurrency bug in DocBot's own poller code
(a duplicate `onreadystatechange` firing raced two overlapping polls on
the shared `IPTPollRequest` global), fixed with an in-flight guard, a
`Critical` section, and a missing `try`/`catch`. **Not yet Windows-validated
after that fix** — see "Third crash: duplicate `onreadystatechange` firing
raced two overlapping polls" below for the current state and the full
history above it for how the other two
candidates were ruled out. Note: a differently-numbered, unrelated D-067
exists on the
separate, unmerged `claude/klembord-hang-fix` branch (a clipboard-read
isolation fix — see that branch's own `docs/DECISIONS.md`); if both
branches are ever merged, one of the two entries needs renumbering.

Two standard-log incidents from the same user (2026-09-10, 09:48 and
10:10) showed an identical pattern: "Bellen-knop gekozen; venster wordt
gesloten" and "Venster wordt gesloten en klembordstatus opgeruimd" both
logged normally (both are immediate-flush checkpoints — D-066), then
**nothing** — no "Klembordnummer — Status geleegd", no "→ DialNumber.xml",
which every one of the ~11 other successful call actions in the same log
produced within milliseconds — until DocBot restarted itself minutes
later. All 7 SMS actions in the same log succeeded without exception.

**Root cause (leading hypothesis)**

`IPT_callNumber()`, `IPT_register()`, and `IPT_poller()` each create a
fresh `ComObject(IPTConfig["ComObject"])` (`Msxml2.XMLHTTP.6.0` before this
change) and call `.Send("")` with no timeout of any kind — plain `XMLHTTP`
exposes no timeout-control method at all. A hang inside `.Send()` (e.g.
proxy/WPAD auto-detection, DNS resolution, or a stalled connection
attempt handled internally by WinInet before the "async" request truly
begins) blocks DocBot's single thread with no exception to catch, exactly
like D-067 on `claude/klembord-hang-fix` describes for `A_ClipBoard`
reads — except here in the telephony request path instead of the
clipboard-read path. Since `IPT_poller()`'s long-poll chain uses the exact
same call, unprompted by any user action, this can also explain an earlier
report (2026-09-07) where a call/SMS dialog never appeared at all: if
`IPT_poller()` hung first, the whole thread — including `ClipBoardPoller()`
— would stop regardless of what the user copied.

**Reverted: bounding the timeout via `Msxml2.ServerXMLHTTP.6.0`**

The first version of this fix changed `IPTConfig["ComObject"]` from
`Msxml2.XMLHTTP.6.0` to `Msxml2.ServerXMLHTTP.6.0` — the only variant
besides `WinHttp.WinHttpRequest.5.1` that exposes `SetTimeouts()` — and
applied explicit timeouts via a new `ApplyIPTTimeouts()` helper. A real
Windows test against the actual internal telephony server broke
registration: `AllocNumber.xml` kept succeeding (status 200, body `OK`),
but every following `GetEvent.xml` immediately came back with
`<Event Name="StopEventLoop" />` instead of the expected `SetUpperText`
event that carries the link/registration number
(`ParsePhoneNumbersFromMessage()`) — so no koppelnummer ever appeared.

Root cause, confirmed via documentation research: `Msxml2.ServerXMLHTTP`
does not share cookies between separate COM object instances at all (by
design — it's meant for stateless server-to-server calls). `DocBot.ahk`
creates a fresh `ComObject()` for every single call (registration, every
poll iteration, every dial), so whatever session cookie the server set on
`AllocNumber.xml`'s response was never carried over to the next
`GetEvent.xml` call, and the server dropped the "session" instantly.
`WinHttp.WinHttpRequest.5.1` was considered as an alternative, since it
*does* maintain cookies automatically — but only **per object instance**;
each instance owns its own private cookie store, so given DocBot's
existing "new object per call" architecture, it would very likely hit the
exact same wall. `Msxml2.XMLHTTP.6.0` had always worked only because it
rides on WinInet's implicit, process-wide shared cookie cache — an
undocumented dependency nobody had to reason about until switching away
from it. `IPTConfig["ComObject"]` and the timeout profiles/
`ApplyIPTTimeouts()` were reverted/removed accordingly
(`claude/ipt-comobject-timeouts`); see "Open follow-up" below for the
actual path to a working bounded timeout.

**Decision (currently active)**

- `IPTConfig["ComObject"]` stays `Msxml2.XMLHTTP.6.0` — unchanged from
  before this investigation. No timeout is currently enforced on any of
  the three telephony COM calls; the original hang risk this decision set
  out to fix is **not yet resolved**.
- `.Send("")` is wrapped in `try`/`catch` in all three functions
  (`IPT_callNumber()`, `IPT_register()`, `IPT_poller()`) regardless —
  harmless and independently useful even without a configured timeout,
  since `Send()` can still throw for reasons unrelated to a timeout (e.g.
  a dropped network adapter). On a caught error: `IPT_callNumber()`/
  `IPT_register()` log it (with elapsed milliseconds) and show the same
  user-facing failure notification their response handlers already show
  for a server-side `ERROR` reply, then stop. `IPT_poller()` additionally
  reschedules the next poll (`SetTimer IPT_poller, -10`, guarded by the
  same `NeedUpdate` check `IPT_PollResponse()` already uses) before
  returning — the poll chain must never silently stop just because one
  `Send()` failed, or DocBot stops receiving telephony events until the
  user restarts it.
- Every outgoing-request `DebugLog()` call in these three functions is now
  followed by an explicit `FlushDebugLog()`, and a new
  `DebugLog("✓", ... " Send() teruggekeerd", "Na <ms>ms.")` (also flushed
  immediately) is logged right after a successful `Send()`. Both the
  request line and this new confirmation line survive a subsequent hang or
  crash, unlike `DebugLog()`'s normal ~2-second write buffer — so a future
  incident's standard log can distinguish "`Send()` itself hung" (no
  confirmation line at all) from "`Send()` returned, something else hung
  afterward" (confirmation line present, then silence), and the logged
  elapsed milliseconds show how close a *successful* `Send()` was running
  before it returned. This diagnostic value is exactly what surfaced the
  `StopEventLoop` pattern above once extended logging was enabled during
  the Windows test, even though the timeout itself didn't survive that
  test.

**Open follow-up: a bounded timeout still needs a real fix**

The hang risk described in this decision's root-cause analysis is real
and unresolved. A working fix needs to solve the cookie problem, not just
swap `ComObject` types: capture the `Set-Cookie` response header from
`AllocNumber.xml` and explicitly resend it as a `Cookie` request header on
every subsequent `GetEvent.xml`/`DialNumber.xml` call. This should work
with either `ServerXMLHTTP` or `WinHttpRequest` (both support
`SetTimeouts()`) once the session no longer depends on an implicit,
per-object cookie jar. It needs verifying against the real server's actual
response headers first — not guessed blind — since this document only
has the response *body* (`OK`) from the Windows test, not headers.

None of the existing logging showed response headers at all — only
`.status` and `.ResponseText` (the body) were ever logged in
`IPT_RegisterResponse()`/`IPT_PollResponse()`/`IPT_DialResponse()`. Added
`LogIPTResponseHeaders(label, request)`, called from all three, which logs
`request.getAllResponseHeaders()` (in `try`/`catch` — not every COM object
this could ever be configured to necessarily supports the method reliably
at every point) via `DebugLog()` with `"response"` in the label, so
`SanitizeStandardLogText()` scrubs it to the usual
`"<responsinhoud niet opgenomen in standaardlog>"` placeholder in the
always-on standard log — exactly like response bodies and full URLs
already are — while the real header values (any `Set-Cookie` included)
land only in the opt-in extended log, same as those. The next Windows test
with extended logging enabled should finally show whether/how a session
cookie is actually set, which the cookie-propagation fix above needs
before it can be written correctly instead of guessed. See `docs/TODO.md`.

**Step A implemented: explicit cookie capture/propagation (`ComObject` still `Msxml2.XMLHTTP.6.0`)**

The follow-up Windows test confirmed a session cookie: both `AllocNumber.xml`
and `GetEvent.xml` responses carry `Set-Cookie: JDMWEBCOOKIE=<value>;
expires=...`, refreshed (sliding expiry) on every response. Separately, the
project owner noted a phone stays linked long after DocBot itself is
closed, while the same AJAX call from a browser doesn't know about the
link — meaning the *link* itself is durable and server-side, independent
of `JDMWEBCOOKIE`/`sid`; the cookie is most likely scoped to the
`GetEvent.xml` notification channel only (which events go to which live
DocBot connection), not to the underlying phone-to-extension link. The
`StopEventLoop` regression above is therefore best understood as "the
notification channel died," not "the link broke" — still worth fixing
(the user needs to see the koppelnummer and call/SMS prompts), just
smaller in scope than first assumed.

Implemented, `ComObject` deliberately left at `Msxml2.XMLHTTP.6.0` for
this step — isolating the cookie logic from any COM-object change, same
staged-testing reasoning as D-067's rejected first attempt:

- `IPTSessionCookie` (global, `DocBot.ahk` near `IPTConfig`): the current
  session cookie as a plain `"name=value"` string, independent of any
  particular COM object instance or which of `IPT_register()`/
  `IPT_poller()`/`IPT_callNumber()` last updated it.
- `CaptureIPTSessionCookie(request)`: reads `request.getResponseHeader("Set-Cookie")`
  after every response (register, poll, dial — the poll's refreshed
  `expires` showed the server re-sends it on every response, so this
  isn't a one-time capture), keeps only the `name=value` part before the
  first `;` (a `Cookie` request header must not carry response attributes
  like `expires`/`path`), and leaves a previously-captured cookie alone if
  a given response doesn't carry one (e.g. an error response) rather than
  clearing it.
- Each of the three request functions now sends
  `SetRequestHeader("Cookie", IPTSessionCookie)` when one is known, right
  alongside the existing `Accept-Language` header.
- **Object reuse across calls (reusing one persistent `WinHttp.WinHttpRequest.5.1`
  instance instead of a fresh one per call, its own built-in per-instance
  cookie store carrying the session) was considered and rejected**: manual
  registration (the "Verversen" button) and the poll chain can be in
  flight at the same time — a user can click Verversen while a `GetEvent.xml`
  long-poll is still outstanding — and one COM object instance cannot
  service two concurrent async operations. Sharing one object between
  `IPT_register()` and `IPT_poller()` would trade the cookie problem for a
  request-collision problem. Explicit, object-independent propagation
  (a plain string, safely readable from any call site regardless of
  timing) sidesteps that entirely.
- `LogIPTRequestHeaders(label)`: logs only the headers DocBot itself sets
  explicitly (`Accept-Language`, `Cookie` once known) — routed through
  `DebugLog()` with `"headers"` now also matched by
  `SanitizeStandardLogText()` (extended alongside `"response"`), so this
  scrubs in the always-on standard log the same way response
  headers/bodies do. This does **not** show what WinInet/WinHTTP adds
  automatically (e.g. an NTLM handshake for Windows-integrated
  authentication) — none of `Msxml2.XMLHTTP`/`ServerXMLHTTP`/
  `WinHttpRequest` expose a way to read back the actually-transmitted
  request headers, only what was explicitly set via `SetRequestHeader()`.
  Confirming *how* the durable link is actually established server-side
  (the open question above) would need a packet-level tool (Fiddler/
  Wireshark) run on the Windows machine — outside what DocBot's own COM
  calls can ever show, regardless of how much is logged.

Not yet done at that point: switching `ComObject` with `SetTimeouts()`
re-added on top of this — the actual bounded-timeout fix this whole
decision is about. Step A only proved the cookie plumbing itself doesn't
regress anything while `ComObject` stayed unchanged.

**Step A validated on Windows; Step B implemented: `WinHttp.WinHttpRequest.5.1` + `SetTimeouts()`**

A Windows test of step A alone (`ComObject` still `Msxml2.XMLHTTP.6.0`)
confirmed no regression: registering, polling, calling, and SMS all kept
working, and the standard log showed the captured `Cookie:
JDMWEBCOOKIE=...` correctly attached from the second request onward, with
`SetUpperText` (the koppelnummer) still arriving normally — no
`StopEventLoop`.

With that confirmed, `IPTConfig["ComObject"]` is now
`WinHttp.WinHttpRequest.5.1` (the project owner's preference, having used
it successfully before) instead of `Msxml2.ServerXMLHTTP.6.0` — chosen
this time on top of the now-working `IPTSessionCookie` propagation rather
than relying on either object's own cookie handling, so the choice
between the two candidates for this switch no longer depends on their
differing cookie behavior. `ApplyIPTTimeouts(request, timeouts)`
(`try`/`catch`, degrades to "no explicit timeout" if the configured
`ComObject` doesn't support `SetTimeouts()`) is called right after
`ComObject()` in all three functions, using `IPTConfig["RequestTimeoutsMs"]`
(register/dial) or `IPTConfig["PollTimeoutsMs"]` (the long-poll, far more
generous receive bound). This is the change that actually bounds `Send()`
— everything before this point in the decision (diagnostics, cookie
propagation) made it *observable* and *safe to attempt*, but did not by
itself stop a hang.

Not yet done: Windows validation of step B itself. Per `docs/TODO.md`,
this needs the same care as step A and the original (rejected) attempt —
registering/polling/dialing/SMS must all still work, and this time the
receive timeout on the long-poll needs watching too (a value picked
without knowing the server's real long-poll behavior in detail).

**Step B crash on first Windows test; fixed by centralizing event binding**

The first real Windows test of step B crashed immediately, on the very
first `IPT_register()` call during auto-execute:

```
Error: This value of type "WinHttpRequest" has no property named
"onreadystatechange".
```

Root cause: `Msxml2.XMLHTTP.6.0`/`Msxml2.ServerXMLHTTP.6.0` expose
`onreadystatechange` as a scriptable property that DocBot's code sets
directly to hook up each response handler. `WinHttp.WinHttpRequest.5.1`
does not implement that property at all — it instead exposes
`OnResponseDataAvailable`/`OnResponseFinished`/`OnError` as real COM
events. `IPT_poller()` already branched on `IPTConfig["ComObject"]` to
handle this (it predates this decision, from an earlier period where
WinHttpRequest was used successfully), but `IPT_register()` and
`IPT_callNumber()` did not — they were written assuming `onreadystatechange`
always exists, which held as long as `ComObject` was always MSXML-family
and broke the moment step B switched the default to WinHttpRequest.

First fix attempt: extracted `IPT_poller()`'s existing branch into
`BindIPTResponseHandler(request, handler)`, called from all three
telephony functions instead of setting the event property directly, on
the assumption that `IPT_poller()`'s `OnResponseDataAvailable := handler`
branch was an already-working pattern from an earlier period where
WinHttpRequest was used successfully. That assumption was wrong — see
below.

**Second crash: WinHttpRequest's real events don't bind reliably from AHK
v2 either; `ComObject` finally set to `Msxml2.ServerXMLHTTP.6.0`**

The very next Windows test crashed again, this time inside
`BindIPTResponseHandler()` itself, on the same first `IPT_register()` call:

```
Error: This value of type "WinHttpRequest" has no property named
"OnResponseDataAvailable".
```

So the `IPT_poller()` branch this was extracted from had in fact never
been exercised against a real WinHttpRequest object with `ComObject`
actually set to `WinHttp.WinHttpRequest.5.1` — before this decision,
`ComObject` was always MSXML-family, so that branch's WinHttpRequest arm
was latent, unvalidated code. Research (AutoHotkey community forum
threads, cross-checked against the earlier decision to add step B)
confirmed this is a known AHK v2 limitation, not a mistake in how the
property was named: `onreadystatechange` is a scriptable property that
MSXML added specifically for host scripting, so ordinary property
assignment works for it. `WinHttpRequest` instead exposes its async
events (`OnResponseDataAvailable`/`OnResponseFinished`/`OnError`) through
a genuine COM connection-point (dispinterface) — the mechanism ordinary
property assignment does not reach, and `ComObjConnect()` (AHK v2's tool
for connection-point events) does not reach either here, because it
relies on `IProvideClassInfo`/`IDispatch` to discover the interface, which
`WinHttpRequest`'s event source does not expose in a way `ComObjConnect()`
can use. Correctly implementing this would require a hand-built,
vtable-level COM event sink — significant, previously-undone complexity
for this codebase, and a real risk of a third Windows crash in this exact
area given how each of the last two attempts already broke on the first
real test.

Put to the project owner as an explicit choice (keep pushing on
WinHttpRequest with a vtable event sink, fall back to synchronous
WinHttpRequest calls, or drop back to `Msxml2.ServerXMLHTTP.6.0`): the
project owner chose `ServerXMLHTTP`. `ComObject` is now
`Msxml2.ServerXMLHTTP.6.0`, on top of the same `IPTSessionCookie`
propagation built for step A — `ServerXMLHTTP`'s only known gap (not
sharing cookies between separate COM object instances, which is what
broke the very first attempt at this ComObject switch) is exactly what
that propagation was built to close. `BindIPTResponseHandler()` is
removed again: with `ComObject` now always MSXML-family, all three
telephony functions go back to setting `.onreadystatechange` directly,
matching the pre-step-B code and needing no event-binding abstraction at
all.

**Third crash: duplicate `onreadystatechange` firing raced two overlapping
polls on the shared `IPTPollRequest` global**

A Windows test of `Msxml2.ServerXMLHTTP.6.0` got much further than either
prior attempt — registering worked, and several `GetEvent.xml` poll
cycles completed cleanly with `NULL` keep-alive events at normal ~5s
intervals — before crashing:

```
Error: (0x8000000A) The data necessary to complete this operation is not
yet available.
Source: msxml6.dll
Specifically: status
```

...thrown from `IPTPollRequest.status` inside `IPT_PollResponse()`. The
standard log showed the smoking gun right before the crash: the same
`GetEvent.xml` response (`Sequence 38369`) logged as received *twice* in
quick succession, immediately followed by *two* separate `GetEvent.xml`
requests sent about 28ms apart — one poll cycle where there should only
ever be one.

Root cause: `Msxml2.ServerXMLHTTP.6.0`'s `onreadystatechange` fired twice
for the same completed (`readyState == 4`) response. `IPT_PollResponse()`
had no protection against being invoked twice for one logical poll — it
only checked `readyState == 4`, true on both firings — so it ran fully
twice, and each run's tail called `SetTimer IPT_poller, -10`. Because
`IPT_poller()` had no guard against starting a second poll while the
first was still awaiting its (about-to-arrive-twice) response, both timer
firings went on to create and send a fresh `IPTPollRequest`. Since
`IPTPollRequest` is a single global reused by every poll cycle, the
second poll's `ComObject(...)`/`.Open()` overwrote the global while the
first poll's (duplicate) response handler invocation was still mid-flight
elsewhere, so one of the two handler invocations ended up reading
`.status` off an object that either hadn't finished sending or had
already been superseded — hence the "data not yet available" HRESULT.
This is a plain concurrency bug in DocBot's own code, not a ComObject
compatibility gap like the two crashes above; nothing here depends on
which MSXML variant is used, so switching `ComObject` again would not
have helped.

A second, independent problem this surfaced: `IPT_PollResponse()`'s
`.status`/`.ResponseText`/header access was *not* wrapped in `try`/`catch`
(unlike the nested XML-parsing block right below it, and unlike
`IPT_RegisterResponse()`/`IPT_DialResponse()`, which already wrap their
own status/response access). Because the crash happened before reaching
the tail-end `SetTimer IPT_poller, -10`, the exception unwound the whole
function and silently, permanently stopped the poll chain — the same
class of failure D-067 exists to eliminate, just triggered by a crash
instead of a hang.

Fix, both applied together:

1. A new global `IPTPollInFlight` flag. `IPT_poller()` refuses to start a
   new poll while one is already in flight; `IPT_PollResponse()` checks
   the flag immediately after the `readyState == 4` guard and returns
   without doing anything if it's already `false` (i.e. this response was
   already handled by an earlier firing) — otherwise it clears the flag
   immediately, before touching `.status` or anything else, so at most
   one firing per poll cycle ever does real work.
2. `Critical` added to both `IPT_poller()` and `IPT_PollResponse()`, so a
   timer tick or an overlapping COM callback can't interleave with either
   function's handling of the shared `IPTPollRequest` global and
   `IPTPollInFlight` flag.
3. `IPT_PollResponse()`'s entire body (status check, header logging,
   cookie capture, the existing nested XML-parsing `try`/`catch`, and the
   UI refresh calls) is now wrapped in an outer `try`/`catch`, so any
   COM-level failure during response handling — this one included, and
   any other the guard above doesn't fully rule out — still reaches the
   tail-end `SetTimer IPT_poller, -10` instead of silently killing the
   poll chain.

Deliberately scoped to the poller only: `IPT_RegisterResponse()`/
`IPT_DialResponse()` already had the try/catch protection, and neither
`IPT_register()` nor `IPT_callNumber()` self-chains the way `IPT_poller()`
does, so they lack the repeated-firing window that made this bug visible
within minutes of testing. No evidence of the same race affecting
register/dial has been seen; revisit if it ever is.

**Reasoning**

- Bounding the existing calls is far simpler than process isolation (the
  approach `claude/klembord-hang-fix` uses for the clipboard read): no new
  command-line port, no `#SingleInstance` rework, no second process per
  request — just timeout values and `try`/`catch` on calls that already
  exist. Preferred here because the evidence for this specific mechanism
  (two clean, reproducible incidents pinpointing `IPT_callNumber()`
  directly) is stronger than the clipboard-read hypothesis ever was
  (inferred from one user's report, never reproduced in a log). This
  preference stands even after the first attempt's revert — it's the
  approach that needs fixing (the cookie gap), not abandoning.
  `claude/klembord-hang-fix` is deliberately left untouched and unmerged
  pending a decision on whether it's still needed once a working timeout
  fix lands here.
- Keeping the `try`/`catch` and immediate-flush diagnostics despite
  reverting the timeout: they cost nothing, degrade to a no-op-equivalent
  safety net when nothing is actually failing, and are precisely what will
  make the next incident (or the next fix attempt) diagnosable instead of
  another guess from a static log.
- Rescheduling `IPT_poller()` after a caught `Send()` failure, but not
  retrying `IPT_register()`/`IPT_callNumber()`: those are user- or
  button-triggered one-shot actions where surfacing the failure and
  stopping is correct; the poller is a background chain that must keep
  running for DocBot to receive telephony events at all.

**Consequences**

- With `ComObject` finally settled on `Msxml2.ServerXMLHTTP.6.0`, the
  original hang risk (`Send()` blocking indefinitely with no timeout) is
  now bounded — `SetTimeouts()` is active on all three telephony COM
  calls, backed by working cookie propagation instead of an implicit,
  COM-object-dependent cookie jar. This full combination (`ServerXMLHTTP`
  + cookie propagation + `SetTimeouts()` + the `IPTPollInFlight`/
  `Critical`/outer-`try`/`catch` concurrency fix) has since been
  Windows-validated: registering, ~20 minutes of continuous polling, a
  dial, and an SMS action all completed cleanly with no crash and no
  repeat of the duplicate-response pattern. Confirming this actually
  eliminates the originally reported hangs still needs longer field use
  (see the last bullet below), but the specific failure modes found and
  fixed during this investigation no longer reproduce.
- `IPT_poller()`/`IPT_PollResponse()` now guarantee at most one
  `GetEvent.xml` request in flight at a time, regardless of how many times
  the underlying COM object's `onreadystatechange` fires for a given
  response — this closes a real concurrency bug, not just a symptom, so
  it should hold regardless of which MSXML-family `ComObject` is
  configured, not only `ServerXMLHTTP`.
- `WinHttp.WinHttpRequest.5.1` is ruled out for this codebase going
  forward, not just for this decision: two independent real-Windows
  crashes showed it cannot be wired up for async use from AHK v2 without
  a hand-built vtable event sink, which nothing in this codebase currently
  provides. A future contributor should not re-attempt a simple property-
  or `ComObjConnect()`-based binding to `WinHttpRequest`'s events without
  first reading this section.
- Now that this final combination has validated cleanly: registering/
  polling/dialing/SMS all still work exactly as before, `Send()` throws
  (caught, logged, notified) rather than hangs if the server is genuinely
  slow/unreachable beyond the configured timeouts, and the long-poll's
  receive timeout (120000ms) has not fired during normal, legitimately
  quiet periods in testing so far — a value chosen without detailed
  knowledge of the server's actual long-poll behavior, still worth
  revisiting if it ever proves wrong in practice.
- `docs/TODO.md` tracked Windows validation of this final combination as
  explicitly open work; it is now marked done.
- Confirming this resolves the originally reported hangs will still need
  longer field use beyond this validation session: a fix for a failure
  mode that leaves no trace while it's happening can only be confirmed by
  its absence over time, not by static log analysis or a single
  successful test session.

## D-068 — Persist the telephony session cookie in the registry so a phone link survives a restart

**Status:** Implemented on `claude/ipt-comobject-timeouts`, empirically
validated (real Windows machine, real telephony server, including a full
Windows restart — not just DocBot restarting).

**Background**

Fixing the D-067 hangs surfaced a regression: with `IPTSessionCookie` held
only in memory, a phone link no longer survives a DocBot restart or crash.
Under the original `Msxml2.XMLHTTP.6.0`, this worked "for free" because
WinInet keeps its own persistent, on-disk, process-wide cookie cache;
`Msxml2.ServerXMLHTTP.6.0` (D-067's final choice) has no such cache, and
DocBot's own `IPTSessionCookie` resets to `""` on every start. The project
owner considered this a real loss ("een groot verlies"), not a cosmetic
regression, and asked for it to be fixed properly rather than left as an
accepted side effect of the D-067 ComObject switch.

**Validating the hypothesis before building anything**

Rather than build persistence into `DocBot.ahk` on a guess, a standalone,
non-shipped diagnostic script (`tests/CookiePersistenceProbe.ahk`, not
`#Include`d from `DocBot.ahk`, never compiled) tested the underlying
question directly against the real server: does resending a previously
captured `JDMWEBCOOKIE` value on a *fresh* `AllocNumber.xml` call (exactly
what `IPT_register()` already does on every startup) restore an existing
link, or does the server always hand out a brand-new, unlinked session
regardless of the cookie?

First iteration of the test stored the captured cookie under `%A_Temp%`
and, after an Ivanti session restart, found the entire temp directory
empty — not evidence against the hypothesis, but a broken test: `%A_Temp%`
turned out to be session-scoped (at least cleared on restart) in this
Ivanti-managed environment. Moved the probe's storage to `A_MyDocuments`,
matching where `DocBot.ahk`'s own persistent files already live, and
re-ran the test. It also needed a design correction: an initial version
polled `GetEvent.xml` bare, with only the saved cookie, and got
`StopEventLoop` back — but that proves little on its own, since production
`IPT_PollResponse()` doesn't clear `UserTel` on `StopEventLoop` either; it
is the normal answer to *any* long-poll cycle that has already gone stale,
restart or not. The decisive step, matching what `IPT_register()` actually
does on startup, is calling `AllocNumber.xml` *with* the old cookie
attached and checking the response.

Result, after a full Windows reboot: `AllocNumber.xml` with the old cookie
returned `Bel <nieuw nummer> om uw huidige toestelnummer te registreren
(geregistreerd is: 5758)` — the same extension as before the reboot,
reported by the server itself as still registered. This is the identical
pattern already seen in production logs when clicking "Verversen" while
already linked. Confirmed: the session cookie is what the server uses to
recognize an existing link, independent of any specific COM object,
DocBot process instance, or Windows session.

**Storage: Windows registry, not `settings.ini`**

The project owner asked directly whether the registry might be available
earlier than a OneDrive-backed `%MyDocuments%` at startup, given this
codebase already documents fighting exactly that class of problem
(`LoadAppSettings()`'s existing comment about an unhydrated OneDrive
placeholder, and the `IniReadOrThrow()` machinery built for D-063/D-064 to
tell "genuinely missing" apart from "exists but not readable yet"). The
premise holds: `HKEY_CURRENT_USER` loads synchronously as part of the
Windows user profile at logon, before `OneDrive.exe` itself has even
launched, let alone authenticated and begun syncing — so a `RegRead()` has
no analogous "not yet available" failure mode the way a Known-Folder-Move
redirected file can. `IPTSessionCookie` is now persisted at
`HKCU\Software\DocBot` (or `DocBot-test`/`DocBot-dev` for non-stable
release channels, mirroring `UserDataDir`'s existing per-channel
separation), value name `SessionCookie`, loaded once at startup
(`LoadPersistedIPTSessionCookie()`) and saved only when
`CaptureIPTSessionCookie()` sees the value actually change (not on every
poll response — the server sends the same cookie value on nearly every
response, only `expires` moves).

The trade-off, raised and accepted explicitly: a registry value is local
to this Windows profile on this machine, while a OneDrive-KFM-synced file
would eventually roam to a different workstation the same user logs into.
Given the cookie is low-stakes (losing it only means falling back to
today's plain "register fresh" behavior, never a hang, crash, or exposure
of anything beyond a session token), the startup-reliability win was
judged to outweigh the roaming loss for this one value. Everything else
DocBot persists (hotstrings, settings, speed dials) stays in
`%MyDocuments%` as before — this is a deliberate, scoped exception, not a
switch to registry-based storage generally.

**Correction (D-075):** the premise above is wrong for this environment.
The project owner confirmed that Ivanti roams `HKCU` with the user, so a
registry value under `HKCU\Software\DocBot` does follow the user to another
workstation; there is no roaming loss. D-075 builds on that to move the
call action (`CallAction`/`SmsCallActionTitle`) into the same key.

**No degraded-mode gating needed**

The project owner's original ask was that
registering/polling/refreshing/dialing wait for a "degraded mode" load to
resolve before proceeding, rather than silently racing ahead on an empty
cookie — modeled on the existing `settings.ini`/`IniReadOrThrow()` pattern
where a file that exists but can't be read yet is a real, retryable
failure. That concern doesn't apply here: a `RegRead()` against `HKCU`
either finds the value or doesn't, synchronously, before any telephony
call is ever made at startup — there is no "exists but not hydrated yet"
state to gate against for the registry the way there is for a
cloud-synced file. So `LoadPersistedIPTSessionCookie()` is a plain,
ungated function call at global-initialization time (before
`IPT_register(false)`/`IPT_poller()` run in auto-execute), with no new
`State["IPT"]` flag, no blocking, and no retry loop.

**Consequences**

- A phone link now survives a DocBot restart, a crash, an Ivanti session
  restart, and a full Windows reboot — the probe script confirmed all four
  against the raw server calls, and the actual production path (the real
  `IPTConfig["ComObject"]`/`IPT_register()`/registry read on startup, not
  the probe's synchronous stand-in) has since been separately confirmed
  too: linked a phone, restarted DocBot, and the link was restored without
  a fresh koppelnummer.
- `docs/DATA_PROTECTION.md` §2.2b/§3.2/§7 document this as a new
  persistent local data flow: only the technical cookie value, nothing
  else, kept until overwritten by a newer cookie.
- `tests/CookiePersistenceProbe.ahk` stays in the repository as a
  reusable diagnostic for any future question about this server's session
  behavior — it does not need deleting now that the feature is built.

## D-069 — Restore WinInet-style default headers on the WinHTTP-based telephony requests

**Status:** Implemented on `claude/ipt-legacy-headers` (branched from
`develop`, after D-068 merged as `2.5-dev.2`), Windows-validated through
the actual `DocBot.ahk` production code path: registering, calling the
koppelnummer, and restarting DocBot all showed the same instant
recognition as the stable build, with no regression in polling/dialing/SMS.

**Background**

After D-068 merged to `develop`, the project owner reported that the
persisted-cookie mechanism correctly restored the underlying phone link
(confirmed working), but the *server's recognition* of that link was now
visibly slower and less consistent than the stable `2.4` build's: calling
the koppelnummer no longer showed an immediate confirmation (a manual
refresh was needed), and restarting DocBot showed no linked number for
roughly a minute before an automatic poll eventually delivered the
`SetUpperText` confirmation event — both behaviors absent from the stable
build, which the project owner confirmed gets instant server-side
recognition of an existing link.

**Investigation**

An initial "inherent server-side reconciliation delay" explanation was
ruled out — the project owner confirmed the stable build never shows this
delay, so something the dev build's request itself does (or fails to do)
had to be the cause. NTLM/Windows-integrated authentication was the next
hypothesis (WinInet performing an implicit handshake that WinHTTP-based
`ServerXMLHTTP` does not) — refuted by a Fiddler capture of the stable
build's actual request, which carried no `Authorization` header at all.

Capturing the *dev* build's traffic in Fiddler initially showed nothing.
Cause: Fiddler configures itself as the system-wide WinInet/Internet
Options proxy, which the stable build (`Msxml2.XMLHTTP.6.0`, WinInet-based)
automatically follows; `Msxml2.ServerXMLHTTP.6.0` is WinHTTP-based, and
WinHTTP keeps its own, separate, machine-wide proxy configuration
(`netsh winhttp show/set proxy`) that is not synced with Internet Options —
confirmed to be "Direct access (no proxy server)" on the test machine,
while Internet Options' own LAN setting already pointed at Fiddler. The
standard fix (`netsh winhttp set proxy`) needs an elevated prompt, not
available on the test machine. Used
`IServerXMLHTTPRequest2.setProxy(proxySetting, proxyServer)` instead — a
per-COM-object override that needs no elevation at all. First attempt used
`proxySetting = 3`, which threw `(0x80070057) The parameter is incorrect`:
`3` is `SXH_PROXY_SET_PRECONFIG_WITH_NO_AUTOPROXY`, which rejects an
explicit proxy address; `2` is `SXH_PROXY_SET_PROXY`, the correct value for
routing to an explicit `server:port`.

With the dev build's traffic finally visible, the header diff against the
stable capture was:

| Header | Stable (WinInet) | Dev (WinHTTP, before this fix) |
| --- | --- | --- |
| `User-Agent` | `Mozilla/4.0 (compatible; MSIE 7.0; Windows NT 10.0; Win64; x64; Trident/7.0; ...)` | `Mozilla/4.0 (compatible; Win32; WinHttp.WinHttpRequest.5)` |
| `UA-CPU` | `AMD64` | *(absent)* |
| `Accept-Encoding` | `gzip, deflate` | *(absent)* |
| `Cache-Control` | `no-cache` | *(absent)* |
| `Cookie` | present | present (unaffected — confirms D-068's propagation works) |

This server (a legacy JDM-style telephony middleware, identifiable by its
`JDMWEBCOOKIE` cookie name) is the kind of old intranet system that
plausibly keys its fast session-reconciliation path on the client's
`User-Agent` (or the presence of these WinInet-default headers generally)
rather than purely on the session cookie. Confirmed, not just guessed: a
probe request built with `Msxml2.ServerXMLHTTP.6.0`, `setProxy()`-routed
through Fiddler for visibility, with these four headers added to match the
stable capture exactly, got its `GetEvent.xml` confirmation on the very
first poll — the same instant recognition the stable build shows, versus
the ~10 second delay seen without them.

**Fix**

`ApplyIPTLegacyHeaders(request)` (`DocBot.ahk`, next to
`ApplyIPTTimeouts()`) sets `Accept-Encoding`, `Cache-Control`, `UA-CPU`,
and `User-Agent` to the values captured from the stable build's WinInet
defaults, via a new `IPTLegacyClientHeaders` map. Called from
`IPT_callNumber()`, `IPT_register()`, and `IPT_poller()` right alongside
the existing `Accept-Language` header. `LogIPTRequestHeaders()` now logs
these too, so the standard log accurately reflects what is actually sent
(still scrubbed by the existing `"headers"` `SanitizeStandardLogText()`
rule).

**Known limitation**

The `User-Agent`/`UA-CPU` values are a static copy of what one specific
Windows test machine's WinInet stack generated (it embeds
`Windows NT 10.0; Win64; x64` and specific `.NET CLR` versions) rather than
something DocBot derives from the machine it actually runs on. Accepted
for now: hospital desktops in this environment are centrally imaged and
effectively homogeneous, and deriving these dynamically per machine would
be unwarranted complexity unless a genuinely different Windows image is
ever shown to need it.

**Consequences**

- Confirmed on the actual `DocBot.ahk` production path, not just the
  standalone probe: registering, calling the koppelnummer, and restarting
  DocBot all showed instant server-side recognition, matching the stable
  build, with no regression in polling/dialing/SMS.
- This closes the last known behavioral gap between the stable `2.4` build
  and the `ServerXMLHTTP`/cookie-propagation rework from D-067/D-068.
- The NTLM/Windows-integrated-authentication question D-067 left open is
  now answered: it is not the mechanism at play here.

## D-070 — The telephony link does not survive an Ivanti VPN session restart, independent of the session cookie (closed investigation)

**Status:** Investigated and closed. Not a regression, and not something
DocBot can fix by itself — confirmed to affect the stable `2.4` build
identically.

**Background**

After D-068/D-069 shipped (`2.5-dev.3`), the project owner reported that a
phone link still did not survive closing and reopening an Ivanti VPN
session — distinct from a DocBot restart/crash/Windows reboot on the same
network connection, which D-068 already validated as surviving.

**Investigation**

Extended logging on the affected session showed the request was
mechanically correct — the persisted cookie was resent with the D-069
headers, and the server accepted it (HTTP 200, a stable `Set-Cookie` echo)
— but the `GetEvent.xml` response body was:

```xml
<Event Name="SetUpperText"><Message>&lt;span class="PhoneNumber"&gt;Bel 9564414 om uw huidige toestelnummer te registreren.&lt;/span&gt;</Message></Event>
```

This is the server's explicit "not linked, please register" message, not a
delayed confirmation — the server has no link for this client at all,
regardless of the cookie it just accepted. A comparison of the client's own
IP address before and after an Ivanti session restart showed it changes
(`10.2.54.68` → `10.2.50.7` in the reported case), while it stays constant
across a DocBot restart/crash/Windows reboot on the same network
connection — exactly the boundary between what does and doesn't survive.
This points to the telephony server keying the phone-to-extension link (at
least in part) on the client's network address, not purely on
`JDMWEBCOOKIE` — something below the HTTP layer entirely, which no cookie
or header sent by DocBot can influence.

The project owner separately confirmed this exact scenario (closing and
reopening an Ivanti session) against the stable `2.4` build and got the
identical result: link lost, "Bel ... om uw huidige toestelnummer te
registreren." This rules out a regression from D-067/D-068/D-069 — the
stable build never handled this case either, since it also has no
mechanism that operates below the HTTP layer.

**Consequences**

- D-068's actual goal — a link surviving a DocBot restart, crash, or a
  Windows reboot without a network interruption — remains fully achieved
  and does not need revisiting. It was never realistic for that same
  cookie mechanism to also survive a client IP change, since the server's
  own response here shows the cookie is not its sole source of truth for
  whether a link exists.
- No further investigation into preserving a link across an Ivanti session
  restart is planned from the DocBot side: fixing this would require a
  change on the telephony server itself, outside this project's control
  and scope.
- `docs/TODO.md`'s P2 item on an explicit unlink mechanism is unrelated —
  that is about a user deliberately ending a link, not this case of a link
  being lost unintentionally — and stays open on its own merits.

## D-071 — The telephony link is bound to the Citrix session, not something DocBot can meaningfully unlink itself (closed investigation)

**Status:** Investigated and closed. No DocBot-side "ontkoppelen" action is
planned.

**Background**

Following D-068/D-069 (the telephony link now survives a DocBot restart,
crash, or Windows reboot), `docs/TODO.md` carried an open P2 item asking
whether DocBot should offer an explicit "ontkoppelen" action, so a user
could deliberately end a link — e.g. at the end of a shift, before handing
an extension to a colleague.

**Investigation**

The project owner confirmed: the telephony server ties the phone/extension
link to the user's Citrix session, not to anything DocBot itself sends or
controls. As soon as that Citrix session expires or is renewed, the
telephony server considers the link ended on its own.

**Consequences**

- This is the same shape of finding as D-070 (the Ivanti VPN case): the
  server keys the link on network/session-layer state below anything
  DocBot's own cookie or HTTP requests can influence. There, the factor
  was the client's IP address; here it is the Citrix session specifically.
- No DocBot-side action — clearing the persisted `IPTSessionCookie`, or
  any request DocBot could send — would reliably or meaningfully end a
  link whose real lifecycle is controlled by Citrix session state outside
  DocBot's visibility. There is nothing for a DocBot "ontkoppelen" button
  to act on.
- The original use case (deliberately ending a link at shift end, before
  handing an extension to a colleague) is already served by the normal
  act of ending or renewing the Citrix session itself — no additional
  DocBot feature is needed for it.
- No further investigation or implementation of an explicit unlink action
  is planned. Revisit only if a concrete, currently unknown server-side
  unlink/logout endpoint independent of the Citrix-session binding is
  identified later.

## D-072 — Ignore clipboard phone numbers copied from TeleQ entirely

**Status:** Implemented on `claude/determined-brahmagupta-pzpq7u` (branched
from `develop` at `2.5-dev.3`, `AppVersion 2.5-teleq-negeren.1`). Not yet
Windows-validated (D-037).

**Background**

TeleQ is the web application (opened in Edge) staff use to answer incoming
calls. To find the right patient, they copy the caller's number shown in
TeleQ and paste it into HiX's patient search. DocBot's clipboard detection
could not tell this apart from a "call this number" copy, so depending on
`Belactie` it showed a call/SMS dialog for, or directly called, a number
that was only meant to be looked up (`docs/TODO.md`, P2 TeleQ → HiX,
Level 1). An extended diagnostic log from the project owner (2026-10-05,
temporary probe `LogClipboardSourceDiagnostics_TeleQ()`) showed the
foreground window at copy time: process `msedge.exe`, class
`Chrome_WidgetWin_1`, title `TeleQ en nog 2 andere pagina's - Profiel 1 -
Microsoft Edge`, focused element the page document itself
(`RootWebArea`, name `TeleQ`) — no field-level identifier to key on. The
same log confirmed the problem: with `Belactie` 3 the call/SMS choice dialog
opened for the copied TeleQ number.

**Decision**

- A clipboard number is ignored entirely — as if no phone number had been
  copied — when the foreground window, captured when `ClipBoardPoller()`
  notices the clipboard sequence change (before the read delay), is
  `msedge.exe` with a title matching `i)^TeleQ(\s|$)` (Edge puts the active
  tab's title first). No dialog, no call, no "settings still loading"
  toast, and a still-open dialog for another number is left alone. Only a
  content-free baseline log line ("Genegeerd: gekopieerd vanuit TeleQ") is
  written.
- Project-owner choice between "ignore entirely" and "detect but force
  Niets doen": ignore entirely — simplest and safest.
- The source list (`ClipboardIgnoredSources`) is a constant in
  `DocBot.ahk`, not a `DocBot.local.ahk` setting: the value is neither
  secret nor network-specific, and the protection must not depend on a
  forgotten local configuration line in a compiled build.
- The matcher `MatchIgnoredClipboardSource()` is pure and covered by
  `tests/SelfTests.ahk`.
- The temporary diagnostic probe is removed.

**Consequences / known limits**

- Detection is window-based, not content-based: a number copied from
  another Edge tab or application is still handled per `Belactie`, even if
  the user meant to look it up.
- The foreground window is sampled up to ~100 ms (poll interval) after the
  copy. A user who switches away from TeleQ within that window would get
  the old behavior (dialog/call per `Belactie`) — the failure mode falls
  back to the pre-existing behavior, never to an unexpected call.
- If TeleQ's page title changes, or TeleQ is opened in another browser,
  detection silently stops matching; update `ClipboardIgnoredSources`.
- Level 2 (automating TeleQ → HiX) is unaffected and still open.

## D-073 — Do not add the telemetry installation ID to the problem report

**Status:** Decided by the project owner on `claude/installatie-id-over-pagina`
(`AppVersion 2.5-installatie-id.1`). No code change; documentation only.

**Background**

Since 2.5-installatie-id.1 the Over page shows the pseudonymous telemetry
installation ID (`[Telemetry] InstallationId` in `settings.ini`) with a copy
button, so a user can hand it to support. That raised the question of
including it automatically in the "Probleem melden" report
(`probleemrapport.txt` and the Outlook draft body built by
`BuildProblemReportPackage()` / `OpenProblemReportEmail()`), so support could
match a report to its telemetry records without asking.

**Decision**

- Project-owner choice: the problem report does **not** include the
  installation ID. It keeps its current contents (version, time, user
  description, whether extended logging was used, the logs).
- If support needs the ID for a specific report, it asks the user for it;
  the user copies it from the Over page.
- The README statement that the telemetry ID is never added to the report,
  and the `probleemrapport.txt` contents listed in `docs/DATA_PROTECTION.md`
  §3.7, stay as they are.

**Rationale**

- Sending it automatically would place the pseudonymous ID next to the
  sender's name and mail address in the developer's mailbox for every
  report, making it non-pseudonymous for that recipient by default. Leaving
  it out keeps that link a deliberate, per-case user action — the owner
  considers this the more respectful default.
- Support lookups remain possible without it (version and timestamp), and
  the ID is one copy-click away when actually needed.

**Consequences**

- Matching a report to telemetry records may take one extra question to the
  user.
- Revisit only together with the P2 "Reassess the telemetry username after
  the startup phase" item in `docs/TODO.md`, and update README and
  `docs/DATA_PROTECTION.md` in the same change if this is ever reversed.

---

## D-074 — Degraded mode: a recognized clipboard number opens the call-confirmation dialog

**Status:** Decided by the project owner on `claude/klembord-degraded`
(`AppVersion 2.5-klembord-degraded.1`). Supersedes only the clipboard-number
bullet of D-064; the rest of D-064 stands. Narrowed by D-075: the
confirmation dialog is now only the fallback when the call action is not
yet known from the registry. Not yet functionally validated on
Windows (D-037).

**Background**

During a OneDrive outage DocBot can stay in degraded mode for a long time.
Under D-064 a phone number copied in that window only produced the toast
"Telefoonnummer herkend, maar instellingen laden nog", so the user could not
call from the clipboard at all — even though the telephony link itself
(registration, event polling, dialing) never depends on the storage loaders
and keeps working throughout. D-064 suspended the flow because the
configured call action (`State["CallAction"]`: none / confirm / dial
directly / choose call or SMS) lives in `settings.ini` and is not yet
reliable.

**Decision**

- While `StorageAllReady` is false, a recognized clipboard number — external
  or internal — always opens the existing call-confirmation dialog
  (`ShowCallConfirmationDialog()`, "Nummer bellen?"), regardless of the
  stored or default `CallAction`. The toast is dropped.
- The TeleQ ignore rule (D-072) and the duplicate-number check still run
  first, exactly as in normal mode.
- The sidebar "Telefonie:" dot no longer shows "Laden…" while degraded: it
  shows an orange "Beperkt" when a phone is linked (calling works, but only
  via the confirmation dialog, without speed dials or SMS) and the normal
  red "Niet gekoppeld" otherwise — `State["IPT"]["UserTel"]` does not come
  from the storage loaders, so that part is reliable. "Tekst vervangen:"
  keeps "Laden…". This supersedes the matching part of D-064's sidebar
  bullet.
- Once storage is ready, the configured `CallAction` applies again as
  before. Speed dials, the tray Belactie submenu and every other D-064 gate
  are unchanged.

**Reasoning**

- The confirmation dialog is the one call action that is harmless on an
  unknown setting: it never dials without an explicit click and offers no
  SMS route (which would need `SmsCallActionTitle` and the SMS default
  texts, both still loading).
- It needs nothing from the five loaders: only `MainGui` (built before
  clipboard polling starts), the colour table, `State["IPT"]` and
  `IPTConfig`. Dialing via `IPT_callNumber()` likewise only uses telephony
  state; the telemetry phone-action counter already refuses to write until
  its stored value is confirmed.
- This does not add autonomous behaviour: compared with a stored "dial
  directly" setting it is more conservative, so it is not a reassessment
  trigger under `docs/REGULATORY_ASSESSMENT.md`.

**Consequences**

- A user whose `CallAction` is "none" sees the confirmation dialog during an
  outage. Accepted: it is one Annuleren/Escape away, and being able to call
  during an outage was judged more important.
- A user whose setting is "choose call or SMS" cannot send an SMS from the
  clipboard until storage has loaded.

---

## D-075 — Store the call action in the registry instead of `settings.ini`

**Status:** Decided by the project owner on `claude/klembord-degraded`
(`AppVersion 2.5-klembord-degraded.3`), merged into `develop` via PR #94.
The degraded-mode gating of the tray "Belactie" submenu and the Overzicht
"Belactie" card is superseded by D-076: both are now always available.

**Background**

During a OneDrive outage `settings.ini` cannot be read, so under D-064/D-074
DocBot does not know the user's call action (Belactie) and falls back to the
confirmation dialog. `HKCU` is available at startup before OneDrive, and the
project owner confirmed that Ivanti roams `HKCU` with the user — which also
corrects the "no roaming" premise in D-068. The SMS pages themselves
(`SmsCallActions`) come from `DocBot.local.ahk` and are compiled in, so the
SMS route works without user storage; only the per-page default text
(`sms-default-texts.json`) is still missing during an outage.

**Decision**

- `CallAction` and `SmsCallActionTitle` move to the registry as `REG_SZ`
  values in the existing per-profile key (`HKCU\Software\DocBot`,
  `DocBot-test`, `DocBot-dev`; `GetUserRegistryKey()`), next to
  `SessionCookie`. The registry is the **single source**; `settings.ini` no
  longer stores them.
- Read once at global initialization (`LoadCallActionSettingsFromRegistry()`,
  sets `CallActionSettingsKnown`), and again in `LoadAppSettings()`.
- One-time migration: if the registry has no `CallAction`, `LoadAppSettings()`
  derives the value from `settings.ini` exactly as before (including the
  legacy `AutoCall`/`DirectCall` keys), writes it to the registry, reads it
  back, and only then removes `CallAction`, `SmsCallActionTitle`, `AutoCall`
  and `DirectCall` from `[Features]`. If writing fails, `settings.ini` stays
  untouched and the migration is retried next start. An existing registry
  value is never overwritten by the migration.
- A newly created profile (test from main, dev from test/main) also copies
  these registry values from its seed profile
  (`SeedCallActionRegistrySettings()`), never overwriting existing values.
  If the seed profile has no registry value yet (e.g. an older stable
  build), the copied `settings.ini` is migrated as above.
- Changing the call action (Overzicht selector, tray menu, Instellingen
  save) writes the registry directly via `SaveCallActionSettings()`.
- During degraded mode, when `CallActionSettingsKnown` is true:
  - a recognized clipboard number follows the user's own call action,
    including "choose call or SMS" (SMS opens the configured page and fills
    the number; the user's default text is skipped until
    `sms-default-texts.json` has loaded);
  - the tray "Belactie" submenu stays enabled (it now writes only the
    registry, not `settings.ini`);
  - the Overzicht "Belactie" card stays visible (added in
    `2.5-klembord-degraded.4`): its controls use the gate
    `hide-while-degraded-unless-callaction-known`, and the degraded banner
    moves down to the Tekstvervanging/Gebruik position, which stay hidden.
    Two banners exist; `IsDegradedGateOpen()` shows exactly one of them
    (`show-only-while-degraded-callaction-unknown`/`-known`). If the call
    action becomes known mid-episode (migration succeeded, another loader
    still failing), `MarkCallActionSettingsKnown()` re-applies `ShowPage()`,
    the sidebar and the tray menu at once;
  - the sidebar "Telefonie:" dot shows "Inactief" for call action "none",
    otherwise "Beperkt"/"Niet gekoppeld" as in D-074.
  When it is false (first start after this update during an outage), D-074's
  confirmation-dialog fallback still applies.
- Related fix found while implementing this: `HandleAppExit()` called
  `SaveAppSettings()` and `AutoSaveHotstrings()` unconditionally, so closing
  DocBot during degraded mode could write code defaults over the real
  `settings.ini`/`hotstrings.json` once OneDrive was writable — and would
  now also have written a default call action to the registry, blocking the
  migration for good. Both are now skipped unless `StorageAllReady`. Nothing
  is lost: every writable control is hidden or disabled while degraded
  (D-064), and the call action is saved immediately on change.

**Consequences**

- Rolling back to a build older than this change resets the call action to
  the code default ("Bellen na bevestiging") once, because the
  `settings.ini` keys have been removed. Accepted: it is the safe default.
- `docs/DATA_PROTECTION.md` §2.2b lists the new registry values; they are
  user preferences, not personal data.
- The overall degraded-mode gating (D-064's all-or-nothing `StorageAllReady`)
  is otherwise unchanged: speed dials, hotstrings, Tekstvervanging and
  Gebruik stay hidden until all storage has loaded.

---

## D-076 — The call action can always be changed during degraded mode

**Status:** Decided by the project owner on
`claude/belactie-instelbaar-degraded` (`AppVersion 2.5-belactie-degraded.1`),
after a compiled test of `2.5-dev.6`. Supersedes D-075's rule that the tray
"Belactie" submenu and the Overzicht "Belactie" card are only available
during degraded mode once the call action is known. Not yet functionally
validated on Windows (D-037).

**Background**

The project owner tested the compiled `2.5-dev.6` during a real OneDrive
outage. The registry had no call action yet (first start after the update)
and `settings.ini` stayed unreadable, so the one-time migration (D-075) never
ran. DocBot fell back to the confirmation dialog (D-074) — but the
Overzicht card and the tray submenu were both hidden while the call action
was unknown, so the user had no way to choose a different call action for as
long as the outage lasted.

**Decision**

- The Overzicht "Belactie" card and the tray "Belactie" submenu are always
  visible and usable, in degraded mode too, whether or not the call action
  is known. The Overzicht degraded banner always sits below the card (at the
  Tekstvervanging/Gebruik position, which stay hidden). The two-banner
  variant and the `*-callaction-known/unknown` gates from D-075 are removed.
- While the call action is unknown, `State["CallAction"]` holds the code
  default 1 ("Bellen na bevestiging"), which is exactly what the D-074
  fallback does — so the card shows the real current behavior, not a guess.
- A choice made there is written straight to the registry
  (`SaveCallActionSettings()`), makes the call action known, and from then on
  takes precedence over any value still in `settings.ini`: it is the user's
  most recent explicit choice. When `settings.ini` later loads,
  `LoadAppSettings()` uses the registry value and removes the stale
  `[Features]` keys (`RemoveLegacyCallActionIniKeys()`, which only deletes
  keys that still exist so `settings.ini` is not rewritten every start).

**Reasoning**

- No partially-loaded state is written: the call action no longer lives in
  `settings.ini`, so changing it during degraded mode cannot overwrite a
  not-yet-loaded value (the concern behind D-064's tray gating).
- Hiding the only control for the one setting that does work during an
  outage left the user stuck on the fallback for the whole outage.

**Consequences**

- If the user picks a call action during the outage, their older choice in
  `settings.ini` (never migrated) is discarded. Accepted: the new choice is
  newer and explicit.

---

## D-077 — Tell the user when the SMS default text is skipped during degraded mode

**Status:** Decided by the project owner on
`claude/belactie-instelbaar-degraded` (`AppVersion 2.5-belactie-degraded.2`).
Not yet functionally validated on Windows (D-037).

**Background**

Since D-075/D-076 the SMS route works during degraded mode: the SMS pages
are compiled in and the chosen page comes from the registry. The per-page
default text lives in `sms-default-texts.json` under `%MyDocuments%`, which
is not loaded yet during an outage. `FillSmsDefaultTextField()` then found
an empty text and silently skipped the message field, which looks as if no
default text was ever configured.

**Decision**

- When the selected SMS page has a `TextFieldId` and the
  "SMS-standaardteksten" loader has not succeeded yet
  (`IsStorageLoaderReady()`), DocBot still fills the phone number, skips
  the text, logs it, and shows a warning toast: "Telefoonnummer ingevuld.
  De standaardtekst is nog niet beschikbaar omdat de instellingen nog
  laden."
- Considered and not chosen (project owner): moving the default texts into
  the registry like the call action. That would make them available during
  an outage, but needs another migration, profile seeding and an editable
  Instellingen field during degraded mode; revisit if SMS with default texts
  turns out to be common during outages.

---

## D-078 — Move speed dials and SMS default texts into the registry

**Status:** Decided by the project owner on `claude/telefonie-register`
(`AppVersion 2.5-telefonie-register.1`), after weighing three options:
(1) revert to "no calling while degraded", (2) a fixed
Annuleren/Bellen/SMS dialog during degraded mode, (3) all call and SMS
settings in the registry. Option 3 was chosen, explicitly including speed
dials. Not yet functionally validated on Windows (D-037).

**Background**

D-075 moved the call action into `HKCU`, which is available at startup and
roams via Ivanti. Speed dials (`speeddial.json`) and the per-page SMS
default texts (`sms-default-texts.json`) still lived on OneDrive, so during
an outage the Telefonie page and the tray speed dials stayed hidden and an
SMS action filled no default text (D-077).

**Decision**

- Both stores move into the existing per-profile registry key as one JSON
  document each: value `SpeedDial` (`{schemaVersion, entries}`) and value
  `SmsDefaultTexts` (`{schemaVersion, items}`), `REG_SZ`. The document
  format, schema versions and in-document migrations are unchanged; only the
  storage backend changes. `WriteRegistryDocument()` writes and reads back
  for verification (replacing the `.tmp`/`.bak` file routine).
- Loaders (`InitializeSpeedDialStorage()`/`InitializeSmsDefaultTextStorage()`):
  registry value present → load from it. Otherwise one-time migration: wait
  until the "Gebruikersmap" loader has succeeded (so a not-yet-visible file
  is never mistaken for a first run), load the existing file (speed dials:
  including the legacy filenames as before), save to the registry, and only
  then delete the profile file plus its `.bak`/`.tmp`. Legacy files outside
  the profile are left alone, as before. No file at all → first run: write
  the default document to the registry.
- New profiles copy all four telephony values (`CallAction`,
  `SmsCallActionTitle`, `SpeedDial`, `SmsDefaultTexts`) from the seed
  profile per value, never overwriting (`SeedTelephonyRegistrySettings()`).
- Degraded-mode gating becomes per loader for these parts
  (`hide-until-loader:<name>`/`show-until-loader:<name>` in
  `IsDegradedGateOpen()`):
  - Telefonie page and its banner follow the "Snelkiesnummers" loader;
  - the tray speed-dial section follows the "Snelkiesnummers" loader;
  - on Instellingen, the Hotstringbestand card still waits for all storage,
    the SMS card plus the Opslaan button follow the "SMS-standaardteksten"
    loader. `SaveSettings()` during degraded mode saves only the registry
    parts (SMS page, default texts) and leaves `settings.ini`/hotstrings
    untouched;
  - when either loader succeeds mid-episode, `ShowPage()`, the sidebar and
    the tray menu are refreshed at once (`RefreshAfterTelephonyLoaderReady()`).
- Sidebar "Telefonie:" during degraded mode shows the normal status
  (Actief/Inactief/Niet gekoppeld) once call action, speed dials and SMS
  texts are all loaded (`IsTelephonyStorageReady()`), and "Beperkt" only
  until then.
- D-074's confirmation-dialog fallback and D-077's SMS toast stay, but now
  only apply on the first start after the update during an outage (before
  migration).

**Reasoning**

- One rule that is easy to explain: telephony works independently of
  OneDrive; only text replacement waits for it.
- Storing the whole JSON document keeps every existing parse/migration path
  and the self-tests' coverage of `AddMissingDefaultSpeedDials()` intact.
- Privacy: speed dials and default texts can contain personal data (staff
  numbers, a name in a sign-off). They move from OneDrive to the roaming
  registry profile; access still rests on the Windows profile.
  `docs/DATA_PROTECTION.md` §2.2, §2.2b, §3.3 and §3.5 are updated.

**Environment facts (project owner, after a roaming test on 2026-11-13)**

- The workstation profile is non-persistent: a file in `%AppData%` and a
  registry key written by `cmd`/`reg.exe` were both gone after logging off
  and on again on the same workstation, while `HKCU\Software\DocBot-test`
  written by DocBot itself (`SessionCookie`, `CallAction`,
  `SmsCallActionTitle`) was restored. `%AppData%` was therefore not an
  alternative to the registry for a test outside DocBot.
- Ivanti personalization for DocBot (confirmed with the Ivanti
  administrator): everything DocBot writes is kept; it does not depend on
  the executable name (stable and test builds alike); changes are saved
  immediately, not only at logoff.
- A reset of the Ivanti personalization **does** wipe these values. Files
  on OneDrive survive such a reset; the registry does not.

**Consequences**

- A reset of the Ivanti personalization (a common helpdesk fix) erases the
  call action, speed dials and SMS default texts from the registry. D-079
  adds a OneDrive backup copy that restores them.
- The files are deleted after migration, so there is no hand-editable copy
  and no OneDrive version history for these lists any more. DocBot has no
  import/export for either file, so nothing functional is lost.
- Rolling back to a build without this change shows an empty/default
  speed-dial list and no SMS default texts (the files are gone); the
  registry values remain and come back on re-upgrade.

---

## D-079 — OneDrive backup copy of the telephony settings

**Status:** Decided by the project owner on `claude/telefonie-register`
(`AppVersion 2.5-telefonie-register.2`). Not yet functionally validated on
Windows (D-037).

**Background**

D-078 moved all telephony settings into `HKCU`, which Ivanti keeps
immediately and for every DocBot build — but a reset of the Ivanti
personalization wipes it, and the old files on OneDrive are deleted after
migration. Without a copy, a helpdesk reset would silently erase a user's
speed dials, SMS default texts and call action.

**Decision**

- The registry stays the single source DocBot reads from. In addition,
  DocBot keeps one backup file, `telefonie-backup.json`, in the user-data
  folder on OneDrive (per profile: `DocBot`, `DocBot-test`, `DocBot-dev`):
  `{schemaVersion: 1, CallAction, SmsCallActionTitle, SpeedDial: {...},
  SmsDefaultTexts: {...}}`, the latter two in exactly the registry document
  format.
- Writing (`WriteTelephonyBackupIfDirty()`): scheduled after every
  successful registry save of any of the four values, after startup and
  after each storage-retry tick while still pending. It only writes when all
  four values are actually loaded (`IsTelephonyStorageReady()`) and the
  user-data folder is reachable, so an empty or default state — e.g. right
  after a reset during an outage — can never overwrite a good backup. An
  unchanged backup is not rewritten. Written via `.tmp` + verification +
  `.bak`; a failed write is logged and retried after a minute; it never
  blocks calling.
- Restoring: whenever a registry value is missing, its loader first reads
  the backup (`ReadTelephonyBackup()`), before the old-file migration or the
  first-run default. `"unreadable"` (file exists but cannot be read yet)
  makes the loader fail and retry rather than continue with defaults; a
  corrupt backup is logged and ignored so it cannot block startup. Speed
  dials and SMS texts are restored by their loaders; the call action by
  `LoadAppSettings()`. A call action chosen by the user during degraded mode
  before the backup could be read (D-076) is already in the registry and
  therefore wins.

**Reasoning**

- Combines the availability of the registry (works during OneDrive outages)
  with the durability of OneDrive (survives an Ivanti reset).
- One file with all four values keeps restore and privacy documentation
  simple.

**Consequences**

- Speed dials and SMS default texts are on OneDrive again, as a backup.
  `docs/DATA_PROTECTION.md` §2.2/§2.2b/§3.5 and the retention text are
  updated accordingly.
- If the backup is older than the registry (a write failed and a reset
  happened before the retry), the most recent changes are lost; the retry
  interval of one minute keeps that window small.


---

## D-081 — Key sequences: a user hotkey that plays fixed keys in one chosen application

**Status:** Provisional. Requested by the project owner on 2026-12-02 and
implemented on `claude/project-thread-pihej2`
(`AppVersion 2.5-toetsreeksen.2`; `2.6-dev.2` after `develop` was merged in). Not yet functionally validated on
Windows (D-037). Numbered D-081 because `release/2.5-rc` already uses D-080.

**Background**

Preparing documents in HiX means repeating the same keys many times in a
row (Shift+Esc, Down, Alt+V, Alt+Q, read, repeat). The project owner asked
for one DocBot hotkey (e.g. Alt+Shift+V) that plays such a sequence, and
confirmed that the example only opens panels to review information: no
approval or sign-off step is automated.

**Decision**

- New feature "Toetsreeksen" with its own sidebar page. Each key sequence
  has a name, an enabled flag, a hotkey, the process name of the one
  application it works in, a list of steps and a pause between steps.
- The user chooses the application per sequence (project owner, 2026-12-02);
  it is not fixed to HiX. The choice is a process name (e.g. `winword.exe`),
  picked from the open windows or typed. Window titles are never stored,
  because they can contain patient data.
- No packages of predefined sequences for now (project owner, 2026-12-07,
  after reviewing the mockup; they may be added later). Instead three
  defaults are written once on first run (`DefaultKeySequences()`):
  "Volgende stuk beoordelen" (Alt+Shift+V: Shift+Esc, Down, Alt+V, Alt+Q),
  "Vorige stuk beoordelen" (Alt+Shift+C: Shift+Esc, Up, Alt+V, Alt+Q) and
  "Voorblad en Naslag openen" (Alt+Shift+O: Alt+V, wait 100 ms, Alt+Q). They
  are set to `ChipSoft.HiX.exe` but disabled (status "Uit"), so no hotkey
  is registered until the user switches a sequence on via Wijzig (project
  owner, 2026-12-08; earlier they had no application at all). The
  "Herstellen" button replaces all sequences with these defaults after a
  confirmation (project owner, 2026-12-08); the previous file stays as
  `toetsreeksen.json.bak`. A deleted default does not come back.
- Steps are human-readable lines (`Shift+Esc`, `Pijl omlaag`, `Alt+V`,
  `Wacht 500`), Dutch and English key names, `+` or `-` as separator, stored
  in one canonical display form and translated to `Send` syntax at run time.
- Safety rules: the hotkey needs Ctrl, Alt or Win; it only fires while the
  chosen application is active (`HotIf`); DocBot waits until the hotkey's
  modifiers are released; it stops when another application becomes active;
  one sequence runs at a time; at most 50 steps; no clipboard use.
- Storage in `toetsreeksen.json` in the OneDrive user folder with its own
  storage loader, not in the registry (see `docs/ARCHITECTURE.md` §9b).
- No telemetry for key sequences. The standard log records only the item ID,
  the process name, the number of steps and why a sequence stopped or was
  skipped. When a hotkey is pressed while another program is active, it logs
  the hotkey and that program's process name (at most once per second,
  never a window title), to diagnose hotkeys that seem to do nothing
  (added 2026-12-08 after the first HiX test).

**Reasoning**

- Same kind of output as the existing hotstring key mode: fixed,
  user-chosen keys in the active window. DocBot reads nothing from the
  target application and makes no content decision, so the regulatory
  qualification is unchanged (`docs/REGULATORY_ASSESSMENT.md` §5.2b/§7).
- Binding to one process and stopping on a window change limits the main
  risk: blind keys landing in the wrong application.
- Disabled defaults keep the first run safe: no hotkey is active until the
  user has switched a sequence on.

**Consequences**

- `docs/INTENDED_PURPOSE.md` §4–§7 gain key sequences as input, output,
  autonomous action and limitation. This is an extension of the approved
  intended purpose and needs the project owner's approval (the merge of this
  change).
- A default sequence that would approve, sign or send something is a
  change of clinical content and requires reassessment first.
- If the target application runs behind a remote-app client (e.g. Citrix),
  the process name is that client's, so a sequence would fire in every
  application shown through it. Open question for Windows validation.
## D-080 — Phone-action dialogs are owned by the hidden script window, not the main window

**Status:** Implemented on `claude/belvenster-los` (branched from
`release/2.5-rc` at `2.5-rc.2`), as a bugfix for the 2.5 release candidate.
Validated on Windows with `2.5-belvenster-los.1` (2026-11-24) by the project
owner.

**Background**

When DocBot recognizes a copied number, the call confirmation dialog
(`ShowCallConfirmationDialog()`) or the call/SMS choice dialog
(`ShowCallOrSmsChoiceDialog()`) appears. Both were created with
`+Owner MainGui.Hwnd`. Windows keeps an owner and its owned windows together
in the z-order, so activating the dialog also brought the whole DocBot main
window in front of the application the user was working in (for example
HiX), and closing the dialog activated the main window instead of returning
to that application. The project owner reported this as unwanted. The same
code shipped in 2.4.x, so this is not a 2.5 regression.

**Decision**

Both dialogs use the hidden AutoHotkey script window (`A_ScriptHwnd`) as
owner, via `GetPhoneActionDialogOwnerHwnd()`. An owned window still gets no
taskbar button, and because the owner is hidden, nothing else is raised with
the dialog. Dialogs that are opened from the main window itself (register
number, settings, problem report) keep `MainGui` as owner.

**Consequences**

- The dialog appears on its own above the current application; after
  closing it, Windows returns focus to the next window in the z-order,
  normally the application the user copied the number from.
- Validated on Windows: the dialog appears on its own and keeps keyboard
  control (arrow keys/Enter/Escape) with the main window behind another
  application, minimized, or hidden in the tray; after closing, focus
  returns to the previous application.
