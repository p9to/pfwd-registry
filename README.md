# pfwd-registry

Local port forwards tend to live in shell history, browser notes, or a tmux pane. This repository keeps them in a small JSON registry and checks for host/port/protocol conflicts before a new entry is accepted. The command surface is intentionally narrow: one entry point, one config file, and plain text output that is easy to inspect in a terminal.

## Behavior
- `bin/pfwd add NAME PORT` writes a forward to the registry, using `default_host` and `default_proto` from `config/pfwd.toml` when flags are omitted.
- Names are unique. A repeated name is rejected before the registry is touched.
- Conflict detection compares host, port, and protocol. The same port can be registered on a different host or protocol.
- `check` exits 1 on a conflict and 0 when the tuple is available, so it composes with shell conditionals.
- Writes are atomic: the registry is serialized to a temporary file and moved into place.
- `list` prints a space-separated table; `show` prints one JSON object; `remove` deletes by name.

## Registry shape
The file contains a single `forwards` array. Entries are sorted by host, port, protocol, and name after every write. Each object carries `name`, `host`, `port`, `proto`, and `note`.

## Usage
```sh
export PFWD_CONFIG="$PWD/config/pfwd.toml"
bin/pfwd init
bin/pfwd add api 8080 --note 'local api'
bin/pfwd add metrics 9090 --host 0.0.0.0
bin/pfwd check 8080
bin/pfwd list
```

A conflict check can guard a script:
```sh
if ! bin/pfwd check 8080 --host 127.0.0.1; then
  printf 'port 8080 is already registered\n' >&2
  exit 1
fi
```

## Caveats
- The registry is a local coordination file, not a firewall or tunnel manager. It records intent only.
- TOML parsing is deliberately small: flat `key = "value"` lines. Nested TOML is outside scope.
- The JSON file is human-editable, but concurrent writers should be serialized by the caller.
- Protocol values are limited to `tcp` and `udp`.

## Tests
```sh
bash tests/run_tests.sh
```
