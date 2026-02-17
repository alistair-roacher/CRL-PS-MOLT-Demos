#!/bin/bash
DOCKER="${DOCKER:-podman}"

# -------------------
# Start app on target
# -------------------
${DOCKER} run -dt --net moltdemo --platform=linux/amd64 --name=crdb-app order-crdb-app:latest
