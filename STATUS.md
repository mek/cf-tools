# Status

Last updated: 2026-12-30

---

## Commit record (2026-12-30) — latest unit

The five units below are committed on `dev` as (oldest first):
`f8ffa94` setline (ticket `5dd2c92c`), `38d5f0d` rel clone (`1bc0d409`),
`515706b` helpmodules (`37cde6c5`), `b89eedc` Ubuntu getos (`245f35fb`),
`10ce588` #BRIEF: descriptions (`3757814d`). Their sections below were
written while the changes were still uncommitted; push status is tracked
on the tracker's `Handoff/cf-tools` page.

---

## Module #BRIEF: descriptions (2026-12-30)

**Authorization:** principal asked to draft the missing #BRIEF: messages;
ticket `3757814d` (created for this unit). Work on `dev`, uncommitted; no
push. The four units below are also still uncommitted.

**Done:** every module in `cf/lib/cf/` now carries a one-line `#BRIEF:`
description as its first line, drafted from the module's own header
comments. `cf helpmodules` shows them. Seven regression tests in
`cf/bin/test-cf` (plan 621 → 628), one per module.

**Evidence:**
- Before: all seven new tests failed (empty descriptions).
- After: `cd cf/bin && perl -I. test-cf` 628 ok, 0 failures;
  `cd cf/bin && sh test-rel` 46 passed, 0 failed; `perl -wc cf/bin/cf`
  0 warnings. Manual `cf helpmodules` lists all seven modules with their
  descriptions.

**Drafted texts** (principal to review; changes are uncommitted):
- account: Manage local user accounts and groups
- aptpkg: Manage packages with apt and dpkg (Debian and Ubuntu)
- brew: Manage packages with Homebrew on macOS
- package: Dispatch package operations to the OS package module
- sysvinit: Control system services through SysV init scripts
- temp: Remove old files from temporary directories
- yumpkg: Manage packages with yum and dnf (Fedora, RHEL and clones)

**Next (proposed):** _checksum lock; CI needs push sign-off, yumpkg reltag
needs a container-test exception.

---

## Ubuntu getos detection (2026-12-30)

**Authorization:** principal asked to continue with Ubuntu getos; ticket
`245f35fb`. Work on `dev`, uncommitted; no push. The setline, rel clone and
helpmodules units below are also still uncommitted.

**Done:** on linux without `/etc/redhat-release`, `getos` read only
`/etc/debian_version`, so Ubuntu was reported as `debian-bookworm/sid` (the
Debian release it is based on). Detection is now factored into `GetLinuxOS`,
which also reads `/etc/os-release` and reports `ubuntu` with its own
`VERSION_ID` when `ID=ubuntu`; Debian still reads `/etc/debian_version` and
`/etc/redhat-release` still takes precedence. `package` maps `ubuntu` to
`aptpkg` (without this, package would die on Ubuntu). Four regression tests
use the real files from the official ubuntu:22.04 and debian:12 images
(fetched with docker); the M5 dispatcher test now expects the ubuntu mapping.
`docs/writing-modules.md` notes the ubuntu name.

**Evidence:**
- Before the fix: the four new getos tests and the updated M5 test failed
  (5 of 621 planned). The misreporting itself follows from the old code,
  which read only `/etc/debian_version`.
- After: `cd cf/bin && perl -I. test-cf` 621 ok, 0 failures;
  `cd cf/bin && sh test-rel` 46 passed, 0 failed; `perl -wc cf/bin/cf`
  0 warnings. Live check on this Fedora 45 host: `cf getos` still reports
  name=fedora, version=45, os=fedora-45, platform=fedora-45-x86_64, matching
  /etc/redhat-release. One test fixture bug found and fixed along the way
  (RealWriteFile adds its own trailing newline).

**Not verified:** end-to-end on a real Ubuntu system (this host is Fedora).
Proposed: run `cf getos` in a disposable ubuntu:22.04 container, which needs
the principal's exception to AGENTS.md (cf as root), as earlier container
units did. Other Debian derivatives (Mint, Pop!_OS) still report as debian —
unchanged behavior, possible future tickets.

**Next (proposed):** _checksum lock; CI needs push sign-off, yumpkg reltag
needs a container-test exception.

---

## `helpmodules` descriptions (2026-12-30)

**Authorization:** principal chose "continue directly"; ticket `37cde6c5`.
Work on `dev`, uncommitted; no push. The setline and rel clone units below
are also still uncommitted.

**Done:** `helpmodules` read briefs with `grep("^#BRIEF:", split(<FILE>))`,
which never sees the file's lines, so every module printed an empty
description even with a `#BRIEF:` line. Now the lines are read directly,
chomped, and the prefix stripped; modules without `#BRIEF:` still print an
empty description. Three regression tests in `cf/bin/test-cf` (plan 614 →
617).

**Evidence:**
- Before the fix: reproduced manually (`mymod - ` with empty description
  despite `#BRIEF: test module brief`); a Perl one-liner confirmed
  `split(<FILE>)` yields undef; new test 615 failed, the other two new
  tests passed.
- After: `cd cf/bin && perl -I. test-cf` 617 ok, 0 failures;
  `cd cf/bin && sh test-rel` 46 passed, 0 failed; `perl -wc cf/bin/cf`
  0 warnings. Manual: `mymod - test module brief` (single newline),
  `plainmod - ` unchanged.

**Open:** no module in this repository has a `#BRIEF:` line (checked all of
git history), so real `cf helpmodules` output is unchanged until modules
add them. Proposed: draft `#BRIEF:` lines for the modules, pending the
principal's approval of the texts.

**Next (proposed):** Ubuntu getos, _checksum lock; CI needs push sign-off,
yumpkg reltag needs a container-test exception.

---

## `rel clone` of an unknown name (2026-12-30)

**Authorization:** principal chose "continue with rel clone next"; ticket
`1bc0d409`. Work on `dev`, uncommitted; no push. The setline unit below is
also still uncommitted.

**Done:** `rel clone <unknown tag>` called `Op_lookup`, which returns 0 for
an unknown tag name (needed by `sync` to start a first tree), and created
a new empty release with exit 0. The clone command now checks that the
source release exists and fails with "release does not exist" before
creating anything. `Op_clone` itself is unchanged, so `sync`'s bootstrap
still works. Five regression tests in `cf/bin/test-rel` (plan 41 → 46),
two of which pin the sync bootstrap.

**Evidence:**
- Before the fix: reproduced manually (`clone nosuchtag` created empty
  release 2, exit 0); the three new clone tests failed (exit 0, no stderr
  message, release dir + log line created); the two sync bootstrap tests
  passed.
- After: `cd cf/bin && sh test-rel` 46 passed, 0 failed;
  `cd cf/bin && perl -I. test-cf` 614 ok, 0 failures; `sh -n rel` OK.
  Manual: clone nosuchtag exit 1, clone 99 exit 1, clone 1 and clone
  current work, sync bootstrap on a fresh tree works.

**Not verified:** shells other than this machine's `sh` (as with the rest
of `rel`).

**Next (proposed):** helpmodules, Ubuntu getos, _checksum lock; CI needs
push sign-off, yumpkg reltag needs a container-test exception.

---

## `setline` on an empty file (2026-12-30)

**Authorization:** principal asked to work through the remaining tickets;
this unit is ticket `5dd2c92c`. Work on `dev`, uncommitted; no push.

