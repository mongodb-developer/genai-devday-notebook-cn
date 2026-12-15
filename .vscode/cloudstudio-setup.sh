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
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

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

echo "Waiting for MongoDB to accept connections on localhost:27017..."
until (echo > /dev/tcp/127.0.0.1/27017) 2>/dev/null; do
  sleep 1
done

# The port opens before the "admin" root user (MONGODB_INITDB_ROOT_USERNAME)
# finishes being created, so wait for an authenticated connection to actually
# succeed before seeding, not just the TCP port. --jsonArray rejects a literal
# "[]" ("invalid character ']' looking for beginning of value"), so the probe
# needs one throwaway document.
echo "Waiting for MongoDB to finish creating the admin user..."
until docker exec mongodb-atlas-local sh -c '
  echo "[{\"_id\": \"startup-probe\"}]" | mongoimport --quiet \
    --uri "mongodb://admin:mongodb@localhost:27017/admin?authSource=admin" \
    --collection __startup_probe --file /dev/stdin --jsonArray
' >/dev/null 2>&1; do
  sleep 1
done
echo "MongoDB is up."

pip install -r requirements.txt

# Seed the lab datasets (same import this workshop's Instruqt build does, see
# devrel-instruqt-labs:host-images/ai-labs/setup.sh) into the "data" database,
# once per container lifetime. mongodb_docs.json is intentionally skipped:
# the RAG lab ingests it itself as its exercise. mongoimport already lives
# inside the mongodb-atlas-local container, so there's no need to install
# MongoDB Database Tools on the Cloud Studio host -- just pipe each file in
# over stdin via docker exec.
SEEDED_MARKER="$HOME/.genai-devday-lab-data-seeded"
if [ ! -f "$SEEDED_MARKER" ]; then
  for entry in \
    memories.json:procedures:drop \
    listings.json:listings:drop \
    flights.json:flights:drop \
    books.json:books:drop \
    books-with-embeddings.json:books:append
  do
    IFS=: read -r file collection mode <<< "$entry"
    drop_option=""
    if [ "$mode" = "drop" ]; then
      drop_option="--drop"
    fi
    docker exec -i mongodb-atlas-local mongoimport --quiet ${drop_option:+"$drop_option"} \
      --uri "mongodb://admin:mongodb@localhost:27017/data?authSource=admin" \
      --collection "$collection" \
      --file /dev/stdin \
      --jsonArray < "${REPO_ROOT}/data/${file}"
    echo "seeded data.${collection} from ${file}"
  done
  touch "$SEEDED_MARKER"
fi

# Start the local MongoDB MCP Server used by labs/ai-agents-lab.ipynb, using
# the same official image/flags as this workshop's Instruqt build (see
# devrel-instruqt-labs:host-images/ai-labs/setup.sh). --network host so it can
# reach mongod on localhost:27017 and its own port lands on the host, where
# the notebook kernel looks for it. The connection string registers a
# connection named "preconfigured" (left undialed until a tool asks for it),
# which is the connectionId the notebook passes to every MCP tool call.
if [ "$(docker ps -aq -f name=^mongodb-mcp$)" ]; then
  docker start mongodb-mcp >/dev/null 2>&1 || true
else
  docker run -d --name mongodb-mcp \
    --network host \
    -e MDB_MCP_CONNECTION_STRING="mongodb://admin:mongodb@localhost:27017/" \
    -e MDB_MCP_TRANSPORT=http \
    -e MDB_MCP_HTTP_PORT=3000 \
    -e MDB_MCP_TELEMETRY=disabled \
    mongodb/mongodb-mcp-server:2.1.1
fi

# Notebooks read MONGODB_URI/PROXY_ENDPOINT via os.environ.get(...). Jupyter
# kernels here are spawned by the editor's extension host, which starts
# before this script runs and does NOT re-source the shell profile per
# kernel -- so appending to ~/.zshrc/~/.bashrc (a prior attempt) never
# reaches the kernel. Write a .env file at the repo root instead: VS Code's
# Python extension (python.envFile, default "${workspaceFolder}/.env")
# injects it directly into any kernel/debug session it spawns.
cat > "${REPO_ROOT}/.env" <<EOF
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

  # Cloud Studio appears to hard-kill running containers on a full workspace
  # restart (no graceful shutdown, not OOM), leaving them "Exited" rather than
  # removed. preview.yml's autoOpen is the only confirmed auto-run hook, but
  # only fires on initial workspace open, not on every restart -- so also
  # recover here on every new terminal, as a cheap, idempotent backstop.
  # Backgrounded and silenced so it never blocks or clutters a fresh prompt.
  if ! grep -q '^# Added by .vscode/cloudstudio-setup.sh for container recovery' "$profile" 2>/dev/null; then
    {
      echo ""
      echo "# Added by .vscode/cloudstudio-setup.sh for container recovery"
      echo "(docker start mongodb-atlas-local mongodb-mcp >/dev/null 2>&1 &) 2>/dev/null"
    } >> "$profile"
  fi
done

echo "MongoDB Atlas Local is running on localhost:27017."
echo "MongoDB MCP Server is running on localhost:3000."
echo "Wrote .env at the repo root. Restart your Jupyter kernel to pick up MONGODB_URI/PROXY_ENDPOINT."
