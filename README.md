# cf-tools

A convergent configuration tool in the cfengine lineage. Pure Perl 5, no
required CPAN dependencies. Manages files, directories, links, packages,
services, and user accounts through a modular extension system.

## Non-goals

- Not a replacement for cfengine, Puppet, Chef, or Ansible.
- Not a build system. The `cfbuild`/`build.py` subsystem was removed; a
  replacement build engine is planned but not yet implemented.
- Not Windows software. POSIX only: Linux and macOS, with BSD planned.

## Prerequisites

- Perl 5 (5.26+ recommended; developed on 5.42)
- No required CPAN modules. Optional modules enable extra features:
  - `File::chmod` — symbolic mode strings (e.g. `g+w`)
  - `LWP` / `Crypt::SSLeay` / `IO::Socket::SSL` — URL fetching
  - `Digest::MD5` — MD5 checksums
  - `String::CRC::Cksum` — external checksum comparison

## Quick start

Run from a scratch tree without touching system state:

```sh
SCRATCH=$(mktemp -d)
mkdir -p "$SCRATCH/vardir" "$SCRATCH/inputs" "$SCRATCH/work"

# Dry run: create a file (reports what would happen, changes nothing)
CF_VARDIR="$SCRATCH/vardir" CF_PATH="$SCRATCH/inputs" \
    perl cf/bin/cf -n file "$SCRATCH/work/testfile"

# Actually create the file
CF_VARDIR="$SCRATCH/vardir" CF_PATH="$SCRATCH/inputs" \
    perl cf/bin/cf file "$SCRATCH/work/testfile"

# Copy a file
echo "hello" > "$SCRATCH/work/source.txt"
CF_VARDIR="$SCRATCH/vardir" CF_PATH="$SCRATCH/inputs" \
    perl cf/bin/cf copy "$SCRATCH/work/source.txt" "$SCRATCH/work/dest.txt"

rm -rf "$SCRATCH"
```

Operations of a module are run as `cf MODULE:OPERATION`, for example
`cf brew:install curl`. `cf helpmodcommands MODULE` lists them.

`cf all` configures all modules set up for the host. `cf maint` runs their periodic
maintenance, for modules that have a `maint` operation. With a `[package]` section, that
updates all packages. The `temp` module removes old files from directories you list.

`cf helpcommands` lists the commands, `cf helpmodules` the modules, and `cf man`
shows the manual. Use `-n` for a dry run and `-I` to see what changes.

## Platform support

Developed and tested on Linux (Fedora). The macOS code is not tested. BSD
is planned, and some code for it exists. The `package` module supports RHEL, CentOS, Fedora, Debian, Ubuntu and
macOS. Installing and removing has been tested on Fedora 44, AlmaLinux 9
and Ubuntu 22.04.

## Tree layout

```
cf/
  bin/
    cf              Main tool (single file, 7 packages)
    test-cf         Test suite (Test::More)
    test-rel        Tests for rel
    test-cflock     Lock test helper
    cf-tune         Checksum benchmark harness
    rel             POSIX sh release-tree snapshot tool
    COPYING         GPLv2 text (same as LICENSE)
  lib/cf/
    account/        User and group management module
    aptpkg/         apt/dpkg package module (Debian/Ubuntu)
    brew/           Homebrew package module (macOS)
    package/        Package dispatcher (yumpkg, aptpkg, or brew)
    sysvinit/       SysV init service control + init-template
    temp/           Removal of old temporary files
    yumpkg/         yum/dnf package module (RHEL/CentOS/Fedora)
docs/
    config-format.md    Configuration file formats
    writing-modules.md  Module authoring guide
LICENSE             GPLv2 text
```

## Documentation

| File | Contents |
|---|---|
| [AGENTS.md](AGENTS.md) | Rules for AI agents working in this repository |
| [ARCHITECTURE.md](ARCHITECTURE.md) | Package structure, module contract, state layout |
| [TESTING.md](TESTING.md) | How to run tests, what they cover, known gaps |
| [ROADMAP.md](ROADMAP.md) | Planned work (proposals, not commitments) |
| [STATUS.md](STATUS.md) | Current objective, verified results, next steps |
| [CHANGELOG.md](CHANGELOG.md) | Release history (none yet — starts at Unreleased) |
| [docs/config-format.md](docs/config-format.md) | Configuration file formats |
| [docs/writing-modules.md](docs/writing-modules.md) | Module authoring guide |

## License

GNU General Public License, version 2 or (at your option) any later version. See
[LICENSE](LICENSE).

## Origin and author

`cf` was written by Martin Andrews from 2003 to 2014, and published on GitHub in 2016.
This project is based on that version. It goes its own way now and does not aim to stay
compatible, but the ideas and much of the code are Martin's. Thank you, Martin!

Maintained by Mat Kovach.
