# Writing Modules

How to write configuration modules for `cf`. The examples have been run. For the
configuration files that modules read, see `docs/config-format.md`.

## Module styles

A module is a directory in one of the `CF_PATH` directories, named after the
module. `GetModule()` looks for these files, in this order:

1. **`cf.pl`** (preferred) — Perl code. All modules in this repository use it.
2. **`configure.pl`** (deprecated) — Perl code with settings pasted into the
   source. Kept for old external modules; do not use it for new ones.
3. **`configure`** (script style, deprecated) — any executable, run once per operation.

The first `CF_PATH` directory that has the module wins.

## A complete example

`motd/cf.pl` keeps a message file up to date:

```perl
# Example module: keep a message file up to date.
my $path = $this_vars->{path} // "/etc/motd";
my $text = $this_vars->{text} // "";
my $mode = $this_vars->{mode} // "644";

sub configure {
    my ($o) = get_options({}, @_);
    writefile(-mode => $mode, $path, $text);
}

my %show_opts = (
    UPPER => '',                  # flag: -upper
    U => 'UPPER',                 # alias: -u
    PREFIX => \&parse_string,     # takes a value: -prefix TEXT
    LOWER => '!UPPER',            # opposite: -lower turns UPPER off
);
sub show {
    my ($o, @args) = get_options(\%show_opts, @_);
    my $out = read_file($path);
    $out = uc($out) if $o->{UPPER};
    return ($o->{PREFIX} // "") . $out . "\n";
}
string_op('show', 'print the message');

sub is_current {
    my ($o) = get_options({}, @_);
    return -f $path && read_file($path) eq $text;
}
boolean_op('is_current', 'check the message');
```

With settings in `PERHOST/<host>.ini`:

```
[motd]
text=Welcome to myhost
```

Use it with:

```sh
cf -n -I require motd           # dry run, show what would change
cf -I require motd              # configure
cf motd:show -upper             # call an operation
cf motd:is_current && echo ok   # boolean result as exit status
cf helpmodcommands motd         # list operations
```

## The module fragment

`cf.pl` is evaluated inside a package `Cf::Module::<name>`, with `use strict` in
effect and these variables available:

| Variable | Contents |
|---|---|
| `$this_vars` | Reference to a hash of this module's settings |
| `$this_dir` | Absolute path of the module's directory |
| `$this_svc` | Object for this module; `$this_svc->require()` configures it first |

All functions listed under "Helper functions" are imported. Things to know:

- Code outside any function runs whenever the module is loaded, even for
  `helpmodcommands` or a dry run. Only read settings there.
- Always declare variables with `my`. Otherwise the module fails to load. Variables of
  the engine are not visible.
- The module name becomes part of a package name, so use only letters, digits and
  underscores. Script modules may also have hyphens, but their operations can't be
  called as `cf NAME:OPERATION` then, only configured.

### Registering operations

A function must be registered to be called as `cf <module>:<operation>`, as in
`cf brew:install curl`. This also says what happens to its result, and gives it a
description for `helpmodcommands`. Only `configure` and `maint` need
no registration.

| Declaration | On the command line |
|---|---|
| `string_op('name', 'brief')` | Result is printed, with no newline added |
| `boolean_op('name', 'brief')` | Exit status 0 if true, 1 if false |
| `null_op('name', 'brief')` | Result is ignored |

Other modules can call any function that the module defines, registered or not, but
none that it only imported.

To report failure, `die` with a message ending in a newline.

## Options: get_options

```perl
my ($o, @args) = get_options(\%table, @_);
```

This removes options from the front of the arguments and returns a hash reference
followed by the rest. Pass `{}` if there are no options; this still rejects
unknown ones. Each key of the table is an option name in upper case, with
underscores. Its value says how to handle it:

| Table value | Meaning |
|---|---|
| `''` | Flag. Sets the option to 1 |
| `\&parse_string` | Takes a value, passed through the function |
| `'OTHER'` | Another name for `OTHER` |
| `'!OTHER'` | Sets the flag `OTHER` to 0 |
| `'OTHER=VALUE'` | Sets `OTHER` to `VALUE` |

