# Status

Last updated: 2026-12-24

---

## Session Handoff (2026-12-24) — READ THIS FIRST

### Declaration (Intent & Authorization)

**Objective:** M1 — remove Windows dead code from `account/cf.pl`
(ROADMAP.md action item). **Authorization:** principal selected M1 from
the roadmap review; BOOTSTRAP.md grants full local mutation and local
commits inside the fork. Binding decision #2 (POSIX only) covers this
removal.

### Assertive (Verified State)

`account/cf.pl`: 731 → 606 lines (2 insertions, 127 deletions). Zero
Windows references remain (grep-verified for `is_win|Win32|IsLocalSid|
WinGetMembers|WinSetMembers|local_machine_sid|need_pwconv|os_class|
cygwin|Administrator|mkpasswd|S-1-5`).

**Latent bug found and fixed (record corrected 2026-12-24):** the
removed `WinSetMembers` sub declared `my %flag` but used `%flags`.
Initial M1 notes described this as a load-breaking compile failure —
**that was wrong for the engine context**. `LoadPerlMod`'s string eval
inherits Cf's file-scoped lexical `%flags` (`cf/bin/cf:135`), so the
fragment compiled and `%flags` silently aliased the engine's modal
flags hash (latent corruption on the Windows-only path, unreachable on
POSIX; baseline test-cf passed with the buggy fragment, confirming the
engine loaded it). Standalone strict compilation does fail on it:
compile-only check went from 4 "Global symbol %flags" errors to syntax
OK. Mechanism verified by A/B eval probe (with a lexical `%flags` in
scope the old fragment compiles; without, strict compile fails). See
ROADMAP.md engine issue C.

| Check | Before | After |
|---|---|---|
| `perl -c cf/bin/cf` | syntax OK | syntax OK |
| `perl -wc cf/bin/cf` warnings | 1 (copy redefinition) | 1 (unchanged) |
| account fragment compile-only check | 4 strict errors | syntax OK |
| `cd cf/bin && perl -I. test-cf` | 163 ok, 0 failures | **177 ok, 0 failures** |
| `cd cf/bin && sh test-rel` | 30 passed, 0 failed | 30 passed, 0 failed |

14 new tests in `cf/bin/test-cf` (plan 163→177): 6 source-inspection
checks (Windows code gone), 7 POSIX-survival checks, 1 compile-only
check (`perl -c` on the fragment with engine globals declared — does
NOT execute the module, per AGENTS.md prohibition).

**Validation commands (all pass):**
```sh
perl -c cf/bin/cf
perl -wc cf/bin/cf 2>&1                  # 1 warning (intentional)
printf 'use strict;\nour ($this_vars, $this_dir, $this_svc);\n' > /tmp/acct_prelude.pl
cat /tmp/acct_prelude.pl cf/lib/cf/account/cf.pl > /tmp/acct_check.pl
perl -c /tmp/acct_check.pl               # fragment compile-only check
cd cf/bin && perl -I. test-cf            # 177 ok, 0 failures
cd cf/bin && sh test-rel                 # 30 passed, 0 failed
```

### Directive (Next Bounded Step)

**Recommended next unit:** M2 — fix `aidemgr` shell background in
`yumpkg/cf.pl` (`run('-sloppy_daemon', "aidemgr --nocheck reinit &")`
uses shell `&`). **Alternative:** M3-M5 (functional tests for module
loader, `getos`, `package` dispatcher).

**Awaiting principal decisions (do NOT implement without sign-off):**
- E1: `%file_info` cache never cleared (affects aptpkg/yumpkg)
- E2: `read_command` invokes shell (injection class)
- D1-D7: PERHOST path, package:configure, $Id$, license, name, BSD, upstream

See `ROADMAP.md` for full details and tradeoffs.

### Expressive (Risks & Drift)

- **`my $host = get_host();`** at `account/cf.pl:15` is unused (grep:
  single occurrence in the file). Not Windows code, so left in place —
  proposed trivial follow-up cleanup, not done in this unit.
