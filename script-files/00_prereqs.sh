#!/bin/bash
DOCKER="${DOCKER:-podman}"

FULLPATH=$(realpath "${BASH_SOURCE[0]}")
THISDIR=$(dirname "$FULLPATH")
FULLDIR=$(dirname "$THISDIR")

# ------------
# Build images
# ------------

# Oracle compatible version of MOLT
cd ${FULLDIR}/molt-build
${DOCKER} build --platform=linux/amd64 -t molt-oracle:latest .

# App to run against the source to generate workload
cd ${FULLDIR}/ora-app-build
${DOCKER} build --platform=linux/amd64 -t order-ora-app:latest .

# App to run against the target after cutover (for testing failback)
cd ${FULLDIR}/crdb-app-build
${DOCKER} build --platform=linux/amd64 -t order-crdb-app:latest .


# --------------
# Create network
# --------------
${DOCKER} network create moltdemo


# --------------
# Create volumes
# --------------
${DOCKER} volume create cockroach
${DOCKER} volume create oracledb
