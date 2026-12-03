#!/usr/bin/env bash
set -euo pipefail

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/source/dot_pi/agent" "$tmp/home/.pi/agent"
cp "$repo/dot_pi/agent/modify_settings.json" "$tmp/source/dot_pi/agent/modify_settings.json"
settings="$tmp/home/.pi/agent/settings.json"
migration="$repo/.chezmoiscripts/run_once_after_14-seed-pi-profile-model.sh.tmpl"
if [[ ! -f "$migration" ]]; then
    echo 'Expected a one-time Pi default-model migration' >&2
    exit 1
fi

# Expected default per profile: work → GitHub Copilot, personal → CodingPass.
expect() {
    if [[ $1 == true ]]; then
        echo '.defaultProvider == "github-copilot" and .defaultModel == "claude-opus-5.5"'
    else
        echo '.defaultProvider == "codingpass" and .defaultModel == "claude-opus-5-5"'
    fi
}

chezmoi_sandbox() {
    local mlb=$1
    shift
    HOME="$tmp/home" chezmoi -c /dev/null --config-format=toml -S "$tmp/source" -D "$tmp/home" \
        --cache "$tmp/cache-$mlb" --persistent-state "$tmp/state-$mlb" \
        --override-data "{\"mlb\":$mlb,\"piPackages\":[]}" "$@"
}

for mlb in true false; do
    # A fresh Mac starts with its profile's default.
    rm -f "$settings"
    chezmoi_sandbox "$mlb" cat "$settings" | jq -e "$(expect "$mlb")" >/dev/null

    # An existing Mac's previous default changes once, without dropping Pi-owned state.
    printf '%s\n' '{"defaultProvider":"openrouter","defaultModel":"moonshotai/kimi-k3","theme":"custom","packages":["npm:pi-exa"]}' > "$settings"
    chezmoi_sandbox "$mlb" execute-template < "$migration" > "$tmp/migration.sh"
    HOME="$tmp/home" bash "$tmp/migration.sh"
    jq -e "($(expect "$mlb")) and .theme == \"custom\" and .packages == [\"npm:pi-exa\"]" "$settings" >/dev/null

    # Future applies leave a later Ctrl+S choice untouched.
    jq '.defaultProvider = "openai" | .defaultModel = "gpt-5.4"' "$settings" > "$tmp/next-settings.json"
    mv "$tmp/next-settings.json" "$settings"
    chezmoi_sandbox "$mlb" cat "$settings" | jq -e '.defaultProvider == "openai" and .defaultModel == "gpt-5.4"' >/dev/null
done

# Verify chezmoi's real run_once behavior: a later apply must not rerun migration.
mkdir -p "$tmp/source/.chezmoiscripts"
cp -p "$migration" "$tmp/source/.chezmoiscripts/"
for mlb in true false; do
    printf '%s\n' '{"defaultProvider":"openrouter","defaultModel":"moonshotai/kimi-k3"}' > "$settings"
    chezmoi_sandbox "$mlb" apply --force
    jq -e "$(expect "$mlb")" "$settings" >/dev/null
    jq '.defaultProvider = "openai" | .defaultModel = "gpt-5.4"' "$settings" > "$tmp/next-settings.json"
    mv "$tmp/next-settings.json" "$settings"
    chezmoi_sandbox "$mlb" apply --force
    jq -e '.defaultProvider == "openai" and .defaultModel == "gpt-5.4"' "$settings" >/dev/null
done
printf '%s\n' 'Pi default-model settings passed'
