#!/bin/bash
set -e

# directConnection=true is required here: mongodb-atlas-local runs as a
# single-node replica set, so without it the driver "discovers" the replica
# set member's address from the server (its internal container hostname)
# and tries to reconnect there instead of localhost, which hangs until
# ServerSelectionTimeoutError once Jupyter is running outside this container.
MONGODB_URI="mongodb://admin:mongodb@localhost:27017/?directConnection=true&authSource=admin"
PROXY_ENDPOINT="https://vtqjvgchmwcjwsrela2oyhlegu0hwqnw.lambda-url.us-west-2.on.aws/"
HF_HOME="/tmp/huggingface"

# Start MongoDB Atlas Local (mongod + mongot, for Atlas/Vector Search) as a
# single container. Idempotent so re-running on workspace restart is safe.
if [ "$(docker ps -aq -f name=^mongodb-atlas-local$)" ]; then
  docker start mongodb-atlas-local >/dev/null 2>&1 || true
else
  docker run -d --name mongodb-atlas-local \
    -p 27017:27017 \
    -e MONGODB_INITDB_ROOT_USERNAME=admin \
    -e MONGODB_INITDB_ROOT_PASSWORD=mongodb \
    mongodb/mongodb-atlas-local:8.0.18
fi

pip install -r requirements.txt

# labs/ai-agents-lab.ipynb needs Node.js >= v20 to run the local MongoDB MCP
# Server (https://github.com/mongodb-js/mongodb-mcp-server). Cloud Studio's
# native environment is Debian/Ubuntu-based (unlike the stripped-down
# mongodb-atlas-local image used for the devcontainer path), so install it via
# apt if it's missing.
if ! command -v node >/dev/null 2>&1 || [ "$(node -v | sed -E 's/^v([0-9]+).*/\1/')" -lt 20 ]; then
  curl -fsSL https://deb.nodesource.com/setup_24.x | sudo -E bash -
  sudo apt-get install -y nodejs
fi

# Start the local MongoDB MCP Server in the background, bound to
# localhost:3000/mcp (its defaults), so the notebook's MultiServerMCPClient
# can reach it without any extra configuration. Idempotent: skip if already
# listening on 3000.
if ! (echo > /dev/tcp/127.0.0.1/3000) 2>/dev/null; then
  MDB_MCP_CONNECTION_STRING="$MONGODB_URI" \
    nohup npx -y mongodb-mcp-server@latest --transport http \
    > /tmp/mongodb-mcp-server.log 2>&1 &
fi

# Notebooks read MONGODB_URI/PROXY_ENDPOINT via os.environ.get(...). Jupyter
# kernels here are spawned by the editor's extension host, which starts
# before this script runs and does NOT re-source the shell profile per
# kernel -- so appending to ~/.zshrc/~/.bashrc (a prior attempt) never
# reaches the kernel. Write a .env file at the repo root instead: VS Code's
# Python extension (python.envFile, default "${workspaceFolder}/.env")
# injects it directly into any kernel/debug session it spawns.
cat > "$(dirname "$0")/../.env" <<EOF
MONGODB_URI=$MONGODB_URI
PROXY_ENDPOINT=$PROXY_ENDPOINT
HF_HOME=$HF_HOME
EOF

# Kept for terminal-based work (e.g. running scripts directly, not through a
# notebook kernel), even though it doesn't reach Jupyter kernels.
for profile in "$HOME/.zshrc" "$HOME/.bashrc"; do
  [ -f "$profile" ] || touch "$profile"
  if ! grep -q '^export MONGODB_URI=' "$profile" 2>/dev/null; then
    {
      echo ""
      echo "# Added by .vscode/cloudstudio-setup.sh for the GenAI devday workshop"
      echo "export MONGODB_URI=\"$MONGODB_URI\""
      echo "export PROXY_ENDPOINT=\"$PROXY_ENDPOINT\""
      echo "export HF_HOME=\"$HF_HOME\""
    } >> "$profile"
  fi
done

echo "MongoDB Atlas Local is running on localhost:27017."
echo "MongoDB MCP Server is running on localhost:3000."
echo "Wrote .env at the repo root. Restart your Jupyter kernel to pick up MONGODB_URI/PROXY_ENDPOINT."
