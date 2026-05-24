#!/usr/bin/env bash
# shellcheck shell=bash
# config.sh - load flat key/value settings from pfwd.toml.

_config_value() {
  local file="$1"
  local key="$2"
  local line value
  [ -f "$file" ] || return 0
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    case "$line" in
      "#"*) continue ;;
    esac
    case "$line" in
      "$key"=*|"$key"[[:space:]]*=*)
        value="${line#*=}"
        value="$(printf '%s' "$value" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//; s/^\"//; s/\"$//')"
        printf '%s\n' "$value"
        return 0
        ;;
    esac
  done < "$file"
}

load_config() {
  local cfg registry host proto
  cfg="${PFWD_CONFIG:-$PWD/config/pfwd.toml}"
  registry="${PFWD_REGISTRY:-}"
  host="${PFWD_DEFAULT_HOST:-}"
  proto="${PFWD_DEFAULT_PROTO:-}"
  if [ -f "$cfg" ]; then
    [ -n "$registry" ] || registry="$(_config_value "$cfg" registry)"
    [ -n "$host" ] || host="$(_config_value "$cfg" default_host)"
    [ -n "$proto" ] || proto="$(_config_value "$cfg" default_proto)"
  fi
  [ -n "$registry" ] || registry="$HOME/.local/state/pfwd/registry.json"
  [ -n "$host" ] || host="127.0.0.1"
  [ -n "$proto" ] || proto="tcp"
  case "$registry" in
    "~/"*) registry="$HOME/${registry:2}" ;;
  esac
  PFWD_REGISTRY="$registry"
  PFWD_DEFAULT_HOST="$host"
  PFWD_DEFAULT_PROTO="$proto"
  export PFWD_REGISTRY PFWD_DEFAULT_HOST PFWD_DEFAULT_PROTO
}
