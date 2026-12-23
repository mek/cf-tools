# Roadmap

Everything in this document is a **proposal**, not a commitment. Items are
listed in rough priority order. Open decisions require the principal's input
and are explicitly marked.

## Completed

- [x] Remove `cfbuild`/`build.py` subsystem (4 Python 2 files deleted)
- [x] Remove Windows administration support (POSIX only)
- [x] Extract config format spec to `docs/config-format.md`
- [x] Governance documentation skeleton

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

**Proposal:** Modernize the module system after scope and escalation land.

- Port `yumpkg/configure.pl` from old-style to new-style (`cf.pl`)
- Fix the `PERHOST` path discrepancy (`LoadHostVars` reads
  `PERHOST/<host>.ini`, generated `init.sh` expects `PERHOST/<host>/host.ini`)
- Fix `run("yum clean all")` in `yumpkg/configure.pl:280` (single string
  passed to `exec`, cannot work)
- Fix old-style module variable interpolation (no quote escaping in
  `sprintf('my $%s = \'%s\';')`)
- Add module loader tests (currently zero coverage)
- `getos` shells out to `uname -i`, removed from modern util-linux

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

**Proposal:** `getos` still treats macOS as the `else` branch. If single-user
configuration on macOS is a primary use case, `getos` needs to recognize
Darwin explicitly (currently `$osname = $class` = "darwin" works but version
and CPU detection use generic `uname -rm`).

Additional macOS module ideas:
- `launchd` module (macOS equivalent of sysvinit)
- Homebrew cask support in brew module (GUI applications)
- macOS defaults/preferences management module

## Engine-level issues (require principal approval)

These affect `cf/bin/cf` and all modules. Flagged during brew module review.

### A. `%file_info` cache never cleared

`GetFileInfo()` caches `Cf::FileInfo` objects in `%file_info` forever
(`cf/bin/cf:1596`). Code using `fileinfo($path)->mtime` for change
detection gets stale data after the first call. Affects `aptpkg` and
`yumpkg` cache invalidation. The `brew` module works around this by using
`lstat()` directly.

*Proposed fix:* Clear `%file_info` in `PreSpawn()` or add a
`ClearFileInfoCache()` API. Tradeoff: clearing the cache on every spawn
adds stat() overhead; providing an API requires module authors to opt in.

### B. `read_command`/`ReadCommand` invokes shell

`read_command(@args)` joins arguments and passes to `open(PIPE, "$cmd |")`
(`cf/bin/cf:3290-3303`), invoking the shell. Same injection class as the
`run()` single-string issue. Also has a 100KB output buffer limit.

*Proposed fix:* Rewrite to use `open(PIPE, "-|")` with `exec(LIST)`,
matching the `GeturlCurl` pattern. Tradeoff: changes behavior for any
existing callers that depend on shell features (pipes, redirects).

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

## Provisional assumptions

- `master` stays the default branch
- Perl 5 stays the implementation language
- Modules keep the `cf.pl` fragment contract
- `rel` and `cf-tune` remain developer tools