Value functions are `parse_string`, `parse_int`, `parse_float`, `parse_bool` or
your own. Your own gets the value and the hash of options so far. If it returns
`undef` nothing is stored, so it can store the result itself.

On the calling side:

- Case and the number of leading dashes don't matter, and `-` equals `_`:
  `-skip-missing` and `--SKIP_MISSING` are the same.
- Values are given as `-prefix TEXT` or `-prefix=TEXT`.
- Flags can be turned off with `-no-NAME`, or set with `-NAME-is yes|no`.
  `-NAME=0` does **not** turn a flag off: the value is ignored.
- Options end at the first argument without a dash, or at `--`. Put `--` before
  arguments that may start with a dash.
- An unknown option is an error.

## The configure lifecycle

`configure` is the operation that brings the host to the wanted state. It should
only change what is not right yet, so that running it again changes nothing. The
helper functions work that way.

| Started by | Behavior |
|---|---|
| `cf require NAME`, `$module->require()` | Runs `configure` once per session, while holding the lock `NAME:require` |
| `cf all` | Requires every module that has a section in the host's file. Carries on after a failure and reports the failed modules at the end |
| `cf NAME:configure` | Always runs it, without the lock or recording the result |

A session is one top-level `cf` command and everything it starts, linked by
`CF_SESSION`. The result is recorded in `$CF_SESSION/configured/NAME`. If
`configure` failed, requiring the module again in that session is an error.

If a module needs another one, require it at the start of `configure`:

```perl
get_module("account")->require();
```

Any operation of another module can be called the same way:
`get_module("package")->install("nginx")`.

### Maintenance

A module can define `maint` for work that is due from time to time, such as updating
packages or removing old files:

```perl
sub maint {
    my ($o) = get_options({}, @_);
    tidy(-recurse => 9, -mtime => 7, "/var/cache/app");
}
```

`cf maint` runs it for every module that has a section in the host's file, in
alphabetical order, and skips modules without it. Like `cf all` it carries on after a
failure and reports the failed modules at the end. `cf NAME:maint` runs it for one module.

- It does not configure anything first. Call `$module->require()` on what it needs.
- `cf maint` and `cf all` never run at the same time. The second one waits for
  `LOCK_WAIT` seconds, and then fails.
- If it takes longer than `LOCK_EXPIRE` (an hour), another `cf all` or `cf maint` may
  kill it. Raise that for all of them if needed.
- Script modules are skipped, as they might ignore the operation and configure instead.

### Dry run

With `-n`, operations still run, but the helpers only report what they would
change. If you change something without them, check first:

```perl
if (updating()) {
    # really make the change
}
markchange("rebuilt the index");
```

`read_command`, backticks and `system` always run their command, so only use them
for commands that change nothing. Use `run` for commands that do.

### Reacting to changes

```perl
my $before = changes();
writefile("/etc/app.conf", $content);
run("app", "reload") if changes($before);
```

## Script-style modules (`configure`) — deprecated

Don't use these for new modules. They make changes by running `cf` commands, and `cf`
should not run itself. They still work, but show a warning. To port one, write a `cf.pl`
that calls the same functions directly: `cf write FILE TEXT` becomes
`writefile(FILE, TEXT)`, and `$name` from the settings becomes `$this_vars->{name}`.

The script is run as `configure OPERATION ARG ...`. Exit status 0 means success.
Its settings are loaded with `initshellmodule`:

```sh
#!/bin/sh
eval `cf initshellmodule $0`
case "$1" in
configure) cf write /etc/greeting "$greeting from $cf_host" ;;
*) echo "unknown operation: $1" >&2; exit 1 ;;
esac
```

- Each setting becomes a shell variable. `cf_host`, `cf_svcdir` (the module's
  directory), `CF_SESSION` and `CF_UNAME` are set too.
- Values are placed in single quotes without escaping. A value containing a
  single quote breaks the script, or runs as shell code.
- The script runs in a dry run too. `cf` commands inside it inherit the dry run,
  but guard anything else with `if cf updating; then ... fi`.
- The directory of the running `cf` is put first in `PATH`.
- Results can't be registered, and `helpmodcommands` does not work.

## Old-style modules (`configure.pl`) — deprecated