- **`account` module still never executed** — validation is compile-only
  plus source inspection; runtime behavior on a live system is untested
  (AGENTS.md prohibits running it: calls `useradd`, `pwconv`, `passwd`).
- **`BOOTSTRAP.md`** is still untracked. Principal may want to commit it
  as historical record or delete it.
- **No CI** — tests must be run manually.

### Commissive (Durable Obligations)

**Completed:** ROADMAP.md (M1 checked off in Completed, Action Items,
Stream 3), CHANGELOG.md (Removed/Fixed/Added entries), STATUS.md (this
handoff), `cf/bin/test-cf` (14 new tests).

**Outstanding:** None from this unit. Future items are `proposed` in
ROADMAP.md, not committed obligations.

**Suggested next prompt:**
"Continue from STATUS.md handoff. Start with M2: fix the aidemgr shell
background in yumpkg/cf.pl. Run tests before and after."

---

## Session Handoff (2025-12-23)

### Declaration (Intent & Authorization)

**Objective:** Bootstrap cf-tools from a 2005-era Perl config tool into a
maintained project. Complete two breaking removals, fix bugs, add macOS
support, clean up production tooling.

**Authorization:** `AUTHORIZED_BY_USER` via BOOTSTRAP.md and subsequent
direct requests. All commits local to `dev` branch. Nothing pushed.

### Assertive (Verified State)

**12 commits** ahead of `892c65c` (origin/master). All on `dev` branch.

| Metric | Start | Now |
|---|---|---|
| Perl tests | 116 | **163** (0 failures) |
| Rel tests | 0 | **30** (0 failures) |
| `perl -wc` warnings | 23 | **1** (intentional `copy` redefinition) |
| Modules | 5 (1 old-style) | **6** (all new-style `cf.pl`) |
| `cf/bin/cf` lines | 4,576 | **4,302** |
| `build.py` files | 4 | **0** |
| Windows code in `cf` | ~290 lines | **0** |

**Validation commands (all pass):**
```sh
perl -c cf/bin/cf                    # syntax OK
perl -wc cf/bin/cf 2>&1              # 1 warning (intentional)
cd cf/bin && perl -I. test-cf        # 163 ok, 0 failures
cd cf/bin && sh test-rel             # 30 passed, 0 failed
```

**Environment:** Perl 5.42.3, Linux (Fedora). macOS/BSD untested.

### Directive (Next Bounded Step)

**Recommended next unit:** M1 — Remove Windows dead code from
`account/cf.pl` (~15 unreachable references to `$is_win`, `Win32::NetAdmin`,
cygwin SIDs). Small, safe, well-defined.

**Alternative quick items:** M2 (aidemgr shell fix), M3-M5 (functional
tests for module loader, getos, package dispatcher).

**Awaiting principal decisions (do NOT implement without sign-off):**
- E1: `%file_info` cache never cleared (affects aptpkg/yumpkg)
- E2: `read_command` invokes shell (injection class)
- D1-D7: PERHOST path, package:configure, $Id$, license, name, BSD, upstream

See `ROADMAP.md` for full details and tradeoffs.

### Expressive (Risks & Drift)

- **`account/cf.pl`** still has Windows dead code — unreachable but
  confusing for new readers. M1 addresses this.
- **`aptpkg`/`yumpkg`** cache invalidation is broken due to engine-level
  `%file_info` cache (E1). Brew works around it with `lstat()`.
- **`read_command`** uses shell — same injection class as the `run()`
  issue we fixed. Current callers use fixed strings (E2).
- **`package:configure`** may double-install (D7) — calls real module's
  `configure()` AND its own install/remove with different `$required`.
- **BOOTSTRAP.md** is untracked. It was the session's task instruction.
  Principal may want to commit it as historical record or delete it.
- **No CI** — tests must be run manually.

### Commissive (Durable Obligations)

**Completed:** All documentation updated (README, AGENTS, ARCHITECTURE,
TESTING, ROADMAP, STATUS, CHANGELOG, docs/config-format, docs/writing-modules).

**Outstanding:** None from completed work. Future items are `proposed` in
ROADMAP.md, not committed obligations.

