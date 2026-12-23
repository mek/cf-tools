# Writing Modules

**Status: SKELETON — many sections are TODO.**

This document describes how to write configuration modules for `cf`. It is
incomplete. Sections marked TODO need to be written from code analysis or
from a working example.

## Module styles

`cf` supports three module styles, checked in this order by `GetModule()`:

1. **`cf.pl`** (new style, preferred) — Perl fragment receiving `$this_vars`.
   All modules in this repository use this style.
2. **`configure.pl`** (old style, deprecated) — Perl fragment with variables
   interpolated into source. The loading mechanism is retained for backward
   compatibility but no modules use it. Do not write new modules in this style.
3. **`configure`** (script style) — External executable invoked per method

## New-style modules (`cf.pl`)

### The module fragment

A `cf.pl` file is a Perl fragment, not a standalone script. It is `eval`'d
into a generated package `Cf::Module::<name>` with these variables in scope:

```perl
my $this_svc;   # Cf::ModuleWrap object wrapping this module
my $this_dir;   # Absolute path to the module's directory
my $this_vars;  # Hashref of configuration variables for this module
```

The fragment has access to all functions exported by the `Cf` package:
`file`, `copy`, `directory`, `makelink`, `tidy`, `run`, `setline`,
`writefile`, `geturl`, `deletelines`, `disable`, `touch`, `changes`,
`updating`, `get_options`, `parse_string`, `parse_int`, `parse_bool`,
`parse_enum`, `parse_mode`, `getos`, `get_uname`, `get_module`, and others.

### Example skeleton

```perl
# cf.pl — new-style module
use strict;

my $setting = $this_vars->{setting} // "default";

sub configure {
    my ($o) = get_options({}, @_);
    # ... configuration logic ...
}

sub my_operation {
    my ($o, @args) = get_options({}, @_);
    # ... operation logic ...
    return 1;
}
boolean_op('my_operation');
```

### Registering operations

Operations are registered with result type declarations:

```perl
null_op('op_name', 'brief description');     # No return value
string_op('op_name', 'brief description');   # Returns a string
boolean_op('op_name', 'brief description');  # Returns boolean (exit code)
```

### TODO: get_options in detail

TODO: Document the option parsing system (`%parse_opt`, aliases, inversions,
boolean flags, `NO_` prefix, `_IS` suffix).

### TODO: The configure lifecycle

TODO: Document when `configure` is called, how `require()` works, the
`configured/` session flags, and the locking behavior (`lockop`).

## Old-style modules (`configure.pl`) — DEPRECATED

**Do not write new modules in this style.** The loading mechanism is retained
for backward compatibility with external modules, but all modules in this
repository have been ported to `cf.pl`.

### Variable interpolation (historical reference)

Old-style modules had config variables interpolated directly into the source
by `LoadPerlMod()`:

```perl
$global_defs .= sprintf('my $%s = \'%s\';', $key, $vars{$key});
```

This had a quote-escaping defect: values containing single quotes would
break the generated code. The `svc_*` prefix was used for module references:

```perl
$global_defs .= sprintf('my $%s = Cf::GetModule(\'%s\');', $key, $vars{$key});
```

New-style modules use `$this_vars->{key}` for config values and
`get_module("name")` for module references, avoiding both issues.

## Script-style modules (`configure`)

### TODO: Script contract

TODO: Document how script modules are invoked (`script method args...`),
the `initshellmodule` helper, and the `init.sh` session environment.

## Configuration variables

Modules receive configuration from two sources, merged with host-specific
values taking precedence:

1. `$this_dir/site.ini` — module-specific site variables (simple `key=value`)
2. `PERHOST/<host>.ini` `[module]` section — per-host overrides

See `docs/config-format.md` for the full format.

### TODO: What a module may assume about scope

TODO: Document what modules can assume about system vs user scope, root vs
non-root, and privilege escalation. (This is a planned future direction —
see `ROADMAP.md`.)

## Available helper functions

### TODO: Complete function reference

TODO: Document all exported `Cf` functions available to modules, organized
by category (file operations, process control, logging, introspection).

## Testing modules

### TODO: Module testing strategy

TODO: Document how to test modules. Currently `test-cf` has zero module
coverage. A test strategy needs to be defined.
