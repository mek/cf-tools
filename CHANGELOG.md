# Changelog

No public release has ever been made. This changelog begins at `Unreleased`.

## Unreleased

### Removed

- **`cfbuild`/`build.py` subsystem** — Deleted the four Python 2 `build.py`
  files (`account`, `aptpkg`, `sysvinit`, `yumpkg`). These were the only
  files referencing `cfbuild`. The config format they produced is preserved
  in `docs/config-format.md`. **Breaking:** the build engine is gone; a
  replacement is planned (see `ROADMAP.md`).

- **Windows administration support** — Removed all Windows-specific code
  from `cf/bin/cf`: 12 subs (registry operations, Cygwin path conversion),
  the `$is_win` flag, the `$is_root` Windows fudge, the Cygwin root
  heuristic, `getos` Windows branches, and related POD entries. **Breaking:**
  POSIX only (Linux, macOS, BSD). Windows/Cygwin is no longer supported.

### Changed

- **Fedora support in `package` and `yumpkg`**: `package` accepts `fedora` and
  `redhat`, and `yumpkg` works with dnf5 as well as yum and dnf4.
- `yumpkg` checks whether a group is installed whenever it is asked about one,
  not only if its own `required` setting has a group. Before, groups requested
  through `package` were installed again on each run, and never removed.
  Environment groups and hidden groups are recognized too.
- Documentation brought in line with the code. `docs/writing-modules.md` is now a
  complete guide. Added `CF_HOST`, the `cf-flags` file and all state files.
  Corrected: only a module's own `site.ini` is read, and `--include` and
  `--exclude` take globs, not regular expressions.
- **Only listed commands are accepted** (`cf/bin/cf`). **Breaking:** `cf` used
  to run any lower case function in its package, including ones imported from
  Perl such as `rmtree`, `mkpath` and `find`. Those ignore dry run, so
  `cf -n rmtree DIR` really deleted `DIR`. They are now refused with "bad
  command". `cf helpcommands` lists exactly what is accepted: it now includes
  `all`, `man` and the aliases, and no longer shows 22 functions that are only
  for modules and never worked as commands.
- `cf/bin/cf` reduced from 4,576 to 4,286 lines (net -290) after Windows
  removal.
- `perl -wc` warning count reduced from 23 to 21 (two "called too early"
  prototype warnings eliminated with the Cygwin root detection block).
- `README.md` rewritten with purpose, prerequisites, quick start, tree
  layout, and docs index.

### Fixed

- **Silent backup failure** (`cf/bin/cf`): `File::Copy::copy` failure in
  `Backup()` was silently ignored (string in void context). Now dies with
  an error message.
- **Silent file copy failure in `GeturlFile`** (`cf/bin/cf`): Same pattern.
  Copy failures now die instead of returning false success.
- **Regex false range in `Encode()`** (`cf/bin/cf`): `[^\w-\/\.]` had an
  invalid `\w-` range. Fixed to `[^\w\/.-]`.
- **Stale closure data in `MakeTOC`** (`cf/bin/cf`): Named sub `TocEntry`
  referenced outer lexicals, causing "will not stay shared" warnings and
  stale data on repeated calls. Converted to anonymous coderef.
- **`uname -i` dependency** (`cf/bin/cf`): Removed from modern util-linux.
  `getos()` now uses `$cpu` from `uname -m` for the platform string.
- **Command injection surface in `yumpkg`** (`cf/lib/cf/yumpkg/configure.pl`):
  `run("yum clean all")` passed a single string to `exec`, invoking the
  shell. Changed to `run("yum", "clean", "all")` (list form).
- **No TLS certificate verification** (`cf/bin/cf`): `GeturlLwp` now sets
  `ssl_opts` with `verify_hostname` and `SSL_verify_mode`.
- **`initshellmodule` duplicate variable declaration** (`cf/bin/cf`):
  Removed stray incomplete `my %vars =` line.
- **Precedence issue with `die`** (`cf/bin/cf`): Fixed parenthesization in
  `Cf::ScriptModule::call` error message.
- **Duplicate `%tieinfo` declaration** (`cf/bin/cf`): Removed dead first
  declaration.
