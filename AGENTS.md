# AGENTS.md

Rules for AI agents (and humans) working in this repository.

## Canonical references

| Concern | Canonical file |
|---|---|
| Purpose, quick start | `README.md` |
| Architecture, packages, module contract | `ARCHITECTURE.md` |
| Build/test commands | `TESTING.md` |
| Planned work, open decisions | `ROADMAP.md` |
| Current status, verified results | `STATUS.md` |
| Change history | `CHANGELOG.md` |
| Config file formats | `docs/config-format.md` |
| Module authoring | `docs/writing-modules.md` |
| Agent governance | This file |

## Architecture boundaries

Three layers, do not blur them:

1. **Engine** (`cf/bin/cf`) — core file operations, locking, logging,
   checksums, session management, command dispatch. Single file, seven
   packages. Changes here affect every module.
2. **Modules** (`cf/lib/cf/*/`) — Perl fragments loaded by `GetModule()` /
   `LoadPerlMod()`. Two styles: new (`cf.pl`, receives `$this_vars` hash) and
   old (`configure.pl`, variables interpolated into source). See
   `docs/writing-modules.md`.
3. **Tooling** (`cf/bin/rel`, `cf/bin/cf-tune`, `cf/bin/test-cflock`) —
   `rel` is production tooling for playbook release management.
   `cf-tune` and `test-cflock` are developer utilities.
   None are part of the `cf` runtime path.

## Build and test commands

```sh
# Syntax check
perl -c cf/bin/cf
perl -c cf/bin/test-cf

# Warning count (track before/after changes)
perl -wc cf/bin/cf 2>&1 | wc -l

# Run tests (must run from cf/bin due to Perl 5.26+ @INC change)
cd cf/bin && perl -I. test-cf

# Or with prove
cd cf/bin && prove -I. test-cf

# Run rel tests (shell script, uses scratch RELDIR)
cd cf/bin && sh test-rel
```

## Documentation freshness rule

Any change to behavior, architecture, commands, interfaces, or testing
strategy requires reviewing and updating affected documentation in the same
unit of work. If no doc update is needed, state why in the commit message.

## Prohibited actions

- Do not run `cf` as root. It defaults to `/var/lib/cf` at uid 0.
- Do not execute the `account`, `aptpkg`, `yumpkg`, or `sysvinit` modules.
  They call `useradd`, `apt-get`, `yum`, and service control commands.
- Do not push, tag, release, or publish without explicit principal sign-off.
- Do not rewrite inherited git history (no squashing, no authorship changes).
- Do not delete or skip tests to obtain a green result.
- Do not add CPAN dependencies without principal approval.
- Do not resolve open decisions recorded in `ROADMAP.md` — escalate them.

## Felicity Gate escalation

Before any state-mutating action (edit, commit, delete), verify:

1. **Standing** — within the authorized scope of the current task.
2. **Locution validity** — edits match existing code conventions.
3. **Blast radius** — working tree state known, revert path exists.
4. **Principal attestation** — required for: license changes, project name
   changes, public interface changes, publication, anything touching protected
   contracts. If unsure, stop and ask.

Escalate to the human principal when any gate fails.

## Handoff requirement

When completing a unit of work, update `STATUS.md` with:
- What was done (with command evidence)
- What could not be verified (and what would verify it)
- The next bounded unit of work

Do not write obligations into `STATUS.md` that you cannot execute. Mark
future work as `proposed`.
