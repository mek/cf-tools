# Architecture

## Overview

`cf` is a single-file Perl program (`cf/bin/cf`) containing
seven packages. It provides convergent file operations (create, copy, link,
tidy, etc.) and a module system for higher-level configuration tasks.

## Packages in cf/bin/cf

| Package | Duty |
|---|---|
| `Cf` | Core engine: file ops, option parsing, logging, locking, checksums, sessions, module loading, command dispatch. Exports the functions listed in `docs/writing-modules.md`. |
| `Cf::Lock` | Advisory locking via tied DBM file at `$vardir/locks`. Entries hold PID, time and process start identity, so that breaking an expired lock never kills a process that reused the PID. The file is only held while an entry is checked or changed, not while waiting. |
| `Cf::FileInfo` | File metadata struct (Class::Struct): dev, ino, mode, uid, gid, size, times, type, linkdest, checksums. |
| `Cf::Module` | Base module class. Provides `require()`, `configure()`, `lockop()`, `AUTOLOAD` for method dispatch. |
| `Cf::ScriptModule` | Module that invokes an external script for each method call. |
| `Cf::ModuleWrap` | Module that invokes subroutines of a package. Only those it defines itself, not imported ones. |
| `main` | Entry point. Calls `Cf::Main()` when run as a script. Contains POD documentation. |

## Module contract

Modules are Perl fragments loaded from `CF_PATH` directories. The standard
module set shipped in `cf/lib/cf/`:

| Module | Purpose | OS |
|---|---|---|
| `account` | User and group management | Linux (BSD code is untested) |
| `aptpkg` | apt/dpkg package management | Debian/Ubuntu |
| `brew` | Homebrew package management | macOS |
| `package` | Dispatches to yumpkg/aptpkg/brew by OS | RHEL/CentOS/Fedora, Debian/Ubuntu, macOS |
| `temp` | Removes old temporary files, with `cf maint` | All |
| `sysvinit` | SysV init service control | Linux (BSD code is untested) |
| `yumpkg` | Package management with yum, dnf4 or dnf5 | RHEL/CentOS/Fedora |

Three loading styles, checked in order by `GetModule()`:

1. **`cf.pl`** (new style) — Loaded by `LoadPerlMod()`. Receives `$this_vars`
   (hashref of config variables), `$this_dir` (module directory), `$this_svc`
   (module wrapper object). Functions defined in the fragment become module
   methods. Registered via `boolean_op()` / `string_op()` / `null_op()`.

2. **`configure.pl`** (old style, deprecated) — Same loading mechanism, but config
   variables are interpolated directly into the source as `my $key = 'value';`
   statements before `eval`. No quote escaping — values with single quotes
   break. The loading code is retained for backward compatibility, but no
   modules in this repository use this style. All modules have been ported
   to `cf.pl`.

3. **`configure`** (script style, deprecated) — An executable script. Invoked as
   `script method args...` via `system()` for each method call.

### Module loading detail

`LoadPerlMod()` wraps the module code in:

```perl
package Cf::Module::$name;
use strict;
BEGIN { import Cf; }
my ($this_svc, $this_dir, $this_vars) = splice(@_, 0, 3);
# ... (old style: interpolated variable definitions) ...
# ... (module source code) ...
```

`EvalModule()` evaluates this. It is above all variables of the engine in `cf/bin/cf`, so
that modules can't see them.

The entire fragment is `eval`'d. Modules share the `Cf` package's exported
functions (`file`, `copy`, `run`, `directory`, etc.).

## Configuration tree

Modules and configuration are resolved from `CF_PATH` (colon-separated).
Built-in entries appended: `<scriptbase>/lib/cf`, `<scriptbase>`,
`/var/lib/cf/inputs`.

```
$CF_PATH/
  PERHOST/
    <host>.ini          # Per-host variables with [module] sections
  <module>/
    cf.pl               # New-style module code
    configure.pl        # Old-style module code
    configure           # Script-style module
    site.ini            # Module-specific site variables
    ...                 # Module data files
```

See `docs/config-format.md` for the full format specification.

## State layout

All runtime state lives under `$CF_VARDIR` (default: `/var/lib/cf` for root,
`~/.cf` for users):

| Path | Contents |
|---|---|
| `$vardir/locks` | Tied DBM file for advisory locks |
| `$vardir/log` | Log file (when `LOG` flag is set) |
| `$vardir/cksum` | Tied DBM file for checksum cache, by absolute path |
| `$vardir/cf-flags` | Persistent flag overrides (key=value) |
| `$vardir/host` | Name of this host's configuration. Created from the host name; may be edited |
| `$vardir/backup/` | Backups of replaced and removed files |
| `$vardir/backup.map` | Tied DBM file mapping original paths to backups |
| `$vardir/*.lock` | Lock files guarding the DBM files |
| `$vardir/session/` | Session state directories |
| `$vardir/session/<id>/` | Per-session state |
| `$vardir/session/<id>/init.sh` | Shell environment for script modules |
| `$vardir/session/<id>/changes` | Number of changes so far |
| `$vardir/session/<id>/fake/`, `fakepath/` | Dry run: would-be file contents, or where to find them |
| `$vardir/session/<id>/configured/` | Module configuration success flags |
| `$vardir/session/<id>/svc-<name>/` | Module temporary files |
| `$vardir/session.cleanup` | Flag for daily session cleanup |

Sessions older than 2 days are removed during `GetSession()` (checked at most
once per day via `$vardir/session.cleanup`).

## Command dispatch

`Main()` parses arguments and dispatches:

- `cf <command> [args]` — built-in command, looked up by `CommandSub()`. Only
  exported functions with purely lower case names, plus `all`, `maint` and
  `man`, are commands; `cf helpcommands` lists them all. Other functions in the package,
  such as those imported from Perl modules, are refused.
- `cf <module>:<operation> [args]` — operation registered by the module, dispatched
  via `Cf::CallModule($module, $function, @args)`. Other functions are refused
- Command aliases: `write`→`writefile`, `link`→`makelink`,
  `require`→`requiremodule`, `directories`→`directory`

## Privilege model

There is no privilege escalation machinery. No `sudo`, `doas`, `su`, or
`pkexec` integration. `run()` forks and calls `exec(@args)` directly
(through `ExecChild()`, which never returns to the calling code).
`BecomeUser()` is a downward-only move for the `-owner` option (set uid/gid to
a less privileged user). Scope is implicit in the invoking uid.

A uniform privilege escalation mechanism (`sudo`/`doas`/`su`/`pkexec`) is a
planned future direction — see `ROADMAP.md`.

## Boundaries the scope change will touch

The planned system/user scope split (see `ROADMAP.md`) will affect:

- `$vardir` selection (currently uid-based: root→`/var/lib/cf`, user→`~/.cf`)
- Default `CF_PATH` (currently includes `/var/lib/cf/inputs` unconditionally)
- `BecomeUser()` and the `-owner` option semantics
- Module assumptions about what they may modify (e.g. `/etc/passwd`)