- **Style fixes** (`cf/bin/cf`): `@_[0]` → `$_[0]`, `@args[0]` → `$args[0]`.
- **Dead cygwin code in tests** (`cf/bin/test-cf`): Removed.

### Changed

- **`yumpkg` module ported from old-style to new-style** —
  `cf/lib/cf/yumpkg/configure.pl` replaced with `cf/lib/cf/yumpkg/cf.pl`.
  All modules now use the new-style `cf.pl` contract (`$this_vars` hashref).
  The old-style `configure.pl` loading mechanism in `cf/bin/cf` is retained
  for backward compatibility. Config variable access changed from
  interpolated lexicals (`$required`, `$reltag`, `$environ`, `$svc_account`)
  to `$this_vars->{...}` lookups with defaults. Module references changed
  from `svc_*` interpolation to `get_module()` calls.

### Fixed

- **Quick wins Q3-Q6** (`cf/bin/cf`, `.gitignore`):
  - **Q3:** Added explicit Darwin branch to `getos()` — uses
    `sw_vers -productVersion` for macOS version and `uname -m` for CPU,
    instead of falling through to the generic `else` branch.
  - **Q4:** Added `.gitignore` for macOS (`.DS_Store`), editor backups,
    Perl artifacts, and CF runtime files.
  - **Q5:** Added forward declarations for `CheckFile($%)` and `Tidy($%)`
    — eliminates 2 "called too early to check prototype" warnings.
  - **Q6:** Added `no warnings 'once'` around `File::chmod::DEBUG/UMASK`
    assignments — eliminates 2 "used only once" warnings.
  - Warning count reduced from 6 to 1 (only intentional `copy`
    redefinition remains).
- **`cf/bin/rel` security and reliability fixes** — `rel` is production
  tooling used for playbook releases. Fixed 9 issues found during review:
  - **Command injection** (critical): `Op_$cmd` dispatched unsanitized
    operation names. `rel 'new;id'` would execute arbitrary commands.
    Added whitelist validation (new|clone|tag|sync|lookup|maintain).
  - **Error message to stdout** (critical): `Op_lookup` echoed "release
    does not exist" to stdout, contaminating `$(...)` capture and breaking
    `expr` in callers. Now sends to stderr and returns 1.
  - **Non-atomic symlink update** (major): `Op_tag` used `rm -f` + `ln -s`
    (two operations, tag missing between them). Changed to `ln -sf`, which
    introduced the regression fixed below.
  - **Unquoted variables** (major): ~15 instances fixed. Paths with spaces
    now work correctly (tested).
  - **Missing argument validation**: `-d`/`-c`/`--mindays`/`--mincount`
    with no argument caused bare `shift` failure. Now fail with clear
    error message.
  - **Glob risk in `rm -fr $subdir.*`**: Could match unintended files
    (e.g. `5.bak`). Now explicitly removes `$subdir` and `$subdir.num`.
  - **`ls` parsing**: Added directory check before processing entries.
  - **`Age` function**: Quoted argument, explicit `// 0` for nonexistent
    files.
- **Command execution through file names** (`cf/bin/cf`, critical): `MD5()`
  and `CksumInt()` used two-argument `open`, which runs a path ending in `|` as
  a shell command. `cf toc -field md5` or an MD5 copy of a directory containing
  such a file ran the command. Both now use three-argument `open`.
- **Stale lock could kill an unrelated process** (`cf/bin/cf`, critical): an
  expired lock was broken by killing whatever process had the recorded PID,
  even if the PID had been reused. Lock entries now also record when the
  holder started. If the PID was reused the lock is taken over and nothing is
  killed. If the holder can't be confirmed (such as an entry written by an
  older version) `cf` reports an error instead of killing it.
- **Editing a file reset its permissions** (`cf/bin/cf`): `setline`,
  `deletelines` and `writefile` replaced an existing file with one that had
  default permissions, so 0600 became 0644 and scripts lost their execute bit.
  They now keep the existing mode, plus the owner (as root) and group, unless
  told otherwise. If the group can't be kept, its extra access is dropped. The
  temporary and dry-run copies of the content are private too.