**Suggested next prompt:**
"Continue from STATUS.md handoff. Start with M1: remove Windows dead code
from account/cf.pl. Run tests before and after."

---

## Detailed Session History

(Below: per-unit records with commands, evidence, and decisions.)

### M1: Windows dead code removal from account/cf.pl (2026-12-24)

### Change

Removed all Windows/Cygwin code from `cf/lib/cf/account/cf.pl`
(731 → 606 lines, net -125):

| Region | Removed |
|---|---|
| Top-level init | `$os_class`, `$is_win`, `$need_pwconv`, `if ($is_win) { require Win32::NetAdmin; }` |
| `AddUser` / `DeleteUser` | `if ($need_pwconv)` wrappers — `run('pwconv')` now unconditional (flag was always true on POSIX) |
| `AddGroup` (existing-group branch) | `$is_win && IsLocalSid($old{PASSWD})` branch calling `WinGetMembers` |
| `AddGroup` (write-back) | `$is_win && IsLocalSid($o->{PASSWD})` block calling `WinSetMembers` |
| `configure` | cygwin branch mapping Administrator to root |
| File tail | "Private functions" section: `$local_machine_sid` detection via `mkpasswd`, `IsLocalSid`, `WinGetMembers`, `WinSetMembers` |

**Latent bug found (record corrected):** `WinSetMembers` declared
`my %flag` but used `%flags`. Initially recorded as a compile failure
that broke loading on all platforms — **incorrect for the engine
context**: `LoadPerlMod`'s string eval inherits Cf's file-scoped lexical
`%flags` (`cf/bin/cf:135`), so the fragment compiled and `%flags`
aliased the engine's modal flags hash. Evidence: baseline test-cf
(163 tests) passed with the old fragment, including "yumpkg: module
loads without error" (yumpkg's top level eagerly loads account); A/B
eval probe showed the old fragment compiles when a lexical `%flags` is
in scope and fails strict compilation without one. Actual impact:
latent corruption of engine modal flags on the Windows-only path
(unreachable on POSIX, so no live system affected). Standalone
compile-only check: 4 strict errors before, syntax OK after. The module
itself was never executed, per AGENTS.md.

**Left in place (out of scope):** `my $host = get_host();` at line 15 is
unused but is not Windows code — flagged as proposed follow-up.

### Validation

| Check | Before | After |
|---|---|---|
| `perl -c cf/bin/cf` | syntax OK | syntax OK |
| `perl -wc cf/bin/cf` | 1 warning | 1 warning (unchanged) |
| account fragment compile-only (`perl -c` with prelude) | 4 strict errors | syntax OK |
| `grep -E 'is_win\|Win32\|cygwin\|...' account/cf.pl` | ~26 matches | 0 matches |
| `cd cf/bin && perl -I. test-cf` | 163 ok | **177 ok, 0 failures** (14 new) |
| `cd cf/bin && sh test-rel` | 30 passed | 30 passed (unchanged) |

### Tests added (14, plan 163→177)

Source inspection via `Cf::RawReadFile` (module not executed):
- 6 `unlike` checks: no `$is_win`, `Win32`, `IsLocalSid`/`WinGetMembers`/
  `WinSetMembers`, `cygwin` (case-insensitive), `$need_pwconv`, `$os_class`
- 7 `like` checks: `adduser`, `AddUser`, `AddGroup`, `DeleteUser`,
  `configure`, `makepass`, `run('pwconv')` all survive
- 1 compile-only check: writes fragment plus `our ($this_vars, $this_dir,
  $this_svc)` prelude to a temp file, runs `perl -c` on it

### What could not be verified

- **Runtime behavior of the account module** — prohibited by AGENTS.md
  (calls `useradd`, `pwconv`, `passwd`). Validation is compile-only plus
  source inspection. A live-system test would need a disposable VM.

---

### Unit 1: Bootstrap (original objective)

Bootstrap the repository: two bounded removals (cfbuild/build.py subsystem,
Windows administration support) plus governance documentation skeleton and a
reproducible smoke test. **Status: complete.**

Second unit: bug fixes from code investigation, with regression tests.
**Status: complete.**

## Verified results

