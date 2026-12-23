# Changelog

No public release has ever been made. This changelog begins at `Unreleased`.

## Unreleased

### Removed

- **`cfbuild`/`build.py` subsystem** — Deleted the four Python 2 `build.py`
  files (`account`, `aptpkg`, `sysvinit`, `yumpkg`). These were the only
  files referencing `cfbuild`. The config format they produced is preserved
  in `docs/config-format.md`. **Breaking:** the build engine is gone; a
  replacement is planned (see `ROADMAP.md`).

- **Windows administration support** — Removed all Windows-specific code
  from `cf/bin/cf`: 12 subs (registry operations, Cygwin path conversion),
  the `$is_win` flag, the `$is_root` Windows fudge, the Cygwin root
  heuristic, `getos` Windows branches, and related POD entries. **Breaking:**
  POSIX only (Linux, macOS, BSD). Windows/Cygwin is no longer supported.

### Changed

- `cf/bin/cf` reduced from 4,576 to 4,286 lines (net -290) after Windows
  removal.
- `perl -wc` warning count reduced from 23 to 21 (two "called too early"
  prototype warnings eliminated with the Cygwin root detection block).
- `README.md` rewritten with purpose, prerequisites, quick start, tree
  layout, and docs index.

### Added

- `AGENTS.md` — rules for AI agents working in this repository
- `ARCHITECTURE.md` — package structure, module contract, state layout
- `TESTING.md` — test documentation
- `ROADMAP.md` — planned work and open decisions
- `STATUS.md` — current status and verified results
- `CHANGELOG.md` — this file
- `docs/config-format.md` — configuration file format specification
- `docs/writing-modules.md` — module authoring guide (skeleton)