- **Backups could expose private files** (`cf/bin/cf`): a backup made by
  copying (files with several hard links, or a backup area on another
  filesystem) or with `tar` got default permissions. Copies now get the
  original's permissions and archives are 0600; both are private from creation.
  Backups that already exist are not changed.
- **Failed command could leave a second `cf` running** (`cf/bin/cf`): if the
  child forked by `run()` (or the `curl` fallback of `geturl`) could not start
  its command, change directory or switch user, its error could be caught by an
  `eval` in the calling code, and the child carried on with the parent's work.
  The child now always reports the problem and exits with status 127.
- **`run -user` ignored a failed switch** (`cf/bin/cf`): if `cf` was not
  allowed to become the user, the command ran as the current user and reported
  success. `BecomeUser()` now checks the resulting user and groups, and the
  command is not run if they are wrong. **Behavior change:** configurations
  that relied on this when run without root now fail. Naming the current user
  still works.
- **Waiting for a lock blocked everyone** (`cf/bin/cf`): a waiting process kept
  the shared lock file locked, so the holder could not release its lock, the
  wait always timed out, and every other `cf` needing any lock was stuck for up
  to `LOCK_WAIT` seconds. The file is now released between checks.
- **Locks of other users were ignored** (`cf/bin/cf`): without root, a holder
  that `cf` had no permission to signal was treated as gone and its lock taken
  over. It now counts as running. If its lock has expired but it can't be
  stopped, `cf` reports an error and leaves the lock alone.
- **`run -timeout` left its timer running** (`cf/bin/cf`): if the command failed
  before the timeout, the timer later killed `cf` itself. It is now always
  stopped. Also, `run` without `-timeout` no longer cancels a timer set by the
  calling code.
- **`purge` removed almost nothing** (`cf/bin/cf`): it deleted entries while
  looping over the database, which makes it skip the rest. Obsolete checksum and
  backup entries are now all removed. A leftover backup entry stopped `cf` from
  making a new backup of a file whose old backup had been deleted.
- **Checksum cache mixed up files** (`cf/bin/cf`): entries were stored under
  the path as given, so files with the same relative path in different
  directories shared one. With `-copytype cksum` a needed copy could be skipped.
  Entries now use absolute paths; `purge` removes old relative ones.
- **`account` could change the wrong user or group**
  (`cf/lib/cf/account/cf.pl`): names were used as regular expressions, so
  adding or deleting `john.doe` could replace or remove `johnxdoe` in
  `/etc/passwd`. Names are now matched exactly.
- **`read_command` failed on large output** (`cf/bin/cf`): it stopped reading
  after 100,000 bytes, which usually made the command fail. `yumpkg`, `aptpkg`
  and `brew` read the list of installed packages this way. There is no limit now.
- **MD5 `rcopy` never matched** (`cf/bin/cf`): digests from a table of contents
  were compared without decoding them. `rcopy -copytype md5` copied every file
  each time, and `-verify md5` always failed.
- **MD5 copy of an empty file crashed** (`cf/bin/cf`) if the destination did not
  exist yet, for `copy` and `rcopy`.
- **`yumpkg` had an outdated list of packages**: it was never refreshed with newer
  rpm database formats, and removed packages stayed in it.
- **`yumpkg` took available groups for installed** if no group was installed.
- **`geturl` made private files readable** (`cf/bin/cf`): a file it replaced got
  default permissions. It now keeps mode, owner and group, as `writefile` does, and
  the download is private until complete.
- **Hyphenated sections leaked settings** (`cf/bin/cf`): `[my-module]` in a host file
  was not seen as a section, so its settings went to the section before it. It now
  works for script modules. Perl modules can't have such a name, which is reported.
  Other malformed section lines are an error.
- **`yumpkg` saved a package list in a dry run**, which should change nothing.
- **`cf MODULE:FUNCTION` could run any code** (`cf/bin/cf`): the function part was
  evaluated as Perl, and engine functions that modules import, such as `run`, could
  be called through any module. Only functions that the module defines itself are
  accepted now. This also applies to `call_module` and `$module->operation()`.