These get settings as Perl variables pasted into their source
(`my $key = 'value';`), so a value containing a single quote breaks them. Settings
named `svc_*` become module objects. To port one to `cf.pl`, use
`$this_vars->{key}` for settings and `get_module("name")` for modules.

## Helper functions

Functions that change things obey dry run and report each change. `[OPTS]` marks
the ones that take the common options below.

### Files

| Function | Purpose |
|---|---|
| `file([OPTS], PATH ...)` | Create an empty file if missing, and set attributes |
| `touch([OPTS], PATH ...)` | Set the modification time to now, creating the file if needed |
| `fix([OPTS], PATH ...)` | Set attributes of existing files |
| `directory([OPTS], PATH ...)` | Create directories, and set attributes. Follows links |
| `makelink([OPTS], TARGET, LINK)` | Create a symbolic link |
| `copy([OPTS], SRC, DEST)` | Copy a file, or a tree with `-recurse` |
| `rcopy([OPTS], URL, DEST)` | Copy from a URL that has a table of contents |
| `toc([OPTS], DIR)` | Write a table of contents, for use by `rcopy` |
| `tidy([OPTS], PATH ...)` | Remove files, and directories with `-rmdir` |
| `disable([OPTS], PATH)` | Remove, or rotate with `-rotate N` |
| `geturl([OPTS], URL [, DEST])` | Download to a file, or return the contents |
| `gettemp([OPTS], DEST)` | Path for preparing a new version of `DEST` |
| `movetemp([OPTS], TEMP)` | Move that file into place |

### File contents

| Function | Purpose |
|---|---|
| `writefile([OPTS], PATH, TEXT)` | Replace the contents. A newline is added |
| `setline([OPTS], PATH, PATTERN, LINE)` | Replace the line matching the pattern, or add it. More than one match is an error |
| `deletelines([OPTS], PATH, PATTERN)` | Delete all matching lines |
| `str_setline(TEXT, PATTERN, LINE, NAME)` | As `setline`, on a string. `NAME` is for messages |
| `str_deletelines(TEXT, PATTERN, NAME)` | As `deletelines`, on a string |
| `read_file(PATH)` | Contents without the final newline |
| `read_dir(PATH)` | Names in a directory |
| `load_vars(PATH)` | List of keys and values from a `key=value` file |

Patterns are Perl regular expressions. Quote text that comes from settings with
`\Q...\E`, or `.` in a name will match any character.

`writefile`, `setline`, `deletelines` and `geturl` keep the mode of an existing file, and its
owner and group where permitted, unless options say otherwise.

### Commands

| Function | Purpose |
|---|---|
| `run([OPTS], COMMAND, ARG ...)` | Run a command that changes something. Fails if it does. Skipped in a dry run |
| `read_command([-quiet], COMMAND, ARG ...)` | Return the output of a command. Always runs |

Neither uses a shell. Separate arguments are passed exactly as they are, so don't add
quotes for a shell. A single string, such as `"uname -m"`, is split at spaces. If it has
characters that are special to a shell, it is an error. If you do need a shell, ask for
it, and never put text you don't control in the command:
`read_command('sh', '-c', 'ps ax | wc -l')`.

`read_command -quiet` hides error output of the command.