**Done:** `StrSetLine` built the new content of an empty file as
`"\n" . $line` (append) or `"$line\n" . ""` (prepend), so `setline` on an
empty file left a leading blank line, and `-prepend` a trailing one. An
empty file now gets exactly the given line in both cases. Four regression
tests added to `cf/bin/test-cf` (plan 610 → 614).

**Evidence:**
- Before the fix: new tests 78-81 failed (got `"\nbar=0"`, `"\nbar=0\n"`,
  `"my=none\n"`, `"my=none\n\n"`); the other 610 passed.
- After: `cd cf/bin && perl -I. test-cf` 614 ok, 0 failures;
  `cd cf/bin && sh test-rel` 41 passed, 0 failed; `perl -wc cf/bin/cf`
  0 warnings.

**Not verified:** nothing platform-specific; string handling only.

**Next (proposed):** the remaining six tickets; CI needs push sign-off for
the workflow file, yumpkg reltag needs a container-test exception.

---

## `cf --help` exit status (2026-12-30)

**Authorization:** principal picked ticket `23cadb77` ("cf --help exits with
status 1") from the eight tickets created this session on the tracker. Work
done on `dev`, uncommitted; no push.

**Done:** `cf --help` and `cf -?` called `Usage(1)`, the usage-error path, so a
successful help request exited 1. They now call `Usage(0)`. A bad command or
no command still exits 1. Five regression tests added to `cf/bin/test-cf`
(plan 605 → 610).

**Evidence:**
- Before the fix: `cf --help` exited 1 (reproduced with scratch
  `CF_VARDIR`/`CF_PATH`); new tests 606 and 608 failed, the other 608 passed.
- After: `cd cf/bin && perl -I. test-cf` 610 ok, 0 failures;
  `cd cf/bin && sh test-rel` 41 passed, 0 failed; `perl -wc cf/bin/cf`
  0 warnings. Manual: `--help` 0, `-?` 0, bad command 1, no command 1.

**Not verified:** nothing platform-specific; the change is exit-code only.
Usage text still goes to stderr (unchanged, outside the ticket's scope).

**Next (proposed):** the remaining seven tickets; C3 (CI) needs push
sign-off, the yumpkg reltag ticket needs a container-test exception.

---

## Session Handoff (2026-12-26)

### Declaration (Intent & Authorization)

**Objective (session):** set up the `cf-tools` subsystem on the `mek-tracker`
Fossil tracker, as the principal asked, following the new `TRACKER.md`.
**Authorization:** tracker wiki writes and this `STATUS.md` update. No commit,
push, ticket creation or ticket status change was requested or made.

### Assertive (Verified State)

- `server_info` on the `mek-tracker` MCP server: repository
  `/home/mek/FOSSIL/mek-tracker.fossil`, fossil-mcp 0.5.0, Fossil 2.28, user
  `dent42`. This is the tracker `TRACKER.md` names; it is the only tracker
  connector available.
- The tracker was empty: `wiki_list` returned no pages, `wiki_read` found no
  `Home`, `Project/cf-tools` or `Handoff/cf-tools`, and `ticket_list` /
  `ticket_ready` returned no tickets.
- Created `Project/cf-tools` (purpose, location, build/test, conventions,
  links), `Handoff/cf-tools`, and the session log
  `Session/cf-tools/Session-2026-12-26-1657`.
- The principal confirmed the tracker home page is `Mek Tracker`; added a
  `Subsystems` list on it linking to `Project/cf-tools` via an explicit
  `/wiki?name=...` URL (markdown shortcut brackets do not render as links;
  verified with `fossil test-markdown-render` on Fossil 2.28).
- `TRACKER.md` corrected with the principal: the home page is `Mek Tracker`
  (not `Home`), the working-copy check uses git commands (the repo is git,
  only the tracker is Fossil), tracker operations go through the MCP tools
  only, and wiki links need explicit `/wiki?name=...` URLs.
- Working copy at session start: `dev` in sync with `origin/dev` at `fbf57dc`;
  uncommitted `AGENTS.md` modification and untracked `TRACKER.md`,
  `BOOTSTRAP.md`, `BUILD.md`, all dated 2026-12-26 (the principal's
  tracker-setup edits). Still uncommitted; this session did not touch them.

### Directive (Next Bounded Step)

**Recommended (proposed, not approved):** the principal opens the first
`cf-tools` tickets, or asks an agent to draft them with `ticket_create`
(type, `subsystem: cf-tools`, checkable acceptance criteria); work is then
picked with `ticket_ready`. Open question for the principal: whether to write
shared conventions on the tracker home page (`Mek Tracker`), which now lists
the subsystems.

### Expressive (Risks & Drift)

- `TRACKER.md` and the `AGENTS.md` pointer to it are uncommitted; a partial
  commit would separate the tracker rules from the repo that follows them.
- Session logs and the hand-off now live on the tracker (`TRACKER.md`); this
  file remains the repo's canonical status per `AGENTS.md`.

### Commissive (Durable Obligations)

- Keep `Project/cf-tools`, `Handoff/cf-tools` and the `Session/cf-tools/`
  pages current per `TRACKER.md`; agents set tickets to `Review` with
  evidence, people close them.

## Session Handoff (2026-12-25)

Start here. The sections below have the details of each unit, newest first.

### Declaration (Intent & Authorization)

**Objective (session):** audit the repository, fix what it found, settle the open
decisions, and add `cf maint`.
**Authorization:** principal approved each unit and each push. Three units ran modules in
temporary containers, each as an approved exception to `AGENTS.md`. That does not carry
over: ask again next time.

### Assertive (Verified State)

49 commits on `dev` after `3534a48`, up to `48bc154`, all pushed to `origin/dev`. This
handoff is one more commit, which is local. `master` is unchanged, 72 commits behind
`origin/dev`: principal decided to stay on `dev` for now.

| Metric | Session start | Now |
|---|---|---|
| Perl tests | 234 | **605** (0 failures) |
| Rel tests | 30 | **41** (0 failures) |
| `perl -wc` warnings | 0 | **0** |
| Open decisions | 7, and engine issues A to C | **none** |

**Done, in short:**
- Fixed all critical and high findings of the audit and most others: code execution
  through file names and arguments, killing unrelated processes, lost permissions, dry
  runs that made changes, locking, and backups readable by others.
- `cf` runs only its listed commands and registered module operations, and never uses a
  shell. Script modules are deprecated.
- `package` works on Fedora, AlmaLinux and Ubuntu, tested with real packages.
- Decided: GPL version 2 or later, own project with credit to Martin Andrews, name stays
  `cf`, BSD later.
- New: `cf maint`, `package:maint` and the `temp` module.

**Validation commands (all pass):**
```sh
perl -wc cf/bin/cf                       # 0 warnings
cd cf/bin && perl -I. test-cf            # 605 ok, 0 failures
cd cf/bin && sh test-rel                 # 41 passed, 0 failed
```

**Not verified:** `aptpkg` with real packages since `4609627`; `account`, `sysvinit` and
`brew` operations; AIDE; `reltag`; RHEL and Rocky Linux; the BerkeleyDB backend; macOS and
BSD. Containers or machines with those would verify them.

### Directive (Next Bounded Step)

**Recommended (proposed, not approved):** C3, run both test suites on GitHub for every push
to `dev`, on Ubuntu, Fedora and AlmaLinux, and on macOS without blocking anything.
Acceptance: `test-cf` and `test-rel` pass on the three Linux systems. It needs approval to
push, as it only runs on GitHub.
**Alternatives:** known issues in `ROADMAP.md`, updating `master`, or a first release.

**Awaiting principal decisions:** none in `ROADMAP.md`. When to update `master` is open.

### Expressive (Risks & Drift)

- **`master` still has the old code**, with the security problems fixed on `dev`, and the
  GPLv3 text.
- **Incompatible changes** are marked as such in `CHANGELOG.md`. Check external modules
  and scripts against them before updating hosts.
- **Hosts with a `[package]` section:** `cf maint` updates all packages, unless `updates`
  is set to `security` or `none`.
- **Tests of `temp`:** never run its `maint` on directories outside of the scratch
  directory. The tests change the clock, so any file would look old. Test refused
  directories with `configure`, which can't remove anything.
- **No CI:** tests are run by hand.
- **Housekeeping for principal**, all from before this session: `BOOTSTRAP.md` is
  untracked; worktree `/tmp/cf-baseline`; branch `backup/pre-trailer-removal`.

### Commissive (Durable Obligations)

**Completed:** documentation is current as of this commit.
**Outstanding:** none. Everything else is `proposed` in `ROADMAP.md`.

**Suggested next prompt:** "Continue from the STATUS.md handoff. Push the handoff commit if
it is still local, then set up the GitHub tests (C3)."

---

## Three known issues fixed (2026-12-25) — latest unit

**Authorization:** principal approved fixing these with regression tests. One commit
each on `dev`, pushed with approval.

- `aptpkg` forgets packages that it removed, so one can be installed again in the same run.
- `cf testmod NAME` checks that module. It did nothing before.
- Flags set to `0`, such as `LOCK_WAIT=0`, reach child processes. Found on the way and
  fixed: with a `cf-flags` file, `CF_FLAGS` was ignored, so children made changes in a dry
  run.

**Evidence:** `perl -I. test-cf` 605 ok, 0 failures. With the old code 11 of them fail.
Two of those are existing tests that expected flags of `0` to be missing from `CF_FLAGS`, and
were changed. `sh test-rel` 41 passed; `perl -wc cf/bin/cf` 0 warnings.

**Not verified:** `aptpkg` with real packages after this change. Only its functions were
tested, with fakes.

**Next (proposed):** other known issues in `ROADMAP.md`, or automatic tests on GitHub (C3).

---

## Maintenance: package updates and temporary files (2026-12-25)

**Authorization:** principal approved both, the container test below as an exception to
`AGENTS.md`, and pushing if it passes. One commit each on `dev`.

- **`package:maint`** updates installed packages. Setting `updates`: `all` (default),
  `security` (`yumpkg` only) or `none`. The real modules have a new operation `upgrade`,
  but no `maint`, so a host that uses both is updated once.
- **New module `temp`** removes old files from listed directories. It does not follow
  links, also not if a directory is replaced by one while it runs. It does not use
  `tidy`, which goes by path and keeps a backup of everything it removes.

**Evidence:** `perl -I. test-cf` 591 ok, 0 failures; `sh test-rel` 41 passed;
`perl -wc cf/bin/cf` 0 warnings. Without the check for replaced directories three of the
tests fail. `cf maint` with a real `[temp]` section was run on scratch files.

**Real updates** in temporary containers of Fedora 44, AlmaLinux 9.9 and Ubuntu 22.04, as
root, with updates pending: `cf maint` installed all of them, and repeating it changed
nothing. `none`, wrong values and dry runs changed nothing. `security` installed all
security updates and left others on Fedora and AlmaLinux, and is refused on Ubuntu. There, a
changed configuration file was kept. The test suites pass as root on all three. The
`account` module was replaced by an empty one.

**Not verified:** AIDE, RHEL and Rocky Linux, `brew`, macOS and BSD.

**Next (proposed):** the known issues in `ROADMAP.md`.

---

## New command: cf maint (2026-12-25)

**Authorization:** principal asked for it. One commit on `dev`, pushed with approval.

**Done:** `cf maint` runs the `maint` operation of every module set up for the host that
has one, as `cf all` does for `configure`. Both use the same lock. `maint` needs no
registration. Script modules are skipped.

**Evidence:** `perl -I. test-cf` 550 ok, 0 failures. 13 of the 16 new tests fail with the
old code, the others confirm existing behavior. `sh test-rel` 41 passed. `perl -wc cf/bin/cf`
0 warnings.

**Next:** `package:maint` and a `temp` module, done in the unit above.

---

## Findings of the container tests (2026-12-25)

**Authorization:** principal approved running `yumpkg`, `aptpkg` and the test suite as
root in temporary containers, an exception to `AGENTS.md`, and then fixing the four
findings. One commit each on `dev`, pushed with approval.

- `aptpkg` missed packages that `dpkg` lists as `NAME:ARCH`.
- `getos` did not recognize AlmaLinux and Rocky Linux. They are `rhel` now.
- Five tests of symbolic modes never ran.
- `TESTING.md` lists what a minimal system needs for the tests.

**Evidence:**
- Host: `perl -I. test-cf` 534 ok, 0 failures; `sh test-rel` 41 passed; `perl -wc cf/bin/cf`
  0 warnings. With the old code 12 of the tests fail.
- As root on AlmaLinux 9.9 and Ubuntu 22.04: 534 ok, 0 failures; `test-rel` 41 passed.
- Real installs, removals, repeated and dry runs of packages on both, and of a group on
  AlmaLinux, are correct. The `account` module was replaced by an empty one.
- Before these fixes, on Fedora 44 as root: 521 ok, and packages and groups correct.

**Not verified:** Rocky Linux (only the text of its release file), `account` and
`sysvinit`, `reltag`, macOS and BSD.

**Next:** principal decided to stay on `dev`; `master` is not updated for now.

---

## Decisions D1, D2, D3 and D5 (2026-12-25)

**Authorization:** principal decided all four. Three commits on `dev`, pushed
with approval.

- **D1:** GPL version 2 or later. `LICENSE` now has the GPLv2 text instead of GPLv3.
- **D2:** the project goes its own way, and credits Martin Andrews in the README.
- **D3:** the name stays `cf`.
- **D5:** BSD is planned for later. `ROADMAP.md` lists how to keep that easy.

**Evidence:** `LICENSE` is identical to `cf/bin/COPYING`. Documentation only, no code
changed: `perl -I. test-cf` 521 ok, 0 failures; `sh test-rel` 41 passed.

**To know:** Martin Andrews chose GPLv3 for the repository in 2016. The reasons why GPLv2
or later still applies to the code are in `ROADMAP.md`. This is not legal advice.

**Next (proposed):** known issues in `ROADMAP.md`, or a first release.

---

## Decisions D4, D6 and D7 (2026-12-25)

**Authorization:** principal decided these as proposed. One commit each on `dev`, pushed
with approval.

- **D4:** `$Id$` tags removed from 9 files.
- **D6:** `PERHOST/<host>.ini` is the only layout. The other file, which only script modules
  read through `init.sh`, is ignored with a warning.
- **D7:** `package` installing two lists is intended. Documented, no change in behavior.

**Evidence:** `perl -I. test-cf` 521 ok, 0 failures; `sh test-rel` 41 passed;
`perl -wc cf/bin/cf` 0 warnings.

**Next (proposed):** decisions D1 (license), D2 (upstream), D3 (name) and D5 (BSD).

---

## Modules can't see engine variables (2026-12-25)

**Authorization:** principal approved fixing engine issue C with regression tests. One
commit on `dev`, pushed with approval.

**Done:** a module that used an engine variable, such as `$update`, without declaring its
own changed the state of the engine. That could turn off a dry run. Such a module now
fails to load. None of the modules here does this.

**Evidence:** `perl -I. test-cf` 515 ok, 0 failures; the new tests against the old
code: 10 failures,
and the last one can't run there. `sh test-rel` 41 passed; `perl -wc cf/bin/cf` 0 warnings. All six
modules compile without the engine's variables.

**Next (proposed):** principal decisions D1-D7, or the known issues in `ROADMAP.md`.

---

## No shell, script modules deprecated (2026-12-25)

**Authorization:** principal approved both changes with regression tests, and decided
that `cf` should not run `cf` commands. One commit each on `dev`, pushed with approval.

**Done:**
- `read_command` and `run` never use a shell (engine issue B, also known as E2).
  `aptpkg` and `yumpkg` no longer rely on one.
- Modules that are scripts show a deprecation warning.

**Incompatible:** external modules that pass pipes, redirects or quoting for a shell must
be changed. In a single string that is an error; in separate arguments it can't be
detected.

**Evidence:** `perl -I. test-cf` 500 ok, 0 failures; the new tests against the old
code: 24 failures. Two older tests were adapted: one had quotes for the shell, and one
expected no warning. `sh test-rel` 41 passed; `perl -wc cf/bin/cf` 0 warnings.
The new way to read the package list gives the same result as the old pipeline with
real `dpkg` output from Ubuntu 22.04. The `yumpkg` queries were checked with the real
`rpm` and dnf5 on Fedora 44.

**Not verified:** `aptpkg` and `yumpkg` were not run as a whole after this change.

**Next (proposed):** decide on engine issue C, modules overwriting engine variables.

---

## copy retry, run errors, syslog facility (2026-12-25)

**Authorization:** principal approved these three fixes with regression tests. One
commit each on `dev`, pushed with approval.

| Bug | Fix |
|---|---|
| A `copy` that failed its check left a temporary file, blocking another try for 60 seconds | Removed on failure |
| `run` reported a failed command as "Died at ..." | Reports the exit status or signal |
| `--log syslog:FACILITY` made `cf` commands started by `cf` fail | Encode `:` and `%` in `CF_FLAGS` |

**Evidence:** `perl -I. test-cf` 474 ok, 0 failures; the new tests against the old
code: 11 failures. `sh test-rel` 41 passed; `perl -wc cf/bin/cf` 0 warnings.

**Not verified:** the syslog tests use a replacement for `Sys::Syslog`, so what arrives
in a real system log was not checked.

**Next (proposed):** decide E2, whether `read_command` should stop using a shell.

---

## CF_HOST, private copies, geturl retry (2026-12-25)

**Authorization:** principal approved these three fixes with regression tests. One
commit each on `dev`, pushed with approval.

| Bug | Fix |
|---|---|
| `CF_HOST` was saved, so later runs used the wrong host's configuration | Applies to one run. The `host` file is only written with the system's own name |
| Temporary copy made by `copy` and `rcopy` was readable by others | Private until its final mode is set |
| Failed `geturl` left a temporary file, blocking another try for 60 seconds | Removed on failure |

A wrong name that an older version saved stays in the `host` file until edited.

**Evidence:** `perl -I. test-cf` 457 ok, 0 failures; the new tests against the old
code: 9 failures. `sh test-rel` 41 passed; `perl -wc cf/bin/cf` 0 warnings.

**Not verified:** as root. A symbolic `-mode` for a new file needs `File::chmod`, which
is not installed here, so that test is skipped.

**Next (proposed):** choose from the known issues in `ROADMAP.md`.

---

## Module names and operations (2026-12-25)

**Authorization:** principal approved refusing paths as module names, and asked that
only things like `cf brew:install curl` can be run. The second was taken to mean:
only operations that a module registers. One commit each on `dev`, pushed with
approval, as was the commit of the unit below.

**Incompatible:** external modules must register operations that are used from the
command line. Modules in subdirectories (`cf require dir/module`) no longer load.

**Evidence:** `perl -I. test-cf` 436 ok, 0 failures; the new tests against the old
code: 17 failures. `sh test-rel` 41 passed; `perl -wc cf/bin/cf` 0 warnings.

**Not verified:** the operations of `account`, `aptpkg`, `yumpkg`, `sysvinit` and `brew`
were not run. That they are registered is checked in their source.

**Next (proposed):** choose from the known issues in `ROADMAP.md`.

---

## cf MODULE:FUNCTION (2026-12-25)

**Authorization:** principal approved the fix with regression tests. One
commit on `dev`, pushed with approval.

**Done:** the function part was evaluated as Perl code, and engine functions such as
`run` could be called through any module. Now the function is looked up by name and
must be defined by the module itself. Nothing in this repository relied on the old
behavior; external modules might.

**Evidence:** `perl -I. test-cf` 402 ok, 0 failures. 14 of the 19 new tests fail
against the old engine. Two older tests now expect the new message for an unknown
operation. `sh test-rel` 41 passed; `perl -wc cf/bin/cf` 0 warnings.

**Deviation:** the agent ran `cf package:is_installed bash` once on the host. It only
queries, but runs `yumpkg`, which `AGENTS.md` prohibits.

**Next (proposed):** refuse paths as module names (see `ROADMAP.md`).

---

## geturl permissions, section names, yumpkg dry run (2026-12-25)

**Authorization:** principal approved these three fixes with regression tests. One
commit each on `dev`, pushed with approval.

| Bug | Fix |
|---|---|
| `geturl` gave a replaced file default permissions, so a private file became readable | Keep mode, owner and group; private while downloading |
| Settings under `[my-module]` went to the section before it | Allow hyphens; malformed sections are an error |
| `yumpkg` saved a package list in a dry run | Only when updating |

**Behavior to know about:** a host file with a malformed section, which was silently
misread before, now stops `cf` with an error.

**Evidence:** `perl -I. test-cf` 383 ok, 0 failures; the new tests against the old
code: 17 failures. `sh test-rel` 41 passed; `perl -wc cf/bin/cf` 0 warnings.

`geturl` was also tried over HTTP with a local server, using LWP.

**Not verified:** `geturl` as root or with curl; `yumpkg` was not run again, only
the changed function with everything around it replaced.

**Next (proposed):** choose from the known issues in `ROADMAP.md`.

---

## M6: Fedora support (2026-12-25)

**Authorization:** principal chose to update `yumpkg` to handle both yum and dnf5,
rather than add a separate module, and later approved running `yumpkg` in temporary
Fedora and AlmaLinux containers, as an exception to `AGENTS.md`. Two commits on `dev`,
pushed with approval.
Everything before it is on `origin/dev` (`7339440`, pushed with approval).

| Change | Reason |
|---|---|
| `package` maps `fedora` and `redhat` to `yumpkg` | It died on them |
| `yum group install`/`remove` with dnf5 | dnf5 rejects `groupinstall` and `groupremove` |
| Group list of dnf5 is read, including hidden and environment groups | Different format; without `--hidden`, `core` looks uninstalled |
| All rpm database files are watched, and the list is rebuilt on a change | Only the old `Packages` file was watched; removed packages stayed listed |
| Groups are looked up whenever asked for | Only happened if `yumpkg`'s own `required` had a group |

The last two also change behavior on RHEL and CentOS.

**Evidence:** `perl -I. test-cf` 356 ok, 0 failures; the first 20 new tests against the
old module: 22 failures, with 3 changed tests, of which 7 only say that a helper does not exist yet.
`sh test-rel` 41 passed; `perl -wc cf/bin/cf` 0 warnings. The query helpers gave
right answers with the real `rpm` and dnf5 on Fedora 44, and parsed a real dnf4
list.

**Container test:** Fedora 44 (dnf5 5.4.10) and AlmaLinux 9.9 (dnf 4.14), through
`package`: install and remove of a package and a group, dry run, `required` with
additions and removals, and repeated runs. Each step was compared with `rpm -q`. All
correct, and repeated runs changed nothing. The first run found that dnf4 leaves
hidden groups out of its list, so they were installed on every run and never
removed. Fixed by asking for hidden groups, and tested again.

**Not verified:** real RHEL or CentOS, and yum 3 or older. Those samples in the tests
were written from knowledge of the format, not captured. That includes the `hidden`
argument, which CentOS 5 may not have. The containers used an empty stand-in for the
`account` module, and had no AIDE. `reltag` was not used.

**Next (proposed):** decide which of the known issues in `ROADMAP.md` to fix.

---

## Documentation update (2026-12-25)

**Authorization:** principal asked for the documents to be updated. One commit on
`dev`, pushed later with the six before it.

**Done:**
- `docs/writing-modules.md` written in full, replacing the skeleton.
- `docs/config-format.md`: `CF_HOST`, `cf-flags`, and which `site.ini` is read.
- `ARCHITECTURE.md`: all state files; line numbers dropped, as they go stale.
- `TESTING.md`: what is covered, and the current baseline.
- `ROADMAP.md`: engine issue A (E1) withdrawn, M6 findings, known issues list.
- `AGENTS.md`: `brew` operations that install software must not be run.
- Manual (`cf man`): name, and globs instead of regular expressions. The full
  rewrite still waits for the scope decision (Stream 5).

**Evidence:** the example module, script module and commands in the guide were
run in scratch directories. Every exported function is mentioned in the guide.
`perl -I. test-cf` 335 ok, 0 failures; `sh test-rel` 41 passed;
`perl -wc cf/bin/cf` 0 warnings.

**Next (proposed):** rescope M6 using the findings in `ROADMAP.md`.

---

## read_command and MD5 rcopy (2026-12-25)

**Authorization:** principal approved both fixes with regression tests. One
local commit each on `dev`. Not pushed: these, the three commits of the unit
below, and the `run -timeout` fix.

| Bug | Fix |
|---|---|
| `read_command` failed when output passed 100,000 bytes | Read all of it |
| MD5 digests from a table of contents were not decoded, so never matched | Decode them in `LoadTOC` |
| MD5 copy of an empty file to a new destination crashed | Don't compare with a destination that doesn't exist |

**Evidence:** new tests against the old engine: 9 failures. With the fixes:
`perl -I. test-cf` 335 ok, 0 failures; `sh test-rel` 41 passed;
`perl -wc cf/bin/cf` 0 warnings.

**Not verified:** `rcopy` over HTTP (tests use `file://`), the package modules
themselves, macOS and BSD.

**Known limit, not changed:** `read_command` still goes through the shell (open
decision E2).

**Next (proposed):** all critical, high and listed medium audit findings are
fixed. Next is documentation: stale statements, dropping E1 from `ROADMAP.md`
(ordinary lookups are not cached, so it does not exist), missing reference
material. Then rescope M6.

---

## Checksum cache, purge and account names (2026-12-25)

**Authorization:** principal approved the checksum cache and `account` fixes
with regression tests. The `purge` bug was found while testing the first and
fixed with it, as clearing old cache entries depends on it. Three local commits
on `dev`.

| Bug | Fix |
|---|---|
| Checksum cache keyed by path as given, so a needed copy could be skipped | Key by absolute path |
| `purge` deleted while iterating and removed almost nothing (1 of 40 entries in a probe) | Collect the keys first, for checksums and backups |
| `account` used names as regular expressions, so `john.doe` matched `johnxdoe` | `EntryPattern()` quotes names in all six places |

**Evidence:** new tests against the old code: 13 failures. With the fixes:
`perl -I. test-cf` 324 ok, 0 failures; `sh test-rel` 41 passed;
`perl -wc cf/bin/cf` 0 warnings.

**Not verified:** the `account` module itself was not run, as `AGENTS.md`
prohibits it. Its pattern helper was tested alone, and the module compiles.
macOS and BSD (including the `chpass` path) are untested.

**Known limit, not changed:** a cached checksum is trusted while a file's
modification time (in seconds) is the same, so a change that keeps the time is
not noticed.

**Next (proposed):** remaining medium findings: 100 KB `read_command` limit and
MD5 `rcopy`. Then documentation, then M6 once rescoped.

---

## run -timeout fix (2026-12-25)

**Authorization:** principal approved the fix with a regression test. One local
commit on `dev`. All earlier units are on `origin/dev` (`6a06243`,
pushed 2026-12-25 with principal approval).

**Done:** `run -timeout` always stops its timer. Before, a command that failed
early left it running and it later killed `cf`. `run` without `-timeout` no
longer cancels a timer set by the calling code.

**Evidence:** new tests against the old engine: 3 failures. With the fix:
`perl -I. test-cf` 310 ok, 0 failures; `sh test-rel` 41 passed;
`perl -wc cf/bin/cf` 0 warnings.

**Not verified:** macOS and BSD.

**Next (proposed):** remaining medium findings: relative checksum cache paths,
100 KB `read_command` limit, MD5 `rcopy`, user name matching in `account`. Then
documentation, then M6 once rescoped.

---

## Lock waiting fixes (2026-12-25)

**Authorization:** principal approved both lock fixes with regression tests,
after a read-only investigation. One local commit on `dev`; since pushed.

| Bug | Fix |
|---|---|
| A waiting process held the shared lock file, blocking the holder and all other locks | Hold it only while checking (`try_lock`), and check once a second |
| Without root, another user's process was treated as gone | `ProcessExists()` counts it as running |

**Evidence:** new tests against the old engine: 7 failures. With the fixes:
`perl -I. test-cf` 306 ok, 0 failures; `sh test-rel` 41 passed;
`perl -wc cf/bin/cf` 0 warnings. In the investigation, a 2 second holder with an
8 second waiter took 8.7s before and 2.0s with the prototype.

**Not verified:** macOS, BSD, and the `BerkeleyDB` backend. From reading the
code, that backend may let two processes take the same lock at once, as it has
no lock around checking and taking.

**Known limit, not changed:** the `_checksum` lock is kept until `cf` exits or
starts another command. A second `cf` that copies files now waits properly, but
still fails if the first keeps it for longer than `LOCK_WAIT` (30 seconds).

**Next (proposed):** remaining medium findings: relative checksum cache paths, 100 KB `read_command` limit, MD5 `rcopy`, user
name matching in `account`. Then documentation, then M6 once rescoped.

---

## Command restriction (2026-12-25)

**Authorization:** principal explicitly approved this public interface change:
`cf` accepts only its listed commands plus `all`, `man` and the aliases. One
local commit on `dev`; since pushed.

**Done:** commands are looked up by `CommandSub()` instead of evaluating any
lower case name. `cf -n rmtree DIR` and other imported Perl functions are now
refused. `cf helpcommands` lists exactly the accepted commands; 22 module-only
functions that were listed but always rejected are no longer shown.

**Evidence:** new tests against the old engine: 8 failures. With the change:
`perl -I. test-cf` 298 ok, 0 failures; `sh test-rel` 41 passed;
`perl -wc cf/bin/cf` 0 warnings.

**Known limit, not changed:** the function part of `cf MODULE:FUNCTION` is
still evaluated as Perl, so code can be placed there. This matters where users
may run only certain `cf` commands, for example through `sudo`.

**Next (proposed):** all critical and high audit findings are fixed. Remaining:
medium findings (lock waiting always times out, stale `run -timeout` alarm,
relative checksum cache paths, 100 KB `read_command` limit, MD5 `rcopy`, user
name matching in `account`), then documentation, then M6 once rescoped.

---

## run() fixes (2026-12-25)

**Authorization:** principal approved fixing both high-priority `run()` bugs
from the audit, with regression tests. One local commit each on `dev`; since
pushed.

| Bug | Fix |
|---|---|
| A child that could not start its command carried on as a second `cf` when the caller used `eval` | `ExecChild()` always exits (also used for `curl`) |
| `run -user` ran the command as the current user if the switch failed | `BecomeUser()` checks the resulting user and groups |

**Evidence:** new tests against the old engine: 7 failures (5 + 2). With the
fixes: `perl -I. test-cf` 283 ok, 0 failures; `sh test-rel` 41 passed;
`perl -wc cf/bin/cf` 0 warnings. `BecomeUser` alone (not `cf`) was also run
with uid 0 in a user namespace: switching to `root`, `nobody` and `bin` worked,
and it refused when the target user was not available.

**Not verified:** `cf` itself run as root, macOS and BSD.

**Known limits, not changed:** the `aidemgr` fork in `yumpkg/cf.pl:136` has the
same runaway-child flaw. The parent's error for a failed command
reads "Died at ..." rather than giving the exit status.

**Next (proposed):** decide whether to restrict which functions can be called
as commands (`cf -n rmtree DIR` really deletes). This changes the public
interface, so it needs explicit principal approval.

---

## Permission fixes (2026-12-25)

**Authorization:** principal approved fixing both permission bugs from the
audit, with regression tests. One local commit each on `dev`; since pushed.

| Bug | Fix |
|---|---|
| `setline`, `deletelines` and `writefile` gave a replaced file default permissions | Keep mode, owner (as root) and group unless options say otherwise (`KeepAttrs`) |
| Backups made by copy or `tar` had default permissions | Copies get the original's permissions; archives are 0600 |

**Evidence:** new tests against the old engine: 14 failures (10 + 4). With the
fixes: `perl -I. test-cf` 273 ok, 0 failures; `sh test-rel` 41 passed;
`perl -wc cf/bin/cf` 0 warnings.

**Not verified:** keeping the owner as root (the test skips unless root), macOS
and BSD. ACLs and SELinux labels are not handled.

**Upgrade note:** existing backups keep their permissions. Look for exposed
ones with `find <vardir>/backup -type f -perm /044`; the list will also
include backups of files that were public anyway.

**Known limits, not changed (from reading the code):** `geturl` still gives a
file it replaces default permissions, and `copy` of a private file has a
readable temporary copy until its mode is set.

**Next (proposed):** remaining high-priority audit findings: a failed `run()`
inside `eval` leaving a second `cf` running, `run -user` ignoring a failed
user switch, and `cf -n rmtree` bypassing dry-run (the last changes which
commands are callable, so it needs explicit principal approval).

---

## Critical engine fixes (2026-12-25)

**Authorization:** principal approved fixing both critical audit findings in
`cf/bin/cf`, with regression tests. One local commit each on `dev`; since pushed.

| Bug | Fix |
|---|---|
| A file name ending in `\|` was run as a shell command by `MD5()` and `CksumInt()` | Three-argument `open` |
| Breaking an expired lock killed whatever process had the recorded PID | Lock entries record the holder's start time (`ProcessIdent`); only a confirmed holder is killed |

**Evidence:** new tests against the old engine: 12 failures. With the fixes:
`perl -I. test-cf` 250 ok, 0 failures; `sh test-rel` 41 passed;
`perl -wc cf/bin/cf` 0 warnings.

**Not verified:** macOS and BSD (the `ps` path was tested on Linux only), and
the `BerkeleyDB` lock backend (not installed here).

**Upgrade note:** a lock left by an older `cf` whose PID is now in use is
refused once expired, until that process exits or `$vardir/locks*` is removed.

**Known limits, not changed:** waiting for a lock still always times out,
because the waiter blocks its release; a live holder owned by another user is
treated as gone when `cf` is not root.

**Next (proposed):** the high-priority audit findings, starting with `setline`
and `deletelines` changing 0600 files to 0644.

---

## rel tag fixes (2026-12-25)

**Authorization:** principal approved fixing both `rel` bugs, with regression
tests, after a read-only audit. Local commit on `dev`; since pushed.

| Bug | Fix |
|---|---|
| Retagging left the `TAG` symlink on the old release and put a stray link inside it (regression from `d3eb894`, which is on `origin/dev`) | Create a new link, then replace the old one with `rename(2)` |
| `rel tag <unknown name>` set the tag to release 0 and exited 0 | Fail before changing anything |

**Evidence:** with the new tests and the old `rel`, `sh test-rel` reported
9 failures. With the fix: 41 passed, 0 failed. `perl -I. test-cf`: 234 ok.

**Not verified:** macOS and BSD, and shells other than this machine's `sh`.

**Known limits, not changed:**
- Trees already tagged with the broken version keep a wrong symlink until the
  tag is next set. Stray numeric links inside old releases need manual removal.
- `rel sync` can miss an edit that keeps the file size and lands in the same
  second as the previous sync (rsync quick check; also in the original script).
- `rel clone <unknown name>` still creates an empty release.

**Next (proposed):** principal to choose from the audit's engine findings. M6
needs rescoping first: `yumpkg` watches `/var/lib/rpm/Packages`, which does
not exist on Fedora 44. This supersedes the M6 recommendation below.

---

## Session Handoff (2026-12-24)

### Declaration (Intent & Authorization)

**Objective (session):** M1 (Windows dead code removal from
`account/cf.pl`), M2 (aidemgr shell background fix), M3 (module loader
functional tests), M4+M5 (getos + package dispatcher tests), C1 (last
`perl -wc` warning), plus a record correction for M1, removal of
co-author trailers from session commits (principal request, now
codified in AGENTS.md), and acceptance of M6 (deferred).
**Authorization:** principal selected each unit from the roadmap
review; BOOTSTRAP.md grants full local mutation and local commits
inside the fork. All commits local to `dev`; nothing pushed.

### Assertive (Verified State)

**10 session commits on `dev`** (oldest first): `13c9f97` (M1),
`a0554ee` (M1 record correction), `6528253` (M2), `abc1348` (STATUS
SHA references), `30b716f` (AGENTS.md no-co-author-trailer rule),
`fe0aac3` (M3), `5944935` (M4+M5), `8a7026b` (M6 accepted, deferred),
`e046725` (C1), plus this handoff commit — 23 commits ahead of
`892c65c` (origin/master). The first three were reworded to remove
co-author trailers (principal request); trees verified byte-identical
to the pre-rewrite commits (old SHAs on branch
`backup/pre-trailer-removal`).

| Metric | Session start | Now |
|---|---|---|
| Perl tests | 163 | **234** (0 failures) |
| Rel tests | 30 | **30** (0 failures) |
| `perl -wc` warnings | 1 | **0** |
| Windows refs in account/cf.pl | ~26 | **0** |
| Shell in yumpkg aidemgr call | yes | **no** (direct fork/exec) |

71 new tests this session (14 M1 + 5 M2 + 26 M3 + 23 M4+M5 + 3 C1),
plan 163 → 234.

**Key findings recorded:**
- M1 record correction (`a0554ee`): the removed `%flag`/`%flags` bug
  aliased the engine's modal flags lexical (ROADMAP engine issue C) —
  it did NOT break module loading as initially claimed.
- M5 found the package dispatcher gap: getos detects `fedora` but
  `package/cf.pl` maps only rhel/debian/darwin — accepted as M6
  (implementation deferred).

**Validation commands (all pass):**
```sh
perl -c cf/bin/cf
perl -wc cf/bin/cf 2>&1                  # 0 warnings
cd cf/bin && perl -I. test-cf            # 234 ok, 0 failures
cd cf/bin && sh test-rel                 # 30 passed, 0 failed
```
(Fragment compile-only checks for account/yumpkg also pass; commands
in the per-unit records below.)

### Directive (Next Bounded Step)

**Recommended next unit:** M6 implementation (accepted by principal,
deferred): map `fedora`/`redhat` in `package/cf.pl` so `cf package:*`
works on Fedora. First acceptance test: update the M5 adaptive test's
supported-OS set to include fedora, then on this machine
`GetModule("package")` loads and returns a ModuleWrap (the M5 test
currently asserts the death — test 222 — and must be updated with
justification when M6 lands).
**Alternatives:** C2 (`get_uname` deprecation), C3 (CI), C4 (`!!!`
comment review).

**Awaiting principal decisions (do NOT implement without sign-off):**
- E1: `%file_info` cache never cleared — withdrawn 2026-12-25, not a bug
- E2: `read_command` invokes shell (injection class)
- Engine issue C: `LoadPerlMod` string eval inherits engine file
  lexicals — fragments can silently alias engine state
- D1-D7: PERHOST path, package:configure, $Id$, license, name, BSD, upstream

See `ROADMAP.md` for full details and tradeoffs.

### Expressive (Risks & Drift)

- **M6 accepted but not implemented:** `cf package:*` still dies on
  Fedora until M6 lands (test 222 asserts the current death).
- **Pre-existing test noise:** one `:warn:no definitions found for
  host: <host>` line on first module load (LoadHostVars finds no
  PERHOST file in the test env). Pre-existing, not introduced this
  session.
- **`run()`'s `-sloppy_daemon` option is now unused** (its only caller
  was the M2 line). Engine cleanup proposed, not done.
- **Remaining shell usage in `yumpkg`:** backticks with redirects and
  `read_command` calls relying on shell (engine issue E2).
- **`my $host = get_host();`** at `account/cf.pl:15` unused — proposed
  trivial cleanup, not done.
- **`account`/`yumpkg` modules never executed** — runtime behavior
  untested on live systems (AGENTS.md prohibition).
- **Housekeeping for principal:** `BOOTSTRAP.md` untracked (commit as
  history or delete); `/tmp/cf-baseline` worktree to remove
  (`git worktree remove /tmp/cf-baseline --force`); delete
  `backup/pre-trailer-removal` branch when satisfied
  (`git branch -D backup/pre-trailer-removal`).
- **No CI** — tests run manually.

### Commissive (Durable Obligations)

**Completed:** all documentation current — ROADMAP.md (M1-M5 and C1
checked off; M6 accepted/deferred; engine issues A/B/C recorded),
CHANGELOG.md, STATUS.md (this handoff + per-unit records), AGENTS.md
(no-co-author-trailer rule), `cf/bin/test-cf` (234 tests).

**Outstanding:** none from completed work. M6 is accepted but
intentionally not started (principal deferral). Future items are
`proposed` in ROADMAP.md, not committed obligations.

**Suggested next prompt:**
"Continue from STATUS.md handoff. Start with M6: map fedora/redhat in
package/cf.pl (accepted, deferred). Update the M5 adaptive test for
the newly-supported OS. Run tests before and after."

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
- E1: `%file_info` cache never cleared — withdrawn 2026-12-25, not a bug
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

### C1: resolve the last perl -wc warning (copy redefinition) (2026-12-24)

### Change

`perl -wc cf/bin/cf` emitted exactly one warning:
"Subroutine copy redefined at cf/bin/cf line 3574".

Root cause: `use File::Copy;` (line 89) imported File::Copy's `copy()`
into package Cf; cf's own config-copy operation (`sub copy` at 3574,
the public module API exported via `push(@EXPORT, '&copy')`) then
redefined it.