All commands run on Perl 5.42.3 (x86_64-linux-thread-multi), 2025-12-23.

### Baseline (before changes)

| Check | Result |
|---|---|
| `perl -c cf/bin/cf` | syntax OK, exit 0 |
| `perl -c cf/bin/test-cf` | syntax OK, exit 0 |
| `perl -wc cf/bin/cf \| wc -l` | 23 lines |
| `cd cf/bin && perl -I. test-cf` | 116 ok, 0 failures (15 skips) |
| `find . -name build.py` | 4 files |
| `grep -rn cfbuild` (code only) | 4 files (the build.py files themselves) |

### Post-change (after both removals)

| Check | Result |
|---|---|
| `perl -c cf/bin/cf` | syntax OK, exit 0 |
| `perl -c cf/bin/test-cf` | syntax OK, exit 0 |
| `perl -wc cf/bin/cf \| wc -l` | 21 lines (was 23) |
| `cd cf/bin && perl -I. test-cf` | 116 ok, 0 failures (15 skips) |
| `find . -name build.py` | empty |
| `grep -rn cfbuild` (code only) | none |
| `cf/bin/cf` line count | 4,286 (was 4,576, net -290) |

### Smoke test

Run in a scratch tree with `CF_VARDIR` and `CF_PATH` pointed at temporary
directories:

```
SCRATCH=$(mktemp -d)
mkdir -p "$SCRATCH/vardir" "$SCRATCH/inputs" "$SCRATCH/work"

# Dry run — no file created
CF_VARDIR="$SCRATCH/vardir" CF_PATH="$SCRATCH/inputs" \
    perl cf/bin/cf -n file "$SCRATCH/work/testfile"
# exit: 0

# Real file creation
CF_VARDIR="$SCRATCH/vardir" CF_PATH="$SCRATCH/inputs" \
    perl cf/bin/cf file "$SCRATCH/work/testfile"
# exit: 0, file created

# Copy
echo "hello world" > "$SCRATCH/work/source.txt"
CF_VARDIR="$SCRATCH/vardir" CF_PATH="$SCRATCH/inputs" \
    perl cf/bin/cf copy "$SCRATCH/work/source.txt" "$SCRATCH/work/dest.txt"
# exit: 0, content verified

# Dry run — file NOT created (correct)
CF_VARDIR="$SCRATCH/vardir" CF_PATH="$SCRATCH/inputs" \
    perl cf/bin/cf -n file "$SCRATCH/work/dryrun_file"
# exit: 0, dryrun_file does not exist
```

Result: **pass** — all four operations behaved correctly.

## Commits in this unit

| Commit | Description |
|---|---|
| `17cf6de` | Extract config format spec to `docs/config-format.md` |
| `35a2a51` | Remove cfbuild/build.py subsystem (4 files, -679 lines) |
| `d6d6d75` | Remove Windows administration support from `cf/bin/cf` (-290 lines) |
| (this commit) | Governance documentation skeleton |

## What could not be verified

- **Tests on a full Perl installation.** The baseline `perl -c` was encouraging
  but the BOOTSTRAP noted the original environment had stubbed modules. On
  this system (Perl 5.42.3), all checks pass without stubs.
- **Root-dependent tests.** 3 tests skip unless run as root. Not run as root
  per constraints.
- **Module behavior.** Zero test coverage exists for modules. The account,
  aptpkg, package, sysvinit, and yumpkg modules were read but not executed
  (they call `useradd`, `apt-get`, `yum`, and service commands).
- **macOS/BSD behavior.** All validation was on Linux. `getos` on macOS is
  the `else` branch and untested.

## Outstanding obligations

None from this unit. All deliverables created, all acceptance criteria met.

## Next bounded unit (proposed)

**Explicit system/user scope** — the first item in `ROADMAP.md` Stream 1.

First acceptance test: a command-line flag or config setting that explicitly
selects system vs user scope, with `$vardir` and default `CF_PATH` resolving
differently for each, verified by a smoke test in a scratch tree.

## Open decisions (awaiting principal)

See `ROADMAP.md` for the five open decisions. None were resolved in this
unit.

---

