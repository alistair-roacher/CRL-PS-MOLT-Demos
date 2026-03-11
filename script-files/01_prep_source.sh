#!/bin/bash
DOCKER="${DOCKER:-podman}"

FULLPATH=$(realpath "${BASH_SOURCE[0]}")
THISDIR=$(dirname "$FULLPATH")
FULLDIR=$(dirname "$THISDIR")

# ------------
# Start Oracle
# ------------
${DOCKER} run --name orafree --hostname orafree -dt \
--net moltdemo -p 1521:1521 -p 5500:5500 \
-e ENABLE_ARCHIVELOG=true \
-e ENABLE_FORCE_LOGGING=true \
-v "oracledb:/opt/oracle/oradata" \
container-registry.oracle.com/database/free:latest

# Wait for Oracle to be ready (first run can take 60-120s to create the database)
echo "⏳ Waiting for Oracle to be ready..."
for i in $(seq 1 60); do
  if ${DOCKER} exec orafree sqlplus -s / as sysdba <<< "SELECT 1 FROM dual;" >/dev/null 2>&1; then
    echo "✅ Oracle is ready"
    break
  fi
  sleep 5
done

# ------------
# Copy files
# ------------
cd ${FULLDIR}/sql-files
${DOCKER} cp source_schema.sql orafree:/home/oracle
${DOCKER} cp source_setup.sql orafree:/home/oracle
${DOCKER} cp check_source.sql orafree:/home/oracle

cd ${FULLDIR}/molt-build
for FILE in add_fk drop_fk count_orders disable_triggers gather_source_stats get_ddl source_stats
do
    ${DOCKER} cp ${FILE}.sql orafree:/home/oracle/
done

# ------------
# Run files
# ------------
${DOCKER} exec orafree sqlplus / as sysdba @source_schema.sql >source_schema.log 2>&1
${DOCKER} exec orafree sqlplus / as sysdba @source_setup.sql >source_setup.log 2>&1

# --------------
# Start workload
# --------------
${DOCKER} run -dt --net moltdemo --platform=linux/amd64 --name=ora-app --hostname=ora-app order-ora-app:latest

echo Connect to Oracle with: ${DOCKER} exec -it orafree bash