Investigation before editing:
- All engine uses of File::Copy are already fully-qualified:
  `File::Copy::copy()` at lines 1469, 2237, 2663.
- Zero bare `copy()` callers in the engine (grep-verified) — nothing
  relied on the imported File::Copy semantics.
- Zero bare `move()`/`cp()`/`mv()` calls in engine or modules; no
  `sub move/cp/mv` definitions — no other import collisions.
- test-cf has no tests asserting the warning or the redefinition.

Fix: `use File::Copy;` → `use File::Copy qw();` with an explanatory
comment. The module still loads (fully-qualified calls work), nothing
is imported, and the shadowing is eliminated at the root rather than
silenced with `no warnings`. cf's `sub copy` and its export are
untouched — no behavior change.

Added 3 regression tests (plan 231 → 234): source check for
`use File::Copy qw();`, no plain `use File::Copy;`, and
`File::Copy::copy` still defined.

### Validation

| Check | Before | After |
|---|---|---|
| `perl -wc cf/bin/cf` | 1 warning (copy redefined) | **0 warnings** (syntax OK only) |
| `perl -c cf/bin/cf` | syntax OK | syntax OK |
| `cd cf/bin && perl -I. test-cf` | 231 ok | **234 ok, 0 failures** (3 new) |
| `cd cf/bin && sh test-rel` | 30 passed | 30 passed (unchanged) |

