# Testing

## Running tests

```sh
cd cf/bin && perl -I. test-cf
```

The `-I.` is required because Perl 5.26+ removed `.` from `@INC`. The test
script does `do dirname($0)."/cf"` which resolves to a relative path.

Alternative with `prove`:

```sh
cd cf/bin && prove -I. test-cf
```

## What test-cf covers

`test-cf` (Test::More) covers:

- Session management (`GetSession`, old session cleanup)
- Flag management (`SetFlags`, `CF_FLAGS` environment export, special characters)
- Locking (`Cf::Lock` — acquisition, conflict, expiry, breaking,
  reused PIDs, entries from older versions, waiting, competing processes, other
  users' processes)
- `run()` — execution, failure messages, dry-run, timeout, `-user` option (root only), commands
  that can't be started
- `file()` — mode setting, `File::chmod` symbolic modes
- `directory()` — creation, `-follow`/`-nofollow` link handling
- `fix()` — recursive mode/dirmode
- `makelink()` — symlink creation, convergence, parent creation
- Command line — accepted and refused commands, aliases, `all`, help list
- `run()` and `read_command()` without a shell — exact arguments, refused strings
- `read_command()` — large and empty output, failure, `-quiet`
- `purge()` — obsolete checksum and backup entries
- `Backup()` — file and directory backup, permissions of backups
- `copy()` — mode, privacy of the temporary copy, retry after a failed check, checksum convergence, dry-run, recursion, hardlink,
  softlink, delete, temp file conflict detection
- `rcopy()` — remote copy within tree, purge, perms, MD5 comparison and verify
- `IsExcluded()` — include/exclude glob patterns (14 assertions)
- `tidy()` — file removal, recursion limits, rmdir
- `setline()` — line update, prepend, convergence, multi-match error
- `writefile()` — create, update, convergence
- Permissions kept by `setline()`, `deletelines()` and `writefile()`
- `geturl()` — `file://` URL fetching, permissions, retry after a failure
- `deletelines()` / `str_deletelines()` — line removal, mode, convergence
- `disable()` — log rotation, permission preservation
- `get_uname()` — uname retrieval and `CF_UNAME` export
- `fileinfo()` — file metadata (exist, type)
- `IsMount()` — mount point detection
- `touch()` — timestamp update, `-skipmissing`
- Module loading — `cf.pl`, `configure.pl` and script styles, caching, dispatch,
  registered operations, `initshellmodule()`
- `getos()` — values for this system, caching, `CF_OS` export
- `yumpkg` helpers — installed packages and groups, and group commands, with sample
  output of yum, dnf4 and dnf5 (no real commands are run)
- `package` — order in which it handles both lists of packages
- Module scope — variables of the engine are not visible
- Script modules — deprecation warning, settings from `init.sh`
- `temp` — which files are removed, links and replaced directories, refused settings
- `package:maint` and `upgrade` — commands and settings, with fakes
- `testmod` — given modules, or all
- `maint` — which modules run, failures, dry run, and the lock shared with `all`
- Module names — paths are refused
- Module operations — only registered ones run, and each module registers its own
- `MODULE:FUNCTION` — results, and refusal of code and imported functions
- `CF_HOST` — used for one run, not saved
- Host file — section names, valid and malformed
- Logging — info log, session ID, undo log
- Checksums — internal/external comparison (requires `String::CRC::Cksum`),
  file names containing shell commands, and cache entries for relative paths

## What test-cf does NOT cover

- Operations of the modules. `account`, `aptpkg`, `yumpkg` and `sysvinit` are only
  checked by compiling them, inspecting their source, or running single extracted
  functions, as `AGENTS.md` prohibits executing them. `brew` is loaded, and
  `package` is loaded where the OS is supported
- `getos()` on systems other than the one running the tests, except for reading
  `/etc/redhat-release` of several systems
- `BecomeUser()` privilege dropping by root (refusal without root is covered)
- Network operations (real URL fetching beyond `file://`)

- The `BerkeleyDB` database backend, unless that module is installed
- macOS and BSD: all recorded runs are on Linux

## Root-dependent skips

Four tests skip unless running as root (uid 0):

- `run(), -user option`
- `disable(), rotate preserve user`
- `disable(), rotate preserve group`
- `perms: root keeps the owner`

As root, six others skip instead: they need a user without special rights, or a second
group. The suite passes as root on Fedora 44, AlmaLinux 9.9 and Ubuntu 22.04, tested in
containers. `File::chmod` and `String::CRC::Cksum` were installed on Ubuntu.

## Optional dependency skips

- `File::chmod` — 6 tests skip if unavailable (symbolic mode tests)
- `String::CRC::Cksum` — 7 tests skip if unavailable (checksum comparison)

## Missing dependency failure mode

If `Test::More` is unavailable, the test script fails immediately with a
compile error. This is an `unverified` result, not a pass.

If `File::Temp` or `Time::HiRes` is unavailable, the test script fails at compile time.
Both come with Perl, but some systems package them separately. On a minimal AlmaLinux,
RHEL or Fedora, `dnf install perl` installs all of them. `test-rel` needs `rsync`.

## Current baseline (2026-12-25, Perl 5.42.3, Fedora 44)

```
600 tests, 600 ok, 0 failures
18 skips: 4 "not root", 6 "no File::chmod", 7 "no String::CRC::Cksum",
          1 "not a debian platform"
```

The suite takes about half a minute, mostly waiting for locks and timeouts. When
adding tests, update the plan at the top of `test-cf` and this baseline.

## Testing rel (cf/bin/test-rel)

`rel` is a POSIX sh script for release tree management. Tests are in
`cf/bin/test-rel` (41 functional tests):

```sh
cd cf/bin && sh test-rel
```

Covers: new, clone (hardlink verification), tag, lookup, sync, maintain,
command injection prevention, error message routing (stderr vs stdout),
paths with spaces, missing argument handling, retagging (the symlink moves to
the new release, with no stray link in the old one), and rejection of unknown
releases.
Uses a scratch `RELDIR` — never touches real release trees.
