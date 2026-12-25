# Roadmap
# Roadmap

Everything in this document is a **proposal**, not a commitment. Items are
listed in rough priority order. Open decisions require the principal's input
and are explicitly marked.

## Completed

- [x] Remove `cfbuild`/`build.py` subsystem (4 Python 2 files deleted)
- [x] Remove Windows administration support (POSIX only)
- [x] Extract config format spec to `docs/config-format.md`
- [x] Governance documentation skeleton
- [x] Fix 12 bugs from code investigation (silent failures, regex, closures,
  uname -i, command injection, TLS verification, etc.)
- [x] Port `yumpkg` from old-style `configure.pl` to new-style `cf.pl`
- [x] Add `brew` module for macOS Homebrew package management
- [x] Add `package` dispatcher route for darwin → brew
- [x] Fix brew module review issues (lstat cache bypass, cellar retry,
  dead code removal)
- [x] Add `remove` operation to `aptpkg` and `yumpkg` (fixes
  `package:remove` crash)
- [x] Fix `cf/bin/rel` security and reliability issues (command injection,
  stdout contamination, non-atomic symlink, quoting, argument validation)
  — added `test-rel` with 30 functional tests
- [x] Quick wins Q3-Q6: Darwin branch in `getos`, `.gitignore`, forward
  declarations for `CheckFile`/`Tidy`, `File::chmod` warning suppression.
  Warning count: 6 → 1.
- [x] **M1:** Remove Windows dead code from `account/cf.pl` (~125 lines:
  `$is_win`, `$os_class`, `$need_pwconv`, `Win32::NetAdmin`, cygwin
  `configure` branch, `IsLocalSid`/`WinGetMembers`/`WinSetMembers` subs).
  Also removed a `%flag`/`%flags` discrepancy in `WinSetMembers` that
  aliased the engine's modal flags hash (see engine issue C below).
  Tests: 163 → 177.
- [x] **M2:** Fix `aidemgr` shell background in `yumpkg/cf.pl` — replaced
  `run('-sloppy_daemon', "aidemgr --nocheck reinit &")` (single-string
  exec routed through `/bin/sh`) with direct `fork` + list-form `exec`;
  no shell. Tests: 177 → 182.
- [x] **M3:** Functional tests for the module loader — 26 tests covering
  `GetModule` (load/cache/unknown-module), `LoadPerlMod` new-style
  (`$this_vars` plumbing) and old-style (interpolation, `svc_` deps,
  validation), `CallModule` dispatch, op registration, and
  `ScriptModule`. Tests: 182 → 208.
- [x] **M4+M5:** Functional tests for `getos` (13 tests: class/name/
  version/cpu cross-checked against /etc/redhat-release,
  /etc/debian_version, `uname -m`; key consistency; unknown-key error;
  CF_OS export) and the `package` dispatcher (10 tests: adaptive
  functional load test + dispatch-table/delegation source inspection).
  Discovered gap: getos detects `fedora` but `package` only maps
  rhel/debian/darwin — accepted as M6 below (deferred). Tests: 208 → 231.
- [x] **C1:** Resolved the last `perl -wc` warning — `use File::Copy;`
  imported `copy()` which cf's own `sub copy` redefined. Changed to
  `use File::Copy qw();` (all engine uses were already fully-qualified
  `File::Copy::copy()`); shadowing eliminated at the root, no behavior
  change. Warning count: 1 → 0. Tests: 231 → 234.

## Action Items (prioritized)

### Quick wins — small, safe, independent

- [x] **Q3:** Add explicit Darwin branch to `getos` (`cf/bin/cf`)
- [x] **Q4:** Add `.gitignore` for Perl/macOS artifacts
- [x] **Q5:** Add forward declarations for `CheckFile`/`Tidy` (eliminates 2 warnings)
- [x] **Q6:** Fix `File::chmod::DEBUG/UMASK` "used only once" warnings

### Module fixes — medium effort, need testing

- [x] **M1:** Remove Windows dead code from `account/cf.pl` (~15 refs to
  `$is_win`, `Win32::NetAdmin`, cygwin SIDs — all unreachable)
- [x] **M2:** Fix `aidemgr` shell background in `yumpkg/cf.pl:130`
  (`run('-sloppy_daemon', "aidemgr --nocheck reinit &")` uses shell `&`)
- [x] **M3:** Add functional tests for module loader (`GetModule`,
  `LoadPerlMod`, `CallModule`)
- [x] **M4:** Add functional tests for `getos` (OS detection, version parsing)
- [x] **M5:** Add functional tests for `package` dispatcher
- [x] **M6:** `cf package:*` works with Fedora. `package` maps `fedora` and
  `redhat` to `yumpkg`, which now supports dnf5 as well as yum and dnf4, and
  notices changes to all rpm database formats. Tests: 335 → 356. Installing and
  removing packages and groups was tested in Fedora 44 and AlmaLinux 9
  containers. Left over:
  - With `reltag` set, `yumpkg` writes `/etc/yum.conf` and
    `/etc/yum/pluginconf.d`. dnf5 has its settings in `/etc/dnf`.
  - On AlmaLinux and Rocky `getos` reports `redhat` with version `unknown`
    (confirmed on AlmaLinux 9). `yumpkg` works anyway.