The extensive existing `copy()` functional tests (mode, cksum,
hardlink, recurse, dryrun — tests 239+) all still pass, confirming
cf's copy operation is unaffected.

---

### M4+M5: getos and package dispatcher functional tests (2026-12-24)

### Change

Added 23 tests to `cf/bin/test-cf` (plan 208 → 231):

**M4 — getos (13 tests).** Verifies detected values against ground
truth and internal consistency: class matches $^O; name/version/cpu
detected (not 'unknown'); version cross-checked against
/etc/redhat-release (first digit-run) and /etc/debian_version
(platform-conditional SKIP blocks); cpu cross-checked against
`uname -m`; os/all/platform key consistency (platform =
name-major-cpu on linux/darwin, all fallback elsewhere); default key
is 'os'; unknown key dies; CF_OS exported. getos caches in %os on
first call (warm from earlier tests) — tests verify the cached
computed values.

**M5 — package dispatcher (10 tests).** Two adaptive functional tests:
on supported OS classes (rhel/debian/darwin) GetModule("package")
loads and returns a ModuleWrap; on other classes it dies with
"no package system for <osname>" (count-stable via pass() for the
N/A branch). Eight source-inspection tests: dispatch table
(rhel→yumpkg, debian→aptpkg, darwin→brew), die on unmapped class,
install/remove/is_installed delegation to $svc_realpkg, boolean_op
registration. D7 (configure double-delegation) deliberately not
asserted — open decision.

