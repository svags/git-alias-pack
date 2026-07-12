# git-alias-pack

Git aliases and a pre-push guard for teams that want short commands without letting a force push slip through.

## Quick start

```sh
git clone https://github.com/svags/git-alias-pack.git
cd git-alias-pack
./bin/git-alias-pack --print
./bin/git-alias-pack --write ~/.config/git/alias-pack.gitconfig
```

Add the include to `~/.gitconfig`:

```ini
[include]
    path = ~/.config/git/alias-pack.gitconfig
```

## Commands

| command | purpose |
| --- | --- |
| `./bin/git-alias-pack --print` | print generated include file |
| `./bin/git-alias-pack --write PATH` | write include file, idempotent |
| `./bin/git-alias-pack --check` | parse `gitconfig.toml` only |
| `./bin/guard-force-push REMOTE URL` | validate pre-push stdin |
| `./hooks/pre-push` | wrapper used by Git |

## Flags and environment

| flag | default | effect |
| --- | --- | --- |
| `--print` | on | write generated config to stdout |
| `--write PATH` | config `include_path` | write generated config to PATH |
| `--check` | off | validate TOML and exit |
| `ALLOW_PROTECTED_FORCE` | `0` | set to `1` to allow protected force pushes |

`gitconfig.toml` holds alias definitions and the protected branch patterns. The guard reads `guard.protected` on every push, so updates apply without regenerating the include file.

## Sample output

```sh
$ ./bin/git-alias-pack --print
[alias]
    st = status --short --branch
    lg = log --oneline --graph --decorate
    co = checkout
    br = branch --sort=-committerdate
    last = log -1 --stat
[alias-pack]
    protected = main master release/*
    overrideEnv = ALLOW_PROTECTED_FORCE
```

The pre-push hook receives lines like `refs/heads/main <local> refs/heads/main <remote>` and blocks non-fast-forward updates to protected branches.

## Tests

```sh
./tests/check-pack.sh
```

The test script parses `gitconfig.toml` with Python's `tomllib`, checks generated aliases, and exercises the force-push guard in a temporary repository.