Options of `run`: `-user NAME` (error if `cf` can't switch to that user),
`-chdir DIR`, `-timeout SECONDS`, `-preview` (run even in a dry run) and
`-sloppy-daemon` (disconnect input and output).

### System information

| Function | Purpose |
|---|---|
| `getos([PART])` | `name`, `version`, `class`, `cpu`, `os`, `all` or `platform`. The name is `rhel` on CentOS, AlmaLinux and Rocky Linux too, and `ubuntu` on Ubuntu (read from `/etc/os-release`) |
| `get_host()` | Name used to find this host's configuration |
| `get_hostname()` | Real host name |
| `get_uname()` | Output of `uname`. Prefer `getos` |
| `getmount(PATH)` | Mount point of a path |
| `fileinfo([OPTS], PATH)` | Object with `type` (`FILE`, `DIR`, `LINK`, `SPECIAL` or `NONE`), `size`, `mtime`, `perm`, `uid`, `gid` and others. `->exist` is true unless the type is `NONE` |
| `glob2pat(GLOB)` | Convert a glob to a regular expression |

### Changes and messages

| Function | Purpose |
|---|---|
| `updating()` | True unless this is a dry run |
| `changes([COUNT])` | Number of changes so far, or since `COUNT` |
| `markchange(TEXT)` | Report a change made without the helpers |
| `inform(TEXT)`, `warning(TEXT)`, `error(TEXT)`, `debug(TEXT)` | Messages. `inform` needs `-I` and `debug` needs `-d` to be shown. `error` does not stop the module |
| `showlog()` | Print the log file |

### Modules and options

| Function | Purpose |
|---|---|
| `get_module(NAME)` | Object for another module |
| `call_module(NAME, OPERATION, ARG ...)` | Call an operation of another module |
| `requiremodule(NAME ...)` | Configure modules if not done in this session |
| `get_options(TABLE, ARG ...)` | Parse options, see above |
| `parse_string`, `parse_int`, `parse_float`, `parse_bool`, `parse_enum` | Convert option values. `parse_enum(VALUE, CHOICE ...)` must be wrapped in a function |
| `null_op`, `string_op`, `boolean_op` | Register operations, see above |

These are also imported but meant for the command line: `helpcommands`,
`helpmodcommands`, `helpmodules`, `initshellmodule`, `purge`, `testmod` and
`parse_args`.

### Common options

| Option | Purpose |
|---|---|
| `-user`, `-group`, `-mode` | Attributes to set. Symbolic modes such as `g+w` need `File::chmod` |
| `-dirmode` | Mode for directories, if different |
| `-recurse N` | Levels to descend. The default is not to |
| `-follow`, `-nofollow` | Follow a symbolic link, or not |
| `-include GLOB`, `-exclude GLOB` | Choose files. The first match wins; everything else is included, except in `tidy` with any of these options. A glob containing `/` is matched against the whole path. `%` matches across `/` |
| `-skipmissing` | Ignore missing files |
| `-changetype` | Allow replacing a file by a directory, link and so on |
| `-purge` | Remove files that are not in the source (`copy`, `rcopy`) |
| `-copytype TYPE` | How to compare: `mtime` (default), `cksum`, `md5`, `binary`; or `hardlink`, `softlink` instead of copying |
| `-verify TYPE` | Check the copy: `none` (default), `cksum`, `md5`, `binary` |
| `-newtime` | Don't keep the source's modification time |
| `-backup TYPE` | `original` (default, first version only), `last`, `all`, `none` |
| `-backupdir DIR` | Where to keep backups |
| `-age DAYS`, `-mtime DAYS`, `-ctime DAYS` | For `tidy`: only files at least this old. `-age` uses the access time |
| `-rmdir`, `-rotate N`, `-prepend BOOL`, `-field cksum\|md5` | For `tidy`, `disable`, `setline` and `toc` |

Unknown options are errors, but an option that a function doesn't use is silently
ignored.

## System or user scope

`cf` has no explicit notion of scope yet (Stream 1 in `ROADMAP.md`). Run as root,
it keeps state in `/var/lib/cf`; otherwise in `~/.cf`. A module can't rely on
having root, and there is no built-in way to gain it. Setting an owner, or
`run -user` for another user, fails without it.

## Testing modules

Try a module against scratch directories first, starting with a dry run:

```sh
SCRATCH=$(mktemp -d)
mkdir -p "$SCRATCH/inputs/PERHOST"
cp -r mymodule "$SCRATCH/inputs/"
printf '[mymodule]\nkey=value\n' > "$SCRATCH/inputs/PERHOST/testhost.ini"
export CF_VARDIR="$SCRATCH/var" CF_PATH="$SCRATCH/inputs" CF_HOST=testhost
cf -n -I require mymodule
```

This only redirects `cf`'s own state and configuration. Paths inside the module are
still real, so make them settings and point those at the scratch directory.

Things to check: a dry run changes nothing, a second run reports no changes, and
missing settings have safe defaults.

For tests in `cf/bin/test-cf`, load the module with `Cf::GetModule("name")` and
call its operations. The `account`, `aptpkg`, `yumpkg` and `sysvinit` modules must
not be executed (see `AGENTS.md`), and `brew` operations install software; test
those by loading or compiling them, inspecting their source, or extracting single
functions.
