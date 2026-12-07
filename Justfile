# Nix command with experimental features

nix := "nix --experimental-features 'nix-command flakes'"
hosts_config := "modules/config/hosts.toml"
users_config := "modules/config/users.toml"

# Show this help message
help:
    @just --list --unsorted

# Enter development shell
dev:
    {{ nix }} develop

# Generate flake.nix using flake-file
flake:
    {{ nix }} run .#write-flake
    {{ nix }} flake lock

# Show all configured hosts
list-hosts:
    #!/usr/bin/env bash
    set -euo pipefail
    tomlq -r 'del(.defaults) | to_entries[] | {
            key: .key,
            hostname: (.value.hostname // ""),
            type: .value.type,
            description: .value.description,
            cpu: (.value.hardware.cpu // ""),
            gpu: (.value.hardware.gpu // "")
        } |
        "\(.key)\(if .hostname != "" then " (\(.hostname))" else "" end),\(.type),\(.description),\(.cpu),\(.gpu)"
    ' {{ hosts_config }} | \
    gum table --columns "Name,Type,Description,CPU,GPU" --separator "," --border rounded --border.foreground 212 --print

# List all configure users
list-users:
    #!/usr/bin/env bash
    set -euo pipefail
    tomlq -r 'del(.defaults) | to_entries[] | {
            key: .key,
            name: .value.name,
            email: .value.email,
        } |
        "\(.key),\(.name),\(.email)"
    ' {{ users_config }} | \
    gum table --columns "Username,Name,Email" --separator "," --border rounded --border.foreground 212 --print

# Show host configuration
show-host host="":
    #!/usr/bin/env bash
    set -euo pipefail

    if [ -z "{{ host }}" ]; then
        HOST=$(just _pick-host)
    else
        HOST="{{ host }}"
    fi

    RESOLVED=$(just _resolve-host "$HOST")
    DISPLAY_NAME=$(tomlq -r ".\"$RESOLVED\".hostname // \"$RESOLVED\"" {{ hosts_config }})

    tomlq ".\"$RESOLVED\"" {{ hosts_config }}

# Show user configuration
show-user user="":
    #!/usr/bin/env bash
    set -euo pipefail

    if [ -z "{{ user }}" ]; then
        USER=$(just _pick-user)
    else
        USER="{{ user }}"
    fi

    tomlq ".\"$USER\"" {{ users_config }}

# Full system install
install host="" disk="":
    #!/usr/bin/env bash
    set -euo pipefail

    if [ -z "{{ host }}" ]; then
        HOST=$(just _pick-host)
    else
        HOST="{{ host }}"
    fi

    RESOLVED=$(just _resolve-host "$HOST")

    gum style --border double --padding "1 2" --border-foreground 212 \
        "Installing NixOS for: $RESOLVED"
    echo

    # Show configuration summary
    tomlq ".\"$RESOLVED\".hardware | {disk, ram, cpu, gpu}" {{ hosts_config }}
    tomlq ".\"$RESOLVED\" | {type}" {{ hosts_config }}
    echo

    gum confirm "Proceed with installation?" || exit 0

    # Run disko
    just disko "$RESOLVED" "{{ disk }}"

    # Run nixos-install
    just nixos-install "$RESOLVED"

    echo
    gum style \
        --foreground 212 --border-foreground 212 --border double \
        --align center --width 60 --margin "1 2" --padding "1 4" \
        "✓ Installation complete!"

    echo
    gum style --foreground 242 "Next steps:"
    echo "  cd /mnt && nixos-enter"
    echo "  exit && reboot"

# Partition and format disks
disko host="":
    #!/usr/bin/env bash
    set -euo pipefail

    if [ -z "{{ host }}" ]; then
        HOST=$(just _pick-host)
    else
        HOST="{{ host }}"
    fi

    RESOLVED=$(just _resolve-host "$HOST")
    DISK=$(just _get-host-disk "$RESOLVED")

    gum style --border double --padding "1 2" --border-foreground 196 \
        "⚠ DESTRUCTIVE OPERATION ⚠"
    echo
    gum style --foreground 196 --bold "This will DESTROY all data on: $DISK"
    echo
    gum style --foreground 242 "Target host: $RESOLVED"
    echo

    if ! gum confirm "Are you absolutely sure?"; then
        gum style --foreground 242 "Aborted."
        exit 0
    fi

    gum style --foreground 220 "Starting in 5 seconds... (Ctrl+C to abort)"
    sleep 5

    sudo {{ nix }} run github:nix-community/disko -- \
        --mode disko --flake .#$RESOLVED

# Install NixOS
nixos-install host="":
    #!/usr/bin/env bash
    set -euo pipefail

    if [ -z "{{ host }}" ]; then
        HOST=$(just _pick-host)
    else
        HOST="{{ host }}"
    fi

    RESOLVED=$(just _resolve-host "$HOST")

    gum style --foreground 212 "Installing NixOS for: $RESOLVED"

    SUBS="$({{ nix }} eval .#nixosConfigurations.$RESOLVED.config.nix.settings.extra-substituters --json | jq -r 'join(" ")')"
    KEYS="$({{ nix }} eval .#nixosConfigurations.$RESOLVED.config.nix.settings.extra-trusted-public-keys --json | jq -r 'join(" ")')"

    sudo nixos-install --verbose --flake .#$RESOLVED \
        --option extra-substituters "$SUBS" \
        --option extra-trusted-public-keys "$KEYS"

# Add new host (interactive)
add-host name="":
    #!/usr/bin/env bash
    set -euo pipefail

    # Get host name
    if [ -z "{{ name }}" ]; then
        NAME=$(gum input --placeholder "Host name (e.g., kamui)")
    else
        NAME="{{ name }}"
    fi

    # Run the add-host script
    ./scripts/add-host.sh "{{ hosts_config }}" "$NAME"

# Remove host (interactive)
remove-host name="":
    #!/usr/bin/env bash
    set -euo pipefail

    # Get host name
    if [ -z "{{ name }}" ]; then
        NAME=$(just _pick-host)
    else
        NAME="{{ name }}"
    fi

    RESOLVED=$(just _resolve-host "$NAME")

    # Run the remove-host script
    ./scripts/remove-host.sh "{{ hosts_config }}" "$RESOLVED"

# Update flake inputs (interactive multi-select with fuzzy filter)
update flake="" operation="":
    #!/usr/bin/env bash
    set -euo pipefail

    get_inputs() {
        {{ nix }} flake metadata --json 2>/dev/null | jq -r '.locks.nodes.root.inputs | keys[]' || true
    }

    update() {
        local INPUTS="${1:-$(get_inputs)}"
        local -a ARGS
        read -r -a ARGS <<<"$(echo "$INPUTS" | tr '\n' ' ')"

        if [[ ${#ARGS[@]} -eq 0 ]]; then
            gum style --foreground 196 "✗ No inputs found to update"
            return 1
        fi

        {{ nix }} flake update "${ARGS[@]}"

        echo
        gum style --foreground 212 "✓ Flake updated successfully"

        if [[ -n "{{ operation }}" ]]; then
            just rebuild "{{ operation }}" no
        fi
    }

    if [[ "{{ flake }}" == "all" ]]; then
        update
        exit 0
    fi

    if [[ -z "{{ flake }}" ]]; then
        INPUTS=$({{ nix }} flake metadata --json | jq -r '.locks.nodes.root.inputs | keys[]' 2>/dev/null || echo "")

        if [ -z "$INPUTS" ]; then
            gum style --foreground 196 "✗ Failed to read flake inputs"
            exit 1
        fi

        SELECTION=$(echo -n "$INPUTS" | gum filter --no-limit --placeholder "Type to filter... (tab to select, enter to confirm)")

        if [ -z "$SELECTION" ]; then
            gum style --foreground 242 "No inputs selected"
            exit 0
        fi
    else
        SELECTION="{{ flake }}"
    fi

    update "$SELECTION"

# Check build requirements
check-builds host="":
    #!/usr/bin/env bash
    set -euo pipefail

    if [ -z "{{ host }}" ]; then
        HOST=$(hostname)
    else
        HOST="{{ host }}"
    fi

    RESOLVED=$(just _resolve-host "$HOST")
    gum style --foreground 212 "Checking build requirements for: $RESOLVED"
    {{ nix }} build .#nixosConfigurations.$RESOLVED.config.system.build.toplevel --dry-run 2>&1 \
        | awk '/will be built:/,/will be fetched/' \
        | sed '1d;$d' | sed 's#.*/##' | { rg -v 'completion' || true; }

# Joke's on you
rebuild-safe:
    @echo 'Not my style! Run: "nh os test" for all I care.'

# Rebuild current system with all substituters explicitly passed (god what a stupid name)
rebuild operation="switch" confirm="yes":
    ./scripts/rebuild.sh "{{ operation }}" "{{ confirm }}"

# alias: `rebuild switch no`
switch:
    just rebuild switch no

# alias: `rebuild test no`
test:
    just rebuild test no

# alias: `rebuild boot no`
boot:
    just rebuild boot no

# alias: `update all`
yay operation="boot":
    just update all {{ operation }}

# Rollback update
rollback-update:
    #!/usr/bin/env bash
    if gum confirm "Rollback flake.lock to previous version?"; then
        git checkout flake.lock
        gum style --foreground 212 "✓ Rolled back flake.lock"
    else
        gum style --foreground 242 "Cancelled"
    fi

# Validate toml config files
validate:
    #!/usr/bin/env bash
    set -euo pipefail
    if fd -0 -e toml -E secrets.toml | xargs -0 tomlq '.' > /dev/null 2>&1; then
        gum style --foreground 212 "✓ All toml files are valid"
    else
        gum style --foreground 196 "✗ At least one toml file has an error (good luck finding which one)"
        exit 1
    fi

# Clean system
clean:
    #!/usr/bin/env bash
    gum style --foreground 220 "This will clean old generations and garbage collect"
    if gum confirm "Continue?"; then
        nh clean all
        nix-collect-garbage -d
        gum style --foreground 212 "✓ System cleaned successfully"
    else
        gum style --foreground 242 "Cancelled"
    fi

# Build configuration
build host="":
    #!/usr/bin/env bash
    set -euo pipefail

    if [ -z "{{ host }}" ]; then
        HOST=$(just _pick-host)
    else
        HOST="{{ host }}"
    fi

    RESOLVED=$(just _resolve-host "$HOST")
    gum style --foreground 212 "Building configuration for: $RESOLVED"
    {{ nix }} build .#nixosConfigurations.$RESOLVED.config.system.build.toplevel

# Format nix files
fmt:
    fd -0 -e nix | xargs -0 {{ nix }} fmt

# Validate flake
check:
    {{ nix }} flake check --show-trace

# Enter mise nix-shell
mise:
    {{ nix }} develop .#mise

# Helper: Pick a host interactively
_pick-host:
    #!/usr/bin/env bash
    set -euo pipefail
    HOSTS=$(tomlq -r 'del(.defaults) | to_entries[] | "\(.key)\(if .value.hostname then " (\(.value.hostname))" else "" end)"' {{ hosts_config }})
    if [ -z "$HOSTS" ]; then
        gum style --foreground 196 "No hosts found in {{ hosts_config }}"
        exit 1
    fi
    SELECTED=$(echo "$HOSTS" | gum choose --header "Select host:")
    # Extract just the host key (before any parentheses)
    echo "$SELECTED" | awk '{print $1}'

# Helper: Pick a host interactively
_pick-user:
    #!/usr/bin/env bash
    set -euo pipefail
    USERS=$(tomlq -r 'del(.defaults) | to_entries[] | "\(.key) (\(.value.name))"' {{ users_config }})
    if [ -z "$USERS" ]; then
        gum style --foreground 196 "No users found in {{ users_config }}"
        exit 1
    fi
    SELECTED=$(echo "$USERS" | gum choose --header "Select user:")
    # Extract just the host key (before any parentheses)
    echo "$SELECTED" | awk '{print $1}'

# Helper: Resolve host name or hostname to actual host key
_resolve-host host:
    #!/usr/bin/env bash
    set -euo pipefail
    # First check if it's a direct host key
    if tomlq -e ".\"{{ host }}\"" {{ hosts_config }} >/dev/null 2>&1; then
        echo "{{ host }}"
        exit 0
    fi
    # Check if it matches a hostname
    RESOLVED=$(tomlq -r '. | to_entries[] | select(.value.hostname == "{{ host }}") | .key' {{ hosts_config }} | head -n1)
    if [ -n "$RESOLVED" ]; then
        echo "$RESOLVED"
        exit 0
    fi
    echo "Error: Host '{{ host }}' not found (tried as name and hostname)" >&2
    exit 1

# Helper: Get hostname for a host (fallback to host name if not set)
_get-hostname host:
    #!/usr/bin/env bash
    RESOLVED=$(just _resolve-host {{ host }})
    tomlq -r ".\"$RESOLVED\".hostname // \"$RESOLVED\"" {{ hosts_config }}

# Helper: Get host disk
_get-host-disk host:
    #!/usr/bin/env bash
    RESOLVED=$(just _resolve-host {{ host }})
    tomlq -r ".\"$RESOLVED\".hardware.disk" {{ hosts_config }}

# Helper: Check if host exists
_host-exists host:
    @just _resolve-host {{ host }} >/dev/null 2>&1 && echo "true" || echo "false"