## Bug Fix Unit (2025-12-23)

### Fixes applied

| # | Issue | Fix |
|---|---|---|
| 1 | `initshellmodule` duplicate `my %vars` | Removed stray incomplete line |
| 2 | Silent backup failure (string in void context) | Changed `or "..."` to `or die "..."` |
| 3 | Silent GeturlFile copy failure | Changed `or "..."` to `or die "..."` |
| 4 | Regex false range `[^\w-\/\.]` | Fixed to `[^\w\/.-]` |
| 5 | "Will not stay shared" closures in MakeTOC | Converted named sub to anonymous coderef |
| 6 | Precedence issue with `die` in ScriptModule::call | Added parentheses |
| 7 | Duplicate `%tieinfo` declaration | Removed dead first declaration |
| 8 | `uname -i` removed from util-linux | Use `$cpu` from `uname -m` |
| 9 | `@_[0]` / `@args[0]` style | Changed to `$_[0]` / `$args[0]` |
| 10 | test-cf cygwin dead code | Removed |
| 11 | `run("yum clean all")` shell injection | Changed to `run("yum", "clean", "all")` |
| 12 | No TLS verification in GeturlLwp | Added `ssl_opts` with verify_hostname + SSL_verify_mode |

### Validation

| Check | Before | After |
|---|---|---|
| `perl -wc cf/bin/cf \| wc -l` | 21 | 6 |
| `cd cf/bin && perl -I. test-cf` | 116 ok | 130 ok, 0 failures |

Remaining 6 warnings are forward references (CheckFile, Tidy prototypes),
intentional `copy` redefinition, and intentional File::chmod package variable
sets. No real bug warnings remain.

### Regression tests added (14 new)

- Encode/Decode round-trip with safe and special characters (4 tests)
- MakeTOC called twice — verifies no stale closure data (4 tests)
- getos platform non-empty, no "unknown" (2 tests)
- gettemp returns valid path (1 test)
- initshellmodule emits correct shell script (2 tests)
- geturl file copy failure throws error (1 test)

### Design decisions flagged for principal (not fixed)

- **PERHOST path mismatch**: `LoadHostVars` reads `PERHOST/<host>.ini`,
  generated `init.sh` expects `PERHOST/<host>/host.ini`. Which layout is
  canonical?
- **Old-style module quote escaping**: `sprintf('my $%s = \'%s\';')` breaks
  on values containing single quotes. Fix requires changing interpolation
  mechanism.
- **`aidemgr` shell background**: `run('-sloppy_daemon', "aidemgr ... &")`
  uses shell `&` for backgrounding. Fixing requires fork/exec restructuring.
- **`account/cf.pl` Windows dead code**: Extensive Win32/cygwin code is now
  unreachable. Cleanup is module work stream.

---

## Module Port Unit (2025-12-23)

### Change

Ported `yumpkg` from old-style (`configure.pl`) to new-style (`cf.pl`).
All 5 modules now use the new-style contract. The old-style loading
mechanism in `cf/bin/cf` is retained for backward compatibility.

### Variable mapping (old → new)

| Old-style | New-style |
|---|---|
| `$name` (interpolated) | `$this_vars->{name} // "yumpkg"` |
| `$required` (interpolated) | `$this_vars->{required} // ""` |
| `$reltag` (interpolated) | `$this_vars->{reltag} // "__UNMANAGED"` |
| `$environ` (interpolated) | `$this_vars->{environ} // "centos"` |
| `$svc_account` (svc_* interpolated) | `get_module($this_vars->{svc_account} // "account")` |
| `$this_dir` | `$this_dir` (unchanged) |
| `$this_svc` | `$this_svc` (unchanged) |

### Validation

| Check | Result |
|---|---|
| `find cf/lib -name configure.pl` | 0 files |
| `find cf/lib -name cf.pl` | 5 files |
| Tests | 136 ok, 0 failures (6 new module port tests) |

### Files changed

- Deleted: `cf/lib/cf/yumpkg/configure.pl`
- Created: `cf/lib/cf/yumpkg/cf.pl`
- Modified: `cf/bin/test-cf` (6 new tests, plan 130→136)