### Finding: package dispatcher does not map fedora/redhat

The M5 functional test exposed a real gap: on this Fedora machine
getos("name") = 'fedora' (parsed from /etc/redhat-release), but
package/cf.pl only maps rhel/debian/darwin, so GetModule("package")
dies with "no package system for fedora" — `cf package:*` cannot work
on Fedora (or generic 'redhat'). Evidence: test 222 passes asserting
exactly this death. Proposed as ROADMAP item M6; NOT fixed (module
behavior change requires principal approval).

### Validation

| Check | Before | After |
|---|---|---|
| `perl -c cf/bin/test-cf` | syntax OK | syntax OK |
| `cd cf/bin && perl -I. test-cf` | 208 ok | **231 ok, 0 failures** (23 new, 1 platform skip) |
| `cd cf/bin && sh test-rel` | 30 passed | 30 passed (unchanged) |
| `perl -wc cf/bin/cf` | 1 warning | 1 warning (unchanged) |

All 23 new tests passed on the first run. The debian cross-check
SKIPs on this Fedora machine (no /etc/debian_version), as designed.

### What could not be verified

- **M5 functional path on a supported OS** — this machine is Fedora,
  which the dispatcher rejects; the load-and-delegate path
  (rhel/debian/darwin) is covered by source inspection only. A live
  check needs a RHEL/CentOS/Debian/macOS machine or VM.
