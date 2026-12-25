# Configuration Format

This document describes the configuration file formats consumed by `cf`. It
was extracted from the `build.py` files (the `cfbuild` subsystem) before their
deletion, since those files contained the only specification of the per-host
config format.

## Overview

`cf` reads configuration from a tree of directories listed in `CF_PATH`. Each
directory may contain:

- `PERHOST/<host>.ini` — per-host variables with `[module]` sections
- `<module>/cf.pl`, `<module>/configure.pl` or `<module>/configure` — module code
- `<module>/site.ini` — settings for the module on all hosts
- `<module>/` — additional module data files

## Environment Variables

| Variable | Purpose |
|---|---|
| `CF_VARDIR` | State directory. Defaults to `/var/lib/cf` (root) or `~/.cf` (user). |
| `CF_PATH` | Colon-separated module search path. Built-in entries appended: `<scriptbase>/lib/cf`, `<scriptbase>`, `/var/lib/cf/inputs`. |
| `CF_BASEDIR` | Legacy single-directory alternative to `CF_PATH`. |
| `CF_HOST` | Name used to find this host's configuration. Applies only to the run it is set for. Defaults to the name in `$CF_VARDIR/host`, which is created from the host name without its domain. Edit that file to name a machine permanently. |
| `CF_FLAGS` | Colon-delimited modal flags, e.g. `:INFORM=1:DRYRUN=0:`. In values, `:` is written as `%3a` and `%` as `%25`. Set by `SetFlags()`, inherited by child processes. It has all flags, also those that are `0`. |
| `CF_SESSION` | Path to current session state directory. Set by `GetSession()`. |
| `CF_UNAME` | Cached result of `uname`. Set by `get_uname()`. |
| `CF_OS` | Colon-delimited OS metadata: `class:name:version:cpu:os:all:platform`. Set by `getos()`. |

## cf-flags

Optional file `$CF_VARDIR/cf-flags` with default settings for every run, as
`NAME=VALUE` lines. `CF_FLAGS` and then command line options override it.

| Name | Default | Purpose |
|---|---|---|
| `INFORM` | `0` | Show changes (`-I`) |
| `DRYRUN` | `0` | Dry run (`-n`) |
| `DEBUG` | `0` | Show debugging messages (`-d`) |
| `LOG` | `0` | `1` logs to `$CF_VARDIR/log`, `syslog` or `syslog:FACILITY` to the system log |
| `COPY_TYPE` | `mtime` | Default for `-copytype` |
| `VERIFY` | `none` | Default for `-verify` |
| `NEW_TIME` | `0` | Default for `-newtime` |
| `BACKUP` | `original` | Default for `-backup` |
| `TEMPDIR` | empty | Directory for temporary files. Empty means next to the target |
| `LOCK_WAIT` | `30` | Seconds to wait for a lock |
| `LOCK_EXPIRE` | `3600` | Seconds after which the holder of a lock may be killed |
| `DELETE_CORRUPT_DB` | `0` | Delete the checksum cache and retry if it is corrupt |

## site.ini

Settings for one module on all hosts, in `<module>/site.ini`. A `site.ini` at the
top of a `CF_PATH` directory is not read. The host's file (below) overrides it.

One `key=value` pair per line. Blank lines and lines starting with `#` are
ignored. Spaces around `=` and at the end of a line are **not** removed: they
become part of the key or value. Read by `LoadVars()` in `cf/bin/cf`.

```
# account/site.ini example
uid_range=1000:1999
gid_range=1000:1999
```

Defaults that the old `build.py` set via `auto_sitevars()`. Without them the
modules use the same values, except that an unset `reltag` means the package
manager's own configuration is left alone. Setting it to anything, even nothing,
makes `aptpkg` and `yumpkg` install the files they come with:

