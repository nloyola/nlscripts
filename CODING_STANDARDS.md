# Coding Standards

The rules code in this repository is held to. Code review checks changes against this file and reports a breach as a finding, citing the rule. [README.md](README.md) and [VALIDATION.md](VALIDATION.md) cover the layout and dependencies; this file covers what the scripts themselves must look like.

These rules apply to the active scripts at the repository root and in `lib/`. `legacy/` and `archive/` are kept for reference and are not held to them.


## Layout

- An active script is a real file at the repository root, at a stable path: `~/.local/bin` links point at these paths, so a rename breaks every host.
- A script wanted on `PATH` is listed in its group in home_config's `nix/nlscripts.nix`; that list, not the directory, is the inventory of what is used.
- Code shared between scripts lives in `lib/` and is sourced, not run (`lib/home-config-hosts.sh`). A script finds `lib/` through `$(dirname "$(readlink -f "$0")")`, because it is invoked through a `~/.local/bin` symlink.
- The home_config host list is `nix/hosts/` in home_config, read through `hc_hosts`. Never hard-code a host list in a script; a new host adds a row to `hc_local_host` and to `hostMap` in `nix/hm-switch.nix`.


## Script header

- Every script opens with a comment block: one line on what it is for, then each usage form with its flags, then the exit statuses.
- Decisions a reader would otherwise undo are explained in capitalised paragraphs (`WHY ...`, `THE ...`, `NOTHING IS REPAIRED.`), as in `update-all-hosts`, `gpg-unlock-all` and `qs-theme`.
- Every environment override is named in the header, with what it relocates and, when it exists only for tests, which test uses it.
- A Python script puts the same content in its module docstring (`qs-agent-usage`).


## Shell

- Shebang `#!/bin/sh` for POSIX scripts, `#!/usr/bin/env bash` or `#!/usr/bin/env python3` otherwise. Scripts sourced from `lib/` are POSIX sh.
- Run strict: `set -u` at minimum; bash scripts use `set -uo pipefail`, adding `-e` where the script should stop at the first failure (`build_*`, `connect-airpods`).
- Errors go to stderr, prefixed with the script's name, through a `die()` helper. A usage error exits 2.
- Overrides are `<SCRIPT>_<THING>` variables read once at the top with a default (`UPDATE_ALL_HOSTS_SSH=${UPDATE_ALL_HOSTS_SSH:-ssh}`), so a test can replace every external dependency.
- State goes under `${XDG_STATE_HOME:-$HOME/.local/state}/<script>`, logs included, with a `latest` link where there are several runs.
- Write files atomically: `mktemp` beside the target, then `mv -f` over it, removing the temporary on failure (`replace_file` in `qs-theme`).
- shellcheck clean at warning level with `-x`. A deliberate exception is a `# shellcheck disable=SCxxxx # reason` directive on the line; a sourced file gets a `# shellcheck source=` directive.


## Behaviour

- A script that acts across hosts or against an upstream reports by default and changes things only behind an explicit flag (`omarchy-update --write`, `qs-theme refresh --write`). It never repairs silently: a dirty tree, an unknown host key or a clobbered file is reported with a hint and left alone.
- Multi-host scripts finish with one line per host and exit 0 when all are fine, 1 when one failed and 2 when one could not be answered. Not knowing outranks a known failure. A usually-off host (`hc_occasional`) that is off counts as neither.
- A secret never passes through argv, the environment, a file or a log. `gpg-unlock-all` sends the passphrase on ssh's stdin; `qs-pass-copy` lists entry names only and leaves decryption to `pass -c`.


## Quickshell scripts (qs-*)

- A `qs-*` script that feeds the bar prints one JSON document on stdout, and prints a well-formed document (`{}` or one with an `error` field) on every failure path, so the bar degrades to an empty card instead of blanking.
- Inputs read from the system (sysfs, a CLI's output) can be redirected by an override (`QS_VPN_SYSFS`, `QS_VPN_FORTI_CMD`) so the parsing can be driven from fixtures.


## Workarounds

- **Fix the cause, not the symptom.** Before changing a script to make a failure go away, reproduce it and find out why it happens. Each of these is a workaround unless the cause is understood and cannot be fixed here: a retry, a `sleep` or longer timeout, an `|| true` or `2>/dev/null` that swallows an error, a skipped or loosened test case, a special case for one host or one bad input, a shellcheck directive added to get past a warning.
- **A workaround needs an open issue.** It is acceptable only when the cause lies outside this repository (an upstream bug, a distribution's packaging, a quirk of one host's hardware) or the real fix is deliberately deferred. File the issue for the real fix before writing the workaround, or link the upstream one.
- **Mark it where it lives.** The comment at the workaround says what it works around and names the issue whose fix removes it, e.g. `# pulsemixer drops the first volume change after a sink switch; remove with #12.` A workaround without an issue number is a review finding.
- **Say so in the commit.** A commit that adds a workaround says so in its message, with the issue number, so it is not read as a fix.


## Testing

- The test suite should not have tests that are tautological, or too structure-sensitive, or where stubs don't match reality.
- A script's tests live either here as `test-<script>.sh`, or in home_config beside the config whose behaviour they cover (`scripts/tests/update-all-hosts-test.sh`, `user/.config/theme/tests/theme-test.sh`). Both name the script under test through an override (`QS_OSD_SCRIPT`, `UPDATE_ALL_HOSTS_BIN`), so the suite can be run against an older revision to show which cases it fails.
- Tests are hermetic: a `mktemp -d` scratch directory removed by a `trap`, and fakes on a scratch `PATH` for `ssh`, `pulsemixer`, `sudo`, `iptables` and the like. Nothing touches real audio, the firewall, the network or another host.
- Each suite reports every failing case by name and exits non-zero when any case failed.