- **Module names could be paths** (`cf/bin/cf`): `cf require ../dir` loaded and ran Perl
  code from outside the module directories. Names with a `/` are refused now.
- **`cf MODULE:FUNCTION` runs only operations** (`cf/bin/cf`): those shown by `cf
  helpmodcommands MODULE`, and no longer internal functions of a module.
  **Incompatible:** a module must register its operations with `string_op`,
  `boolean_op` or `null_op`, except `configure`. All modules here do so now, which
  also completes their lists. Calls between modules are not affected.
- **`CF_HOST` was remembered** (`cf/bin/cf`): using it once made later runs without it
  use that host's configuration too. It now applies only to the run it is set for. To
  name a machine permanently, put the name in the `host` file in `CF_VARDIR`.
- **`copy` and `rcopy` briefly exposed private files** (`cf/bin/cf`): others could read the
  temporary copy until its mode was set. It is private from the start now.
- **Failed `geturl` blocked the next try** (`cf/bin/cf`): it left a temporary file, which
  stopped others for 60 seconds.
- **Failed `copy` check blocked the next try** (`cf/bin/cf`): if `-verify` failed or the size
  changed, a temporary file was left, which stopped others for 60 seconds.
- **`run` hid why a command failed** (`cf/bin/cf`): it said "Died at ..." with a line number of
  `cf`. It now gives the exit status or signal.
- **`--log syslog:FACILITY` broke child processes** (`cf/bin/cf`): any `cf` started by `cf`
  failed with "unknown flag". Flag values with a `:` are now encoded in `CF_FLAGS`.
- **`read_command` and `run` don't use a shell** (`cf/bin/cf`): special characters in
  arguments could run other commands. Arguments are now passed exactly as given.
  `read_command` got a `-quiet` option, and reports the exit status on failure.
  **Incompatible:** a single string with pipes, redirects, quotes and so on is an
  error; use `sh -c` for those. Arguments with extra quotes for the shell now keep them.
- **Script modules are deprecated**: modules that are a `configure` script make changes by
  running `cf` commands, and `cf` should not run itself. They still work, with a
  warning. Use a Perl module, which can call the same functions directly.
- **Modules could change variables of the engine** (`cf/bin/cf`): using one of the same name
  without `my`, such as `$update`, could even turn off a dry run. Modules can't see them
  any more. **Incompatible:** a module that uses one, on purpose or not, fails to load.
- **License is GPL version 2 or later**, as the source headers say. `LICENSE` had the
  GPLv3 text.
- The project goes its own way from Martin Andrews' original, which the README credits.
- BSD is planned, not supported yet. The documentation said otherwise in places.
- Removed `$Id$` tags left over from CVS. Git tracks revisions.
- **One layout for host files**: `PERHOST/<host>.ini`. Script modules that load
  `$CF_SESSION/init.sh` also read `<module>/PERHOST/<host>/host.ini`. **Incompatible:**
  that file is not used any more, and gives a warning.
- Documented that `package` installs both its own `required` packages and those of the
  real package module. This was undecided, and is intended.
- **`aptpkg` missed packages listed with an architecture** (`cf/lib/cf/aptpkg/cf.pl`):
  `dpkg` lists many libraries as `NAME:ARCH`, such as `libc6:amd64`. They were installed
  again in every run, and never removed. Both `NAME` and `NAME:ARCH` work now. Another
  architecture than that of the system must be given.
- **AlmaLinux and Rocky Linux were not recognized** (`cf/bin/cf`): `getos` gave
  `redhat-unknown`. They are now `rhel` with their version, like CentOS.
  **Incompatible:** a module that checks for the name `redhat` there needs `rhel`.
- **Tests of symbolic modes never ran** (`cf/bin/test-cf`): five were skipped even with
  `File::chmod` installed.
- **New command `cf maint`** (`cf/bin/cf`): runs the `maint` operation of all modules set
  up for the host that have one.
- **`package:maint` updates packages**, so `cf maint` does on hosts with a `[package]`
  section. The setting `updates` can be `all` (default), `security` or `none`. `yumpkg`,
  `aptpkg` and `brew` got an operation `upgrade`, which it uses.