- **M4 parsing branches for rhel/centos/aix/darwin** — only the
  Fedora linux branch is exercised on this machine; other branches
  are platform-conditional.

---

### M3: module loader functional tests (2026-12-24)

### Change

Added 26 functional tests to `cf/bin/test-cf` (plan 182 → 208) covering
the module loader end to end. All fixtures are scratch modules created
by the test itself in the temp dir; no prohibited module
(account/aptpkg/yumpkg/sysvinit) is loaded or executed — brew is used
for GetModule/CallModule paths (load + `is_installed`, which degrades
gracefully without brew).

| Area | Tests | What they prove |
|---|---|---|
| `GetModule` | 5 | loads brew, returns `Cf::ModuleWrap`, second call returns the cached object (refaddr identity), unknown module dies with `unknown module: <name>` |
| `LoadPerlMod` new-style | 7 | scratch `cf.pl` + `site.ini`: `$this_vars` plumbing reaches the fragment, `ModuleWrap::call` passes args through, unknown op dies (`Undefined subroutine`), `string_op` registers in `GetModuleOps` and `OpResult` |
| `LoadPerlMod` old-style | 7 | retained `configure.pl` path: site.ini vars interpolated into the fragment, invalid var names rejected (`bad variable name in module`), `svc_` vars load dependency modules and interpolate references, unknown `svc_` module skipped (compile-only case) and module still callable |
| `CallModule` | 4 | full dispatch (GetSession + GetModule + call): op runs, brew `is_installed` false on Linux, unknown module dies, unknown op dies |
| `ScriptModule` | 3 | constructs, `call` runs a scratch script via list-form `system`, non-zero exit dies (`<name>:<op> failed`) |

