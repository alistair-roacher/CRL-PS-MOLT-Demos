#!/bin/bash
DOCKER="${DOCKER:-podman}"

FULLPATH=$(realpath "${BASH_SOURCE[0]}")
THISDIR=$(dirname "$FULLPATH")
FULLDIR=$(dirname "$THISDIR")

# ------------
# Start image
# ------------
${DOCKER} run -dt --net moltdemo -p 26257:26257 -p 8090:8090 \
  --name=cockroach --hostname cockroach \
  -v "cockroach:/cockroach/cockroach-data" \
  cockroachdb/cockroach:v25.4.2 \
  start-single-node --cache=1GiB \
  --listen-addr=:26257 --advertise-addr=:26257 --http-addr=:8090 \
  --insecure

# Wait for CockroachDB to be ready
echo "⏳ Waiting for CockroachDB to be ready..."
for i in $(seq 1 30); do
  if ${DOCKER} exec cockroach cockroach sql --insecure -e "SELECT 1;" >/dev/null 2>&1; then
    echo "✅ CockroachDB is ready"
    break
  fi
  sleep 5
done

# ------------
# Copy files
# ------------
cd ${FULLDIR}/sql-files
${DOCKER} cp target_schema.sql cockroach:/cockroach
${DOCKER} cp target_setup.sql cockroach:/cockroach

cd ${FULLDIR}/molt-build
for FILE in add_fk drop_fk count_orders cdc_create cdc_status cdc_cancel gather_target_stats target_stats 
do
	${DOCKER} cp ${FILE}.sql cockroach:/cockroach
done

# ------------
# Run files
# ------------
${DOCKER} exec cockroach cockroach sql --insecure -f target_setup.sql
${DOCKER} exec cockroach cockroach sql --insecure -f target_schema.sql

echo Connect to Cockroach with: ${DOCKER} exec -it cockroach bash