- **New module `temp`** (`cf/lib/cf/temp/cf.pl`): `cf maint` removes old files from the
  directories listed in its setting `dirs`. Nothing is listed by default.
- **`aptpkg` did not notice removed packages** (`cf/lib/cf/aptpkg/cf.pl`) until the next
  run, so installing one again in the same run did nothing.
- **`cf testmod NAME` tested nothing** (`cf/bin/cf`), and always succeeded. It now loads
  the given modules, and fails if one is broken or unknown.
- **Flags set to `0` were lost in child processes** (`cf/bin/cf`), which used the default
  or the setting in `cf-flags`. With a `cf-flags` file, all of `CF_FLAGS` was ignored: a
  `cf` started by `cf` made changes even in a dry run. `CF_FLAGS` now has all flags. **Incompatible:** a script that
  checks whether `CF_FLAGS` contains `DRYRUN` must look for `DRYRUN=1`, or use `cf updating`.
- **`rel` tag symlink never moved** (`cf/bin/rel`): regression from the
  `ln -sf` change above. `ln -sf` follows an existing link to a directory, so
  retagging left `TAG` on the old release and created a stray link inside it,
  while `TAG.num` was updated. The link is now replaced with `rename(2)`.
  Existing trees correct themselves the next time each tag is set; stray
  numeric links inside old releases are not removed.
- **`rel tag` accepted unknown releases** (`cf/bin/rel`): a mistyped name set
  the tag to release 0 and exited 0. It now fails with "release does not
  exist" and changes nothing.
- **`cf --help` exited with status 1** (`cf/bin/cf`): a successful help request
  used `Usage(1)`, the path for usage errors. `--help` and `-?` now exit 0; a
  bad command or no command still exits 1. Five regression tests in
  `cf/bin/test-cf`. Total: 610 Perl tests + 41 rel tests.
- **`setline` on an empty file left a blank line** (`cf/bin/cf`): adding a
  line to an empty file built `"" . "\n" . line`, giving a leading blank
  line, and `-prepend` gave a trailing one. An empty file now gets exactly
  the given line in both cases. Four regression tests in `cf/bin/test-cf`;
  all four failed before the fix. Total: 614 Perl tests + 41 rel tests.
- **`rel clone` of an unknown name created an empty release** (`cf/bin/rel`):
  `Op_lookup` returns 0 for an unknown tag name (so `sync` can start a first
  tree), and the clone command turned that into a new empty release with
  exit 0. Clone now fails with "release does not exist" before creating
  anything; `Op_clone` is unchanged, so `sync`'s first-tree bootstrap still
  works and is now pinned by tests. Five regression tests in
  `cf/bin/test-rel`. Total: 614 Perl tests + 46 rel tests.
- **`helpmodules` never showed `#BRIEF:` descriptions** (`cf/bin/cf`): the
  brief was read with `grep("^#BRIEF:", split(<FILE>))`, which never sees
  the file's lines, so every module printed an empty description. Now the
  lines are read directly, chomped, and the prefix stripped; modules
  without a `#BRIEF:` line still print an empty description. Three
  regression tests in `cf/bin/test-cf`. Note: no module in this repository
  has a `#BRIEF:` line yet, so real output is unchanged until modules add
  them. Total: 617 Perl tests + 46 rel tests.
- **Ubuntu was misreported as Debian** (`cf/bin/cf`, `cf/lib/cf/package/cf.pl`):
  on linux without `/etc/redhat-release`, `getos` read only
  `/etc/debian_version`, which on Ubuntu names the Debian release it is based
  on (`bookworm/sid`), so the OS came out as `debian-bookworm/sid`. Detection
  is now factored into `GetLinuxOS`, which also reads `/etc/os-release` and
  reports `ubuntu` with its own `VERSION_ID` when `ID=ubuntu`; Debian still
  reads `/etc/debian_version`, and `/etc/redhat-release` still takes
  precedence. `package` maps `ubuntu` to `aptpkg` so package operations keep
  working there. Tests use the real files from the official ubuntu:22.04 and
  debian:12 images; the M5 dispatcher test now expects the ubuntu mapping.
  Total: 621 Perl tests + 46 rel tests.