### Code quality — hygiene

- [x] **C1:** Resolve `copy` redefinition warning (intentional but fragile)
- [ ] **C2:** Address `get_uname` deprecation (comment says "shift to getos")
- [ ] **C3:** Add CI (GitHub Actions or similar)
- [ ] **C4:** Review ~30 `!!!` author comments — many are design questions

## Stream 1: Explicit system/user scope

**Proposal:** Make the system-vs-user scope explicit rather than implicit in
uid. Currently `$vardir` is `/var/lib/cf` when root and `~/.cf` otherwise,
and the default `CF_PATH` includes `/var/lib/cf/inputs` unconditionally.

**Open questions:**
- How should scope be specified? Command-line flag, config file, environment?
- What should the default `CF_PATH` be for each scope?
- How does scope interact with the module system?

## Stream 2: Uniform privilege escalation

**Proposal:** One uniform way to run privileged commands across `sudo`,
`doas`, `su`, and `pkexec`. Currently there is no privilege machinery at all —
`run()` forks and execs directly, and `BecomeUser()` is downward-only.

**Open questions:**
- Which escalation tools to support, and in what priority order?
- How should the tool detect which escalation method is available?
- Should escalation be per-command or per-session?

## Stream 3: Module work

**Status: partially complete.** Yumpkg ported to new-style, `remove` added
to aptpkg/yumpkg, module loader code path verified. Remaining:

- [x] Port `yumpkg/configure.pl` from old-style to new-style (`cf.pl`)
- [x] Fix `run("yum clean all")` single-string exec (commit `3e430b1`)
- [x] Fix old-style module variable interpolation (eliminated by porting
  to `$this_vars` hashref access)
- [x] `getos` shells out to `uname -i` (fixed in commit `3e430b1`)
- [x] Add `remove` operation to `aptpkg` and `yumpkg` (commit `1dbf34f`)
- [ ] Fix the `PERHOST` path discrepancy (`LoadHostVars` reads
  `PERHOST/<host>.ini`, generated `init.sh` expects
  `PERHOST/<host>/host.ini`) — **design decision D1 below**
- [x] Add module loader tests (see M3 above)
- [x] Remove Windows dead code from `account/cf.pl` (see M1 above)
- [x] Fix `aidemgr` shell background in `yumpkg` (see M2 above)

## Stream 4: Build engine replacement

**Proposal:** A replacement for the deleted `cfbuild`/`build.py` subsystem.
The config format it produced is documented in `docs/config-format.md`.

**Open questions:**
- What language? (Perl for consistency, or something else?)
- What scope? (The old system did validation, host variable computation,
  release tree assembly, and init script generation.)
- Should it be part of `cf` itself or a separate tool?

## Stream 5: Man page rewrite

**Proposal:** Rewrite the POD documentation in `cf/bin/cf`. Currently the NAME
line still reads "sample - Using cf". The ENVIRONMENT and SYNOPSIS sections
describe the model that the scope change will alter. This should come
**after** scope lands.

## Stream 6: macOS as first-class target

**Status: partially complete.** The `brew` module and `package` dispatch for
darwin are done. Remaining:

`getos` recognizes Darwin and gets the version from `sw_vers` (Q3). None of the
macOS support has been tested on macOS.

Additional macOS module ideas:
- `launchd` module (macOS equivalent of sysvinit)
- Homebrew cask support in brew module (GUI applications)
- macOS defaults/preferences management module

## Engine-level issues (require principal approval)

These affect `cf/bin/cf` and all modules. Flagged during brew module review.

### A. `%file_info` cache never cleared — withdrawn

**Not a bug** (checked 2026-12-25). `GetFileInfo()` does not store what it looks
up; only tables of contents and dry-run hard links are kept in `%file_info`. A
changed modification time is seen at once. The `lstat()` in the `brew` module is
harmless but not needed. Referred to as E1 in older `STATUS.md` entries.

### B. `read_command`/`ReadCommand` invokes shell

`read_command(@args)` joins arguments and passes to `open(PIPE, "$cmd |")`
(`ReadCommand` in `cf/bin/cf`), invoking the shell. Same injection class as the
`run()` single-string issue.

*Proposed fix:* Rewrite to use `open(PIPE, "-|")` with `exec(LIST)`,
matching the `GeturlCurl` pattern. Tradeoff: changes behavior for any
existing callers that depend on shell features (pipes, redirects).

### C. `LoadPerlMod` string eval inherits engine file lexicals