---

## Brew Module Unit (2025-12-23)

### Change

Added `brew` module for macOS Homebrew package management and updated
`package` dispatcher to route macOS (darwin) to it.

### Files changed

- Created: `cf/lib/cf/brew/cf.pl` — new-style Homebrew module
- Modified: `cf/lib/cf/package/cf.pl` — added darwin→brew dispatch
- Modified: `cf/bin/test-cf` (8 new tests, plan 136→144)

### Brew module operations

| Operation | Description |
|---|---|
| `install` | Install formulae. `-pkg` prefix removes if installed. |
| `remove` | Explicit removal of installed formulae. |
| `is_installed` | Boolean: checks via `brew list` with Cellar mtime cache. |
| `configure` | Installs packages from `$this_vars->{required}` (colon-separated). |

### Design notes

- Cache invalidation uses Homebrew Cellar directory mtime (found via
  `brew --cellar`), since Homebrew has no single status file like dpkg/rpm.
- `remove` is defined explicitly (unlike aptpkg/yumpkg which handle removal
  via `install` with `-` prefix) because `package/cf.pl` calls
  `$svc_realpkg->remove()` directly.
- Casks (GUI applications) not yet supported — formulae only. Can be added
  later via `@` prefix or `--cask` option.
- Graceful degradation: if `brew` is not in PATH, `is_installed` returns
  false and `install`/`remove` will fail at the `run()` call.

### Validation

| Check | Result |
|---|---|
| Tests | 144 ok, 0 failures (8 new brew tests) |
| `perl -wc` warnings | 6 (unchanged) |
| Module count | 6 (account, aptpkg, brew, package, sysvinit, yumpkg) |

---

## Brew Module Review Fixes (2025-12-23)

### Fixes applied to brew/cf.pl

| # | Issue | Fix |
|---|---|---|
| 1 | `fileinfo()` cache never invalidated — mtime-based cache invalidation broken | Use `lstat()` directly to bypass engine cache |
| 2 | `_find_cellar` caches empty result permanently | Only cache non-empty results; re-check if empty |
| 3 | `undef` mtime for nonexistent Cellar causes warnings | `lstat` returns empty list → default mtime to 0 |
| 4 | Dead `$name` variable | Removed |

### Engine-level issues flagged for principal (NOT fixed)

**Issue A: `%file_info` cache never cleared** (`cf/bin/cf:1596`)
`GetFileInfo()` caches `Cf::FileInfo` objects forever. Any code using
`fileinfo($path)->mtime` for change detection gets stale data after the
first call. This affects `aptpkg/cf.pl:81` and `yumpkg/cf.pl` (both use
`fileinfo()->mtime` for cache invalidation). The brew module works around
this by using `lstat()` directly, but the engine-level bug remains.

*Proposed fix:* Clear `%file_info` in `PreSpawn()` or provide a
`ClearFileInfoCache()` API. Requires principal approval since it affects
the engine and all modules.

**Issue B: `read_command`/`ReadCommand` uses shell** (`cf/bin/cf:3290-3303`)
`read_command(@args)` joins arguments with spaces and passes to
`open(PIPE, "$command |")` which invokes the shell. Same injection class
as the `run()` single-string issue (fixed in commit `3e430b1`). Current
callers use fixed strings, but any future call with user-controlled data
would be vulnerable. Also has a 100KB output buffer limit.

*Proposed fix:* Rewrite `ReadCommand` to use `open(PIPE, "-|")` with
`exec(LIST)` (no shell), matching the pattern used in `GeturlCurl`.
Requires principal approval since it changes engine behavior.

### Validation

| Check | Result |
|---|---|
| Tests | 152 ok, 0 failures (8 new: 4 code inspection + 1 load + 2 functional + 1 plan adjustment) |
| Functional | Module loads, `is_installed()` returns false on Linux (no brew) |

---

## Q1/Q2: Add `remove` to aptpkg and yumpkg (2025-12-23)

### Problem