- **`#BRIEF:` descriptions added to all modules** (`cf/lib/cf/*/cf.pl`):
  every module now carries a one-line `#BRIEF:` description as its first
  line, drafted from its own header comments, so `cf helpmodules` shows
  real descriptions. Seven regression tests in `cf/bin/test-cf`, one per
  module. Total: 628 Perl tests + 46 rel tests.
- **Missing `remove` operation in `aptpkg` and `yumpkg`** — `package/cf.pl`
  calls `$svc_realpkg->remove()` but neither module defined it, causing a
  crash on `package:remove` and `package:configure` with unwanted packages.
  Both modules now define `remove` which filters to installed packages and
  delegates to the existing install-with-`-`-prefix logic.
- **Brew module review fixes** (`cf/lib/cf/brew/cf.pl`):
  - Cache invalidation now uses `lstat()` directly instead of `fileinfo()`
    (which caches forever in the engine and never sees mtime changes).
  - `_find_cellar` no longer caches empty results — detects brew installed
    later in the session.
  - Nonexistent Cellar directory defaults mtime to 0 (no undef warnings).
  - Removed dead `$name` variable.

### Added

- **`brew` module** (`cf/lib/cf/brew/cf.pl`) — Homebrew package management
  for macOS. Operations: `install` (with `-` prefix for removal), `remove`,
  `is_installed` (boolean), `configure`. Uses `brew install`/`uninstall`/
  `list` with Cellar mtime cache invalidation.
- **`package` dispatcher updated** — now routes `darwin` to the `brew`
  module, in addition to `rhel`→`yumpkg` and `debian`→`aptpkg`.
- 14 regression tests in `cf/bin/test-cf` covering the bug fixes above.
- 6 module port tests + 8 brew module tests + 8 brew review fix tests +
  6 remove operation tests. Total: 158 Perl tests.
- **`cf/bin/test-rel`** — 30 functional tests for the `rel` release tool
  covering new/clone/tag/sync/lookup/maintain, injection prevention,
  error handling, paths with spaces, and maintain behavior.
- 11 `test-rel` regression tests for retagging and unknown releases (30 → 41).
- 5 quick win verification tests (Q3-Q6). Total: 163 Perl tests + 30 rel tests.
- `AGENTS.md` — rules for AI agents working in this repository
- `ARCHITECTURE.md` — package structure, module contract, state layout
- `TESTING.md` — test documentation
- `ROADMAP.md` — planned work and open decisions
- `STATUS.md` — current status and verified results
- `CHANGELOG.md` — this file
- `docs/config-format.md` — configuration file format specification
- `docs/writing-modules.md` — module authoring guide (skeleton)

### Removed

- **Windows dead code in `account` module** (`cf/lib/cf/account/cf.pl`) —
  Removed ~125 lines of unreachable Windows/Cygwin code: the `$is_win`
  flag, `$os_class`, `$need_pwconv`, `require Win32::NetAdmin`, the
  cygwin `configure()` branch (Administrator root-account mapping), and
  the `IsLocalSid`/`WinGetMembers`/`WinSetMembers` subs with
  `$local_machine_sid` detection via `mkpasswd`. POSIX behavior
  unchanged: `pwconv` now runs unconditionally in the system-v/shadow
  branch, matching the previous always-true `$need_pwconv`. Completes
  the Windows-removal breaking change listed above (engine code was
  removed earlier; this was the last module holding Windows code).

### Fixed

- **Undeclared `%flags` in `account` module** — the removed
  `WinSetMembers` sub declared `my %flag` but used `%flags`. Inside the
  engine this did **not** break loading: `LoadPerlMod`'s string eval
  inherits Cf's file-scoped lexical `%flags` (`cf/bin/cf:135`), so the
  fragment compiled and `%flags` silently aliased the engine's modal
  flags hash (latent state corruption on the Windows-only path,
  unreachable on POSIX). Standalone strict compilation does fail on it.
  Found via a compile-only check plus an A/B eval probe; removed along
  with the Windows dead code above. (Corrects the initial M1 commit
  message, which described this as a load-breaking compile failure.)

