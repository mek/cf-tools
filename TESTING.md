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

`test-cf` runs 335 assertions (Test::More) covering core file operations:

- Session management (`GetSession`, old session cleanup)
- Flag management (`SetFlags`, `CF_FLAGS` environment export)
- Locking (`Cf::Lock` — acquisition, conflict, expiry, breaking,
  reused PIDs, entries from older versions, waiting, competing processes, other
  users' processes)
- `run()` — execution, dry-run, timeout, `-user` option (root only), commands
  that can't be started
- `file()` — mode setting, `File::chmod` symbolic modes
- `directory()` — creation, `-follow`/`-nofollow` link handling
- `fix()` — recursive mode/dirmode
- `makelink()` — symlink creation, convergence, parent creation
- Command line — accepted and refused commands, aliases, `all`, help list
- `read_command()` — large and empty output, failure
- `purge()` — obsolete checksum and backup entries
- `Backup()` — file and directory backup, permissions of backups
- `copy()` — mode, checksum convergence, dry-run, recursion, hardlink,
  softlink, delete, temp file conflict detection
- `rcopy()` — remote copy within tree, purge, perms, MD5 comparison and verify
- `IsExcluded()` — include/exclude glob patterns (14 assertions)
- `tidy()` — file removal, recursion limits, rmdir
- `setline()` — line update, prepend, convergence, multi-match error
- `writefile()` — create, update, convergence
- Permissions kept by `setline()`, `deletelines()` and `writefile()`
- `geturl()` — `file://` URL fetching
- `deletelines()` / `str_deletelines()` — line removal, mode, convergence
- `disable()` — log rotation, permission preservation
- `get_uname()` — uname retrieval and `CF_UNAME` export
- `fileinfo()` — file metadata (exist, type)
- `IsMount()` — mount point detection
- `touch()` — timestamp update, `-skipmissing`
- Logging — info log, session ID, undo log
- Checksums — internal/external comparison (requires `String::CRC::Cksum`),
  file names containing shell commands, and cache entries for relative paths

## What test-cf does NOT cover

- Module loading (`GetModule`, `LoadPerlMod`, `CallModule`)
- Any module behavior (account, aptpkg, package, sysvinit, yumpkg)
- The module loader's `eval` mechanism
- Old-style module variable interpolation
- `getos()` OS detection
- `BecomeUser()` privilege dropping by root (refusal without root is covered)
- `initshellmodule()` shell script generation
- Network operations (real URL fetching beyond `file://`)

## Root-dependent skips

Four tests skip unless running as root (uid 0):

- `run(), -user option` (test 14)
- `disable(), rotate preserve user` (test 92)
- `disable(), rotate preserve group` (test 93)
- `perms: root keeps the owner` (test 264)

## Optional dependency skips

- `File::chmod` — 5 tests skip if unavailable (symbolic mode tests)
- `String::CRC::Cksum` — 7 tests skip if unavailable (checksum comparison)

## Missing dependency failure mode

If `Test::More` is unavailable, the test script fails immediately with a
compile error. This is an `unverified` result, not a pass.

If `File::Temp` is unavailable, the test script fails at compile time.

## Current baseline (2025-12-23, Perl 5.42.3)

```
163 tests, 163 ok, 0 failures
15 skips: 3 "not root", 5 "no File::chmod", 7 "no String::CRC::Cksum"
```

Command: `cd cf/bin && perl -I. test-cf`

Tests 117-130: regression tests for bug fixes (Encode/Decode, MakeTOC
closures, getos, gettemp, initshellmodule, geturl).
Tests 131-136: module port verification (yumpkg cf.pl, no configure.pl).
Tests 137-144: brew module and package dispatcher verification.
Tests 145-152: brew module review fixes (lstat cache bypass, cellar retry,
dead code removal, functional module load and is_installed).
Tests 153-158: aptpkg/yumpkg remove operation (code inspection + functional
module load + sub definition verification).
Tests 159-163: quick wins Q3-Q6 (Darwin branch, forward declarations,
File::chmod warning suppression).

## Testing rel (cf/bin/test-rel)

`rel` is a POSIX sh script for release tree management. Tests are in
`cf/bin/test-rel` (41 functional tests):

```sh
cd cf/bin && sh test-rel
```

Covers: new, clone (hardlink verification), tag, lookup, sync, maintain,
command injection prevention, error message routing (stderr vs stdout),
paths with spaces, missing argument handling, retagging (the symlink moves to the new
release, with no stray link in the old one), and rejection of unknown releases.
Uses a scratch `RELDIR` — never touches real release trees.