`package/cf.pl` calls `$svc_realpkg->remove(@packages)` but neither `aptpkg`
nor `yumpkg` defined a `remove` operation. This caused a crash on:
- `cf package:remove <pkg>` — direct call to nonexistent sub
- `cf package:configure` with `-pkg` in required list — calls `remove(@unwanted)`

### Fix

Added `remove` to both modules. Both filter to only installed packages,
then delegate to the existing install-with-`-`-prefix logic:

**aptpkg/cf.pl:**
```perl
sub remove {
    my ($o, @packages) = get_options({}, @_);
    my @to_remove = map { "-$_" } grep { is_installed($_) } @packages;
    return unless scalar(@to_remove);
    install('--', @to_remove);
}
```

**yumpkg/cf.pl:**
```perl
sub remove {
    my ($o, @packages) = get_options({}, @_);
    my @to_remove = map { "-$_" } grep { is_installed($_) } @packages;
    return unless scalar(@to_remove);
    RealInstall('--', @to_remove);
}
```

The `--` separator prevents `get_options` from parsing `-pkg` as an option.

### Validation

| Check | Result |
|---|---|
| Tests | 158 ok, 0 failures (6 new) |
| Functional | Both modules load, `remove` sub defined after load |

---

## Roadmap Update (2025-12-23)

Updated `ROADMAP.md` with:
- Completed items list (all work since bootstrap)
- Prioritized Action Items section (Q3-Q6, M1-M5, C1-C4)
- Updated Stream 3 status (module work partially complete)
- Added design decisions D6 (PERHOST path) and D7 (package:configure
  double-install) to Open Decisions

Remaining quick wins: Q3-Q6. Remaining module fixes: M1-M5.
Engine-level issues E1-E2 and design decisions D1-D7 await principal input.

---

## Rel Cleanup (2025-12-23)

### Change

Fixed 9 issues in `cf/bin/rel` (production tooling for playbook releases).
Created `cf/bin/test-rel` with 30 functional tests.

### Fixes

| # | Severity | Issue | Fix |
|---|---|---|---|
| 1 | Critical | Command injection via `Op_$cmd` | Whitelist: new\|clone\|tag\|sync\|lookup\|maintain |
| 2 | Critical | Error to stdout in `Op_lookup` | stderr + return 1 |
| 3 | Major | Non-atomic symlink in `Op_tag` | `ln -sf` instead of `rm` + `ln -s` |
| 4 | Major | Unquoted variables (~15 instances) | All quoted; spaced paths tested |
| 5 | Minor | Missing arg validation for `-d`/`-c` etc. | `[ -n "$1" ] \|\| Fail` after shift |
| 6 | Minor | Glob risk `rm -fr $subdir.*` | Explicit `$subdir` + `$subdir.num` |
| 7 | Minor | `ls` parsing fragile | Quoted + directory check added |
| 8 | Minor | `Age` unquoted, implicit undef | Quoted + `// 0` |
| 9 | Info | `set -e` + `grep` in `if` | Verified safe (no change) |

### Validation

| Check | Result |
|---|---|
| `sh -n cf/bin/rel` | Syntax OK |
| `sh test-rel` | 30 passed, 0 failed |
| `perl -I. test-cf` | 158 passed, 0 failed (unchanged) |
| Injection test | `rel 'new;id'` rejected |
| Spaced paths | `RELDIR="/tmp/my releases"` works |

---

## Quick Wins Q3-Q6 (2025-12-23)

### Changes

| Item | Change | File |
|---|---|---|
| Q3 | Explicit Darwin branch in `getos()` using `sw_vers` | `cf/bin/cf` |
| Q4 | `.gitignore` for macOS/Perl/editor artifacts | `.gitignore` (new) |
| Q5 | Forward declarations `sub CheckFile($%);` `sub Tidy($%);` | `cf/bin/cf` |
| Q6 | `no warnings 'once'` around File::chmod globals | `cf/bin/cf` |

### Validation

| Check | Before | After |
|---|---|---|
| `perl -wc cf/bin/cf \| wc -l` | 6 | **1** (only intentional `copy` redefinition) |
| Perl tests | 158 | **163** (5 new) |
| Rel tests | 30 | 30 (unchanged) |