`LoadPerlMod` evals module fragments as a string inside `cf/bin/cf`, so
the eval inherits the engine's file-scoped lexicals (`my %flags` at
the top of `cf/bin/cf`, `$update`, etc.). A module fragment that uses an
undeclared variable whose name collides with an engine lexical silently
aliases engine state instead of failing strict compilation. Found during
M1: the old `account/cf.pl` `WinSetMembers` used undeclared `%flags`,
which resolved to the engine's modal flags hash (verified by A/B eval
probe; baseline tests passed with the buggy fragment). On POSIX the
path was unreachable, so no live system was affected.

*Proposed fix:* Compile fragments without inheriting engine lexicals
(e.g. wrap the eval so no engine lexicals are in scope, or pre-declare
strict-checked globals). Tradeoff: engine-level change affecting all
modules; requires principal approval.

## Known issues (not yet fixed)

Left over from the audit of 2026-12-25. Items marked † are from reading the code
and have not been reproduced.

**`cf/bin/cf`**
- The function part of `cf MODULE:FUNCTION` is evaluated as Perl, so it can hold
  code. Matters where users may run only certain `cf` commands.
- `geturl` gives a file it replaces default permissions.† `copy` of a private file
  has a readable temporary copy until its mode is set.†
- The `_checksum` lock is kept until `cf` exits or starts a command, so a second
  `cf` copying files fails if that takes longer than `LOCK_WAIT`.†
- A cached checksum is trusted while the modification time is unchanged.†
- With `BerkeleyDB`, two processes may be able to take the same lock.†
- `CF_HOST` is saved and also used by later runs without it.
- A section such as `[my-module]` is not recognized, and its settings end up in the
  section before it.
- `--log syslog:FACILITY` makes `cf` commands started by `cf` fail.
- A failed `geturl` leaves a temporary file that blocks another try for 60 seconds.
- `testmod NAME` ignores the name and tests nothing.
- `helpmodules` never shows descriptions, even for modules with a `#BRIEF:` line.
- `setline` on an empty file leaves a blank first line.
- `run` reports a failed command as "Died at ..." without its exit status.
- `--help` exits with status 1.

**Modules**
- `yumpkg` saves a package list in a dry run. If its directory does not exist yet,
  that shows a harmless "No such file or directory" instead.
- `yumpkg` misses a change by another program in the same second as the previous
  change, if it happens during one `cf` run.
- `yumpkg` escapes `reltag` once more for each
  file it writes, and its `aidemgr` child can carry on as a second `cf` if it
  can't start.†
- `sysvinit` names the runlevel 6 kill link with the start number.†
- `aptpkg` probably misses packages that `dpkg` lists as `name:amd64`.†

**`rel`**
- `rel sync` misses an edit that keeps the size and falls in the same second as
  the previous sync.
- `rel clone` of an unknown name creates an empty release.

## Open decisions (require principal)

These are **not** resolved. Do not implement them without explicit sign-off.

1. **License reconciliation** — Source headers say "GPL version 2 or later",
   the `LICENSE` file is GPLv3, and `cf/bin/COPYING` is GPLv2. Which is
   canonical? Tradeoff: changing headers is a lot of edits; changing LICENSE
   affects distribution terms.

2. **Relationship to Martin Andrews' upstream** — Patch it, or diverge?
   Tradeoff: patching keeps compatibility but constrains design; diverging
   allows free evolution but forks the community.

3. **Project name and namespace** — `cf` collides with Cloud Foundry's CLI
   and cfengine conventions. Tradeoff: renaming breaks any existing
   installations; keeping the name causes confusion.

4. **`$Id$` keywords** — CVS-era `$Id$` tags appear throughout. Keep or
   remove? Tradeoff: keeping preserves historical context; removing cleans up
   noise. Git handles revision tracking natively.

5. **BSD targets** — Are BSD systems in scope alongside Linux and macOS?
   Tradeoff: including BSD widens the test matrix; excluding it simplifies
   the support surface.

6. **PERHOST path layout** — `LoadHostVars` reads `PERHOST/<host>.ini`
   (`LoadHostVars`) while generated `init.sh` expects
   `PERHOST/<host>/host.ini` (`GetSession`). These are different
   layouts. Which is canonical? Tradeoff: changing `LoadHostVars` affects
   all existing config trees; changing `init.sh` affects script-style
   modules.

7. **`package:configure` double-install** — `package/cf.pl` calls
   `$svc_realpkg->configure()` (which installs the real module's
   `$required`) AND separately calls `$svc_realpkg->remove()`/
   `$svc_realpkg->install()` with `package`'s own `$required`. These are
   different config sections (`[package]` vs `[brew]`/`[aptpkg]`/`[yumpkg]`).
   Is this intended, or should `package:configure` only delegate?

## Provisional assumptions

- `master` stays the default branch
- Perl 5 stays the implementation language
- Modules keep the `cf.pl` fragment contract
- `rel` and `cf-tune` remain developer tools
