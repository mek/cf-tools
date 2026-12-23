# Status

Last updated: 2025-12-23

## Current objective

Bootstrap the repository: two bounded removals (cfbuild/build.py subsystem,
Windows administration support) plus governance documentation skeleton and a
reproducible smoke test. **Status: complete.**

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
