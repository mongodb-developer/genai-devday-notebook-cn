#!/bin/bash
set -e

# The base image's `su` binary is broken (missing libpam, since this is a
# stripped-down UBI9-minimal image), so use `setpriv` to drop privileges
# instead.

MONGODB_URI="mongodb://admin:mongodb@localhost:27017/?directConnection=true&authSource=admin"

# Start MongoDB Atlas Local (mongod + mongot) in the background, as the
# "mongod" user the base image was built to run as.
setpriv --reuid=mongod --regid=mongod --init-groups /usr/local/bin/runner server &

echo "Waiting for MongoDB to accept connections on localhost:27017..."
until (echo > /dev/tcp/127.0.0.1/27017) 2>/dev/null; do
  sleep 1
done

# The port opens before the "admin" root user (MONGODB_INITDB_ROOT_USERNAME)
# finishes being created, so wait for an authenticated connection to actually
# succeed before seeding, not just the TCP port.
echo "Waiting for MongoDB to finish creating the admin user..."
# --jsonArray rejects a literal "[]" ("invalid character ']' looking for
# beginning of value"), so the probe file needs one throwaway document.
echo '[{"_id": "startup-probe"}]' > /tmp/probe.json
until mongoimport --quiet \
  --uri "mongodb://admin:mongodb@localhost:27017/admin?authSource=admin" \
  --collection __startup_probe --file /tmp/probe.json --jsonArray >/dev/null 2>&1; do
  sleep 1
done
echo "MongoDB is up."

# Seed the lab datasets (same import this image's upstream Instruqt build
# does, see devrel-instruqt-labs:host-images/ai-labs/setup.sh) into the
# "data" database, once per container lifetime. mongodb_docs.json is
# intentionally skipped: the RAG lab ingests it itself as its exercise.
SEEDED_MARKER=/data/db/.lab-data-seeded
if [ ! -f "$SEEDED_MARKER" ]; then
  REPO_DATA_DIR=$(find /workspaces -mindepth 2 -maxdepth 2 -name data -type d | head -n1)
  if [ -d "$REPO_DATA_DIR" ]; then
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
      mongoimport --quiet ${drop_option:+"$drop_option"} \
        --uri "mongodb://admin:mongodb@localhost:27017/data?authSource=admin" \
        --collection "$collection" \
        --file "${REPO_DATA_DIR}/${file}" \
        --jsonArray
      echo "seeded data.${collection} from ${file}"
    done
    touch "$SEEDED_MARKER"
  else
    echo "WARNING: couldn't find the repo's data/ directory under /workspaces, skipping lab data seeding."
  fi
fi

# setpriv doesn't reset HOME like `su` would, so it's still /root at this
# point -- which vscode can't write to (npm's cache dir, Jupyter's runtime
# dir). Export it before dropping privileges for anything that runs as vscode.
export HOME=/home/vscode

# Start the local MongoDB MCP Server used by labs/ai-agents-lab.ipynb, bound
# to localhost:3000/mcp (its defaults), so the notebook's
# MultiServerMCPClient can reach it without any extra configuration. The
# connection string registers a connection named "preconfigured" (left
# undialed until a tool asks for it), which is the connectionId the notebook
# passes to every MCP tool call.
HOME=/home/vscode MDB_MCP_CONNECTION_STRING="mongodb://admin:mongodb@localhost:27017/" \
  setpriv --reuid=vscode --regid=vscode --init-groups --no-new-privs \
  /usr/local/bin/npx -y mongodb-mcp-server@latest --transport http &

# Run Jupyter in the foreground as the non-root dev user so the container
# keeps running and logs are visible.
cd /workspaces
exec setpriv --reuid=vscode --regid=vscode --init-groups \
  /opt/python/bin/jupyter lab --ip=0.0.0.0 --port=8888 --no-browser --IdentityProvider.token=''
