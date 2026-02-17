#!/bin/bash
DOCKER="${DOCKER:-podman}"

# ------------
# Start molt
# ------------
${DOCKER} run -dt --net moltdemo --name=molt --hostname molt --platform=linux/amd64 molt-oracle:latest

# ------------
# Connect
# ------------
echo Connect with: ${DOCKER} exec -it molt bash
