#!/usr/bin/env bash
# Install the tools this lab needs: Docker, act and the editors. Safe to run more than once.
set -euo pipefail

LAB_USER=labuser
ACT_VERSION=0.2.89
export DEBIAN_FRONTEND=noninteractive

apt-get update -qq
apt-get install -y -qq vim git curl ca-certificates python3-yaml

# Docker: act runs each job in a container
if ! command -v docker >/dev/null; then
    apt-get install -y -qq docker.io docker-buildx
fi
systemctl enable --now docker
getent group docker >/dev/null || groupadd docker
usermod -aG docker "$LAB_USER"

# act, from its release binary
if ! act --version 2>/dev/null | grep -q "$ACT_VERSION"; then
    case "$(uname -m)" in
        x86_64) arch=x86_64 ;;
        aarch64 | arm64) arch=arm64 ;;
        *) echo "Unsupported architecture: $(uname -m)" >&2; exit 1 ;;
    esac
    tmp=$(mktemp -d)
    curl -fsSL "https://github.com/nektos/act/releases/download/v${ACT_VERSION}/act_Linux_${arch}.tar.gz" | tar -xz -C "$tmp" act
    install -m 0755 "$tmp/act" /usr/local/bin/act
    rm -rf "$tmp"
fi

# act config for the learner. Choosing the runner image here stops act asking on its first run.
home=$(getent passwd "$LAB_USER" | cut -d: -f6)
install -d -o "$LAB_USER" -g "$LAB_USER" "$home/.config" "$home/.config/act"
cat > "$home/.config/act/actrc" <<'EOF'
-P ubuntu-latest=catthehacker/ubuntu:act-latest
--action-offline-mode
EOF
chown "$LAB_USER": "$home/.config/act/actrc"

act --version
docker --version