| Key | Default | Used by |
|---|---|---|
| `users` | `""` | account |
| `groups` | `""` | account |
| `uid_range` | `"1000:1999"` | account |
| `gid_range` | `"1000:1999"` | account |
| `matching_groups` | `0` | account |
| `make_homes_matching` | `""` | account |
| `make_homes_mode` | `""` | account |
| `required` | `""` | aptpkg, yumpkg, brew, package |
| `updates` | `all` | package, for `cf maint` |
| `reltag` | `""` | aptpkg, yumpkg (not useful with dnf5, which does not use `/etc/yum.conf`) |
| `environ` | `"debian"` or `"centos"` | yumpkg (`aptpkg` no longer uses it) |
| `services` | `""` | sysvinit |
| `dirs`, `days`, `exclude` | `""`, `10`, `""` | temp, for `cf maint` |
| `services_nostart` | `""` | sysvinit |

### Packages: `package` and the real module

`package` uses `yumpkg`, `aptpkg` or `brew`, depending on the system. Both sections can
have a `required` list. Configuring `package` handles both: first the list of the real
module, then its own. Use `[package]` for packages with the same name everywhere, and
the real module for the rest:

```
[package]
required=curl:git

[yumpkg]
required=@development-tools
```

Don't require a package in one list and remove it (`-name`) in the other: it would be
installed and removed again on each run.

`cf maint` updates installed packages if the host has a `[package]` section, even an empty
one. The setting `updates` says which:

| `updates` | Meaning |
|---|---|
| `all` | All updates (default) |
| `security` | Only security updates. Needs a distribution that marks them, such as Fedora, RHEL, AlmaLinux or Rocky Linux. CentOS does not, so nothing is updated there. An error with `aptpkg` and `brew`; on Debian and Ubuntu use `unattended-upgrades` and `updates=none` |
| `none` | Nothing |

- `[yumpkg]`, `[aptpkg]` or `[brew]` alone don't cause updates. `cf yumpkg:upgrade` and so on
  do it at once.
- It never restarts the system, which a new kernel needs.
- `aptpkg` keeps configuration files that were changed on the host.
- A dry run shows the command, not which packages have updates.
- Updates that take over an hour need a higher `LOCK_EXPIRE`, see
  `docs/writing-modules.md`.

### Temporary files: `temp`

`cf maint` removes old files below the directories listed here:

```
[temp]
dirs=/var/tmp/reports:/srv/app/cache
days=30
exclude=*.lock:important
```

| Setting | Meaning |
|---|---|
| `dirs` | Directories to clean up, with full paths. Nothing is removed without it |
| `days` | Remove files that were not read, written or changed in any way for this long. Default `10`, may have decimals |
| `exclude` | Patterns for names of files and directories to keep, such as `*.lock` |

- Removed files are gone: `cf` makes no backup of them. Try it with `cf -n -I temp:maint`.
- Subdirectories are cleaned up too, but not removed. Other file systems mounted there,
  sockets, pipes and devices are left alone. Links are removed, not followed.
- Top level directories other than `/tmp`, and system directories such as `/etc` or `/usr`,
  are refused. So are paths that contain a link. Use the real path.
- On systems with systemd, `/tmp` and `/var/tmp` are usually cleaned up by
  `systemd-tmpfiles` already, which knows about files that must stay. Don't list them there.

## PERHOST layout

Per-host variables are stored in `PERHOST/<host>.ini` relative to each
`CF_PATH` entry. The file contains `[module]` sections followed by `key=value`
pairs for that module. Only the first such file found in `CF_PATH` is used.

Section names may contain letters, digits, underscores and hyphens. Any other line
that starts with `[` and has no `=` is an error, and stops `cf` from using the file.
Only script modules can have a hyphen in their name.

`cf all` configures every module that has a section, even an empty one. `cf maint` runs
the maintenance of those that have any.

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

Older versions also had `<module>/PERHOST/<host>/host.ini`, for script modules that load
`$CF_SESSION/init.sh`. It is not used any more. If there is one, such a module shows a
warning. Move its settings to a section in the file above.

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