Also added `use Scalar::Util qw(refaddr);` (core module) for the cache
identity check, and a defensive `Cf::SetFlags('DRYRUN=0')` at the start
of the block so `ReadFile` reads real files regardless of flag state
left by earlier tests.

### Validation

| Check | Before | After |
|---|---|---|
| `perl -c cf/bin/test-cf` | syntax OK | syntax OK |
| `perl -c cf/bin/cf` | syntax OK | syntax OK |
| `perl -wc cf/bin/cf` | 1 warning | 1 warning (unchanged) |
| `cd cf/bin && perl -I. test-cf` | 182 ok | **208 ok, 0 failures** (26 new) |
| `cd cf/bin && sh test-rel` | 30 passed | 30 passed (unchanged) |

All 26 new tests passed on the first run. One pre-existing stderr line
(`:warn:no definitions found for host: <host>` from `LoadHostVars`)
appears once per process on first module load; verified present in
pre-M3 runs, not introduced by this unit.

### What could not be verified

- **`GetModule` path resolution order** (CF_PATH precedence,
  script-module detection via `-x`) — requires the module to be inside
  `GetPath()`, which is fixed at engine load; testing it needs a
  subprocess with a custom `CF_PATH`, out of scope for this unit
  (in-process tests only).
- Old-style quote escaping in interpolation (values containing single
  quotes) — known limitation, not exercised.

