#!/usr/bin/env bash
# Installs the dependencies and runs `strapi develop` on the Node version in
# .nvmrc, without changing the Node version of the terminal or other projects.

cd "$(dirname "$0")/.." || exit 1

# nvm is a shell function, so scripts have to load it themselves.
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
for nvm_sh in "$NVM_DIR/nvm.sh" /opt/homebrew/opt/nvm/nvm.sh /usr/local/opt/nvm/nvm.sh; do
  if [ -s "$nvm_sh" ]; then
    . "$nvm_sh" --no-use
    break
  fi
done
if ! command -v nvm >/dev/null 2>&1; then
  echo "No se encuentra nvm. Instálalo desde https://github.com/nvm-sh/nvm y vuelve a ejecutar este comando." >&2
  exit 1
fi

# npm and yarn export these to scripts, and they would point back to the old Node.
unset npm_config_prefix npm_config_user_agent npm_node_execpath NODE

wanted="$(cat .nvmrc)"
supported='const [a, b] = process.versions.node.split("."); process.exit(a == 22 && b >= 19 ? 0 : 1)'
node_path="$(nvm which "$wanted" 2>/dev/null)"
if [ ! -x "$node_path" ] || ! "$node_path" -e "$supported"; then
  nvm install "$wanted" || exit 1
  node_path="$(nvm which "$wanted")"
fi

set -e

# yarn puts a wrapper for the old Node first in PATH, so ours has to go before it.
node_bin="$(dirname "$node_path")"
export PATH="$node_bin:$PATH"
if [ ! -x "$node_bin/yarn" ]; then
  npm install --global --prefix "$(dirname "$node_bin")" yarn@1.22.22
fi

# Native modules only work with the Node version they were built for.
marker=node_modules/.node-abi
abi="$(node -p process.versions.modules)"
if [ -d node_modules ] && [ "$(cat "$marker" 2>/dev/null)" != "$abi" ]; then
  echo "Reinstalando dependencias para Node $(node -v). Solo ocurre al cambiar de versión de Node."
  yarn install --frozen-lockfile --force
else
  yarn install --frozen-lockfile
fi
echo "$abi" > "$marker"

exec yarn develop "$@"
