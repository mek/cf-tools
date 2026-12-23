# Configuration Format

This document describes the configuration file formats consumed by `cf`. It
was extracted from the `build.py` files (the `cfbuild` subsystem) before their
deletion, since those files contained the only specification of the per-host
config format.

## Overview

`cf` reads configuration from a tree of directories listed in `CF_PATH`. Each
directory may contain:

- `site.ini` — site-wide variables (simple `key=value` pairs)
- `PERHOST/<host>.ini` — per-host variables with `[module]` sections
- `<module>/cf.pl` or `<module>/configure.pl` — module code
- `<module>/` — additional module data files

## Environment Variables

| Variable | Purpose |
|---|---|
| `CF_VARDIR` | State directory. Defaults to `/var/lib/cf` (root) or `~/.cf` (user). |
| `CF_PATH` | Colon-separated module search path. Built-in entries appended: `<scriptbase>/lib/cf`, `<scriptbase>`, `/var/lib/cf/inputs`. |
| `CF_BASEDIR` | Legacy single-directory alternative to `CF_PATH`. |
| `CF_FLAGS` | Colon-delimited modal flags, e.g. `:INFORM=1:DRYRUN=0:`. Set by `SetFlags()`, inherited by child processes. |
| `CF_SESSION` | Path to current session state directory. Set by `GetSession()`. |
| `CF_UNAME` | Cached result of `uname`. Set by `get_uname()`. |
| `CF_OS` | Colon-delimited OS metadata: `class:name:version:cpu:os:all:platform`. Set by `getos()`. |

## site.ini

Simple `key=value` pairs, one per line. Blank lines and lines starting with
`#` are ignored. Read by `LoadVars()` in `cf/bin/cf`.

```
# site.ini example
uid_range=1000:1999
gid_range=1000:1999
environ=debian
reltag=prod
```

Site-wide defaults that `build.py` would set via `auto_sitevars()`:

| Key | Default | Used by |
|---|---|---|
| `users` | `""` | account |
| `groups` | `""` | account |
| `uid_range` | `"1000:1999"` | account |
| `gid_range` | `"1000:1999"` | account |
| `matching_groups` | `0` | account |
| `make_homes_matching` | `""` | account |
| `make_homes_mode` | `""` | account |
| `required` | `""` | aptpkg, yumpkg, package |
| `reltag` | `""` | aptpkg, yumpkg |
| `environ` | `"debian"` or `"centos"` | aptpkg, yumpkg |
| `services` | `""` | sysvinit |
| `services_nostart` | `""` | sysvinit |

## PERHOST layout

Per-host variables are stored in `PERHOST/<host>.ini` relative to each
`CF_PATH` entry. The file contains `[module]` sections followed by `key=value`
pairs for that module.

```
# PERHOST/myhost.ini example
[account]
users=alice:bob:charlie
groups=admins:developers

[aptpkg]
required=nginx:postgresql:redis
reltag=prod

[sysvinit]
services=nginx postgresql
services_nostart=redis
```

### Path discrepancy (known defect)

Two different paths are used for per-host files:

- `LoadHostVars()` in `cf/bin/cf` (line ~801) reads: `$basedir/PERHOST/<host>.ini`
- The generated `init.sh` (line ~3761) sources: `$cf_svcdir/PERHOST/<host>/host.ini`

These are different layouts. The `LoadHostVars` path (`PERHOST/<host>.ini`)
is what the `cf` binary actually reads at runtime. The `init.sh` path
(`PERHOST/<host>/host.ini`) appears to be a different, possibly older, layout.

## Values computed by build.py

The deleted `build.py` files computed the following per-host values. A future
replacement build engine must produce equivalent output.

### account/build.py

Validates master `passwd` and `group` files, then computes per-host:

| Variable | Format | Description |
|---|---|---|
| `users` | colon-joined usernames | Users to ensure exist on this host. `+groupname` means all users in that group. |
| `groups` | colon-joined groupnames | Groups to ensure exist on this host. |

Also copies `configure.pl` and the master `passwd`/`group` files into the
release tree.

### aptpkg/build.py

| Variable | Format | Description |
|---|---|---|
| `required` | colon-joined package names | Packages to install. Prefix `-` for removal. |
| `reltag` | `dev` or `prod` | Release tag. Defaults to `dev` for hosts in `dev`/`stage`/`work` supert groups, `prod` otherwise. |
| `environ` | `debian` | Environment name for config file selection. |

### yumpkg/build.py

| Variable | Format | Description |
|---|---|---|
| `required` | colon-joined package names | Packages to install. `@group` for group install, `-@group` for group removal, `-pkg` for removal. |
| `reltag` | `prod` | Release tag (always `prod` for yumpkg). |
| `environ` | `centos` | Environment name for config file selection. |

### sysvinit/build.py

| Variable | Format | Description |
|---|---|---|
| `services` | space-joined service names | Services to enable and start. |
| `services_nostart` | space-joined service names | Services to enable but not start. |

Also generates init scripts from `init-template` by substituting
`$(placeholder)` variables (see below), and copies `configure.pl` into the
release tree.

## init-template placeholders

The file `cf/lib/cf/sysvinit/init-template` is a shell script template with
`$(placeholder)` substitutions. The deleted `sysvinit/build.py` generated init
scripts by replacing these placeholders:

| Placeholder | Description |
|---|---|
| `$(service)` | Service name (init script name) |
| `$(levels)` | Run levels, e.g. `345` or `2345` |
| `$(startnum)` | Start priority number (2-digit) |
| `$(killnum)` | Kill priority number (2-digit) |
| `$(procname)` | Process name as seen in `ps -e` |
| `$(server_cmd)` | Command to start the service |
| `$(forks)` | `1` if server_cmd forks itself, `0` if init script should fork |
| `$(stop_cmd)` | Command to stop (blank means kill) |
| `$(stop_cmd2)` | Extra cleanup command after stop |
| `$(reload_cmd)` | Command to reload |
| `$(stop_signal)` | Signal for stop (default `TERM`) |
| `$(reload_signal)` | Signal for reload (default `HUP`) |
| `$(pidfile)` | Path to PID file |
| `$(write_pid)` | `1` if init script should write PID file |
| `$(logfile)` | Where to direct stdout/stderr |
| `$(lockdir)` | Lock directory (default `/var/lock/subsys`) |
| `$(user)` | User to run server as |
| `$(restart_delay)` | Delay between stop and start on restart |
| `$(envs)` | Environment variable exports (multi-line) |

## Module variable access

### New-style modules (`cf.pl`) — preferred

New-style modules receive config values via the `$this_vars` hashref:

```perl
my $required = $this_vars->{required} // "";
my $reltag = $this_vars->{reltag} // "__UNMANAGED";
```

Module references are obtained via `get_module()`:

```perl
my $svc_account = get_module($this_vars->{svc_account} // "account");
```

### Old-style modules (`configure.pl`) — deprecated

Old-style modules received config values interpolated directly into Perl
source code by `LoadPerlMod()`:

```perl
$global_defs .= sprintf('my $%s = \'%s\';', $key, $vars{$key});
```

This meant values containing single quotes would break the generated code.
There was no quote escaping. Variables named `svc_*` were treated as module
references and interpolated as `Cf::GetModule()` calls.

The loading mechanism is retained for backward compatibility, but no modules
in this repository use this style. Do not write new modules in old style.
