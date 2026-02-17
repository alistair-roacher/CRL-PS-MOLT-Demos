#!/bin/bash
DOCKER="${DOCKER:-podman}"

FULLPATH=$(realpath "${BASH_SOURCE[0]}")
THISDIR=$(dirname "$FULLPATH")
FULLDIR=$(dirname "$THISDIR")

# ---------------
# Start container
# ---------------

# Start the SQLcl pod - this is a much easier way of interacting with Oracle
${DOCKER} run -dt --net moltdemo --name orasqlcl --hostname orasqlcl container-registry.oracle.com/database/sqlcl:latest 

# --------------
# Copy SQL files
# --------------
cd ${FULLDIR}/molt-build
for FILE in add_fk drop_fk count_orders disable_triggers gather_source_stats get_ddl source_stats
do
    ${DOCKER} cp ${FILE}.sql orasqlcl:/opt/oracle/sql_scripts/
done

cd ${FULLDIR}
 ${DOCKER} cp source orasqlcl:/opt/oracle/sql_scripts/

# --------------
# Start workload
# --------------
${DOCKER} run -dt --net moltdemo --platform=linux/amd64 --name=ora-app --hostname=ora-app order-ora-app:latest

echo Connect to SQLcl with: ${DOCKER} exec -it orasqlcl bash