### Added

- 14 regression tests for the account module cleanup (M1) in
  `cf/bin/test-cf`: 6 source-inspection checks that Windows code is
  gone, 7 checks that POSIX operations survive, 1 compile-only check
  (`perl -c` on the fragment — the module itself is not executed, per
  `AGENTS.md`). Total: 177 Perl tests + 30 rel tests.

### Fixed

- **`aidemgr` shell background in `yumpkg`** (`cf/lib/cf/yumpkg/cf.pl`) —
  `run('-sloppy_daemon', "aidemgr --nocheck reinit &")` passed a single
  string containing shell metacharacters to `exec`, which routes it
  through `/bin/sh` (same injection class as the fixed
  `run("yum clean all")`). Replaced with a direct `fork` plus list-form
  `exec('aidemgr', '--nocheck', 'reinit')` in the child (stdio
  disconnected to `/dev/null`); the parent deliberately does not wait,
  so aidemgr still runs in the background. Change logging preserved via
  `markchange`. No engine change; `run()`'s `-sloppy_daemon` option is
  now unused (this was its only caller) — engine cleanup proposed, not
  done. A plain list-form `run()` call was not sufficient: `run()`'s
  parent waits on `close(PIPE)`, which would block for the entire
  aidemgr reinit without the shell's intermediate exit.

### Added

- 5 regression tests for the aidemgr fix (M2) in `cf/bin/test-cf`
  (source inspection; yumpkg is not executed per `AGENTS.md`).
  Total: 182 Perl tests + 30 rel tests.

### Added

- 26 functional tests for the module loader (M3) in `cf/bin/test-cf`:
  `GetModule` (load, `Cf::ModuleWrap` wrap, cache identity via refaddr,
  unknown-module error), `LoadPerlMod` new-style (`$this_vars` plumbing
  from site.ini, argument pass-through, unknown-op error), old-style
  `configure.pl` (variable interpolation, `svc_` dependency loading,
  unknown-`svc_` skip for compile-only modules, invalid-name
  rejection), op registration (`GetModuleOps`, `OpResult`),
  `CallModule` dispatch (GetSession + GetModule + call), and
  `ScriptModule` (list-form script exec, non-zero exit error). All
  fixtures are scratch modules created by the test; no prohibited
  module is loaded or executed. Total: 208 Perl tests + 30 rel tests.

### Added

- 23 functional tests for `getos` and the `package` dispatcher (M4+M5)
  in `cf/bin/test-cf`. M4 (13): OS class/name/version/cpu detection
  cross-checked against ground truth (/etc/redhat-release,
  /etc/debian_version, `uname -m`), key consistency (os/all/platform),
  default key, unknown-key error, CF_OS export. M5 (10): adaptive
  functional dispatcher test plus dispatch-table and delegation source
  inspection. The M5 functional test exposed that `getos` detects
  `fedora` but `package/cf.pl` only maps rhel/debian/darwin, so
  `cf package:*` dies on Fedora — recorded as proposed item M6 in
  ROADMAP.md (not fixed; module behavior change needs principal
  approval). Total: 231 Perl tests + 30 rel tests (1 platform skip).

### Fixed

- **Last `perl -wc` warning: `copy` redefinition (C1)** (`cf/bin/cf`) —
  `use File::Copy;` imported File::Copy's `copy()` into package Cf,
  which cf's own config-copy operation (`sub copy`, the public module
  API) then redefined — hence "Subroutine copy redefined" under -w.
  Investigation showed all engine uses of File::Copy were already
  fully-qualified (`File::Copy::copy()` at three call sites) and
  nothing called the imported `copy()`/`move()` bare, so the import
  was changed to `use File::Copy qw();`: the module still loads, nothing
  is imported, and the shadowing (and the warning) is gone at the root
  rather than silenced. No behavior change — cf's `copy` operation and
  its export are untouched. Warning count: 1 → 0. Plus 3 regression
  tests. Total: 234 Perl tests + 30 rel tests.
