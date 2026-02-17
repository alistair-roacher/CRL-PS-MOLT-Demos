#!/bin/bash
DOCKER="${DOCKER:-podman}"

echo "🧹 Resetting environment..."

# ------------
# Stop pods
# ------------
echo "🛑 Stopping and removing containers ..."
$DOCKER rm -f orafree     2>/dev/null
$DOCKER rm -f orasqlcl    2>/dev/null
$DOCKER rm -f ora-app     2>/dev/null
$DOCKER rm -f cockroach   2>/dev/null
$DOCKER rm -f molt        2>/dev/null
$DOCKER rm -f crdb-app    2>/dev/null

# -------------
# Remove images
# -------------
# echo "🧼 Removing custom images ..."
# $DOCKER image rm molt-oracle 2>/dev/null
# $DOCKER image rm order-ora-app 2>/dev/null
# $DOCKER image rm order-crdb-app 2>/dev/null

# --------------
# Remove network
# --------------
echo "🧼 Removing network ..."
$DOCKER network rm moltdemo 2>/dev/null

# --------------
# Remove volumes
# --------------
echo "🧼 Removing volumes and files ..."
$DOCKER volume rm cockroach 2>/dev/null
$DOCKER volume rm oracledb 2>/dev/null

exit 0