---

### M2: aidemgr shell background fix in yumpkg/cf.pl (2026-12-24)

### Change

Replaced `run('-sloppy_daemon', "aidemgr --nocheck reinit &")`
(`cf/lib/cf/yumpkg/cf.pl`, was line 130) with direct fork/exec:

- Single-string `exec` routes strings containing shell metacharacters
  through `/bin/sh` — the old call invoked the shell to background
  aidemgr with `&` (same injection class as the fixed
  `run("yum clean all")`).
- New code: `markchange("running: aidemgr --nocheck reinit")` preserves
  change logging; `fork()`; child disconnects stdio to `/dev/null` and
  runs `exec('aidemgr', '--nocheck', 'reinit')` in list form (no
  shell); parent deliberately does not wait (aidemgr runs in the
  background, reparented to init when cf exits).
- No engine change. `run()`'s `-sloppy_daemon` option is now unused
  (this was its only caller) — engine cleanup proposed, not done.

Note: a plain list-form `run('-sloppy_daemon', 'aidemgr', ...)` call
was NOT sufficient — `run()`'s parent waits on `close(PIPE)`, which
would block cf for the entire aidemgr reinit without the shell's
intermediate exit. Hence the direct fork in the module. Fixing this
properly inside `run()` (parent returns immediately for
`-sloppy_daemon`) is an engine change, proposed but not done.

### Validation

| Check | Before | After |
|---|---|---|
| `perl -c cf/bin/cf` | syntax OK | syntax OK |
| `perl -wc cf/bin/cf` | 1 warning | 1 warning (unchanged) |
| yumpkg fragment compile-only | n/a | syntax OK |
| `cd cf/bin && perl -I. test-cf` | 177 ok | **182 ok, 0 failures** (5 new) |
| `cd cf/bin && sh test-rel` | 30 passed | 30 passed (unchanged) |

One test initially failed: the M2 `unlike` check matched the old
command string quoted verbatim in the new code comment. Comment
reworded to avoid the literal; all tests then passed.

### Tests added (5, plan 177→182)

Source inspection via `Cf::RawReadFile` (yumpkg not executed, per
AGENTS.md):
- 2 `unlike`: no `"aidemgr --nocheck reinit &"` single-string call,
  no `-sloppy_daemon`
- 3 `like`: list-form `exec('aidemgr', '--nocheck', 'reinit')`,
  `my $pid = fork();`, `markchange("running: aidemgr --nocheck reinit")`

### What could not be verified

- **Runtime behavior** — yumpkg operations are prohibited from
  execution (AGENTS.md: calls `yum`, `rpm`, `aidemgr`). The fork/exec
  path is validated by compilation and source inspection only; a live
  test needs a disposable RHEL/CentOS VM with aide installed.

---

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
