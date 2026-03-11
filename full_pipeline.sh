#!/bin/bash
#source ~/dbworkload-env/bin/activate
#set -euo pipefail

# ========================
# Configuration
# ========================

# Pick one of the two below to use and uncomment it, or set DOCKER in your shell.
# export DOCKER="docker"
export DOCKER="${DOCKER:-podman}"

SCHEMA_DIR="./molt-bucket"
SCRIPT_DIR="./script-files"
SCHEMA_FILE="$SCHEMA_DIR/postgres_schema.sql"
CONVERTED_SCHEMA="$SCHEMA_FILE.1"
FETCH_LOG="fetch.log"
VERIFY_LOG="verify.log"
TEXT_WIDTH="80"
SKIPTOSTAGE=1

# WARNING: demo-only credentials — do NOT use in production
ORACLE_SQLPLUS='APP_USER/apppass@orafree:1521/FREEPDB1'
ORACLE_PDB_MOLT='oracle://C%23%23MIGRATION_USER:migpass@orafree:1521/FREE'
ORACLE_CDB_MOLT='oracle://C%23%23MIGRATION_USER:migpass@orafree:1521/FREE'
CRDB_TARGET_MOLT='postgres://root@cockroach:26257/target?sslmode=disable'
CRDB_STAGING_FORWARD='postgres://root@cockroach:26257/replicator_forward?sslmode=disable'
CRDB_STAGING_REVERSE='postgres://root@cockroach:26257/replicator_failback?sslmode=disable'

NOPAUSE=0
RESET=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --nopause)  NOPAUSE=1; shift ;;
    --reset|-r) RESET=1; shift ;;
    --skipto)
      if [[ -n "${2:-}" && "$2" =~ ^[0-9]+$ ]]; then
        SKIPTOSTAGE=$2; shift 2
      else
        echo "Error: --skipto requires a numeric stage number"; exit 2
      fi ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

pause() {
  echo ""
  if [[ $NOPAUSE == "1" ]]; then
      sleep 1
    else
      read -p "⏸️  Press [Enter] to continue..." 
  fi
  echo ""
}

checkcounts() {
 echo "Oracle count..." 
 ${DOCKER} exec orafree sqlplus -s ${ORACLE_SQLPLUS} @count_orders

 echo "Cockroach count..."
 ${DOCKER} exec cockroach cockroach sql --insecure --database=target --format=table -e "\i count_orders.sql"
}

print_text() {
  echo "$1" | fold -s -w $TEXT_WIDTH
}

print_cmd() {
  echo "$1"
}

STAGE=1
print_title() {
  echo "🚀 [$STAGE/$TOTALSTAGES] $1..."
  echo
  ((STAGE++))
}

do_stage() {
  if [[ ${STAGE} -lt ${SKIPTOSTAGE} ]]; then
    echo 'Skipping stage ' ${STAGE}
    ((STAGE++))
    return
  fi
  if [[ -n "$1" ]]; then
    print_title "$1"
  fi  
  if [[ -n "$2" ]]; then
    print_text "$2"
  fi
  echo
  if [[ -n "$3" ]]; then
    echo "My next command..."
    echo "----------------"
    print_cmd "$3"
    pause
    echo "---Running"
    eval "$3"  # safe: all CMD strings are defined internally in this script
    echo "---Done"
    pause
  fi
}

function verify() {
  TITLE="👀 Run MOLT verify"
  TEXT="We are using MOLT verify to compare the source and target data. $1"
  CMD="${DOCKER} exec -i molt bash run_molt_verify.sh > ${VERIFY_LOG} "
  do_stage "$TITLE" "$TEXT" "$CMD"
  grep -E 'type.:.summary' ${VERIFY_LOG} | jq
  pause
}


# ========================
# --reset option
# ========================
if [[ $RESET == "1" ]]; then
  echo "🧼 Removing files ..."
  rm -f certs/* fetch.log verify.log
  ${SCRIPT_DIR}/05_cleanup.sh
  echo "✅ Environment fully reset."
  exit 0
fi

# Dynamic stage count — stays in sync as stages are added/removed
TOTALSTAGES=$(grep -c '^do_stage ' "$0" || true)

# ========================
# Get images and build network
# ========================

TITLE="Prereqs"
TEXT="Build custom images and create ${DOCKER} network & volumes"
CMD="${SCRIPT_DIR}/00_prereqs.sh"
do_stage "$TITLE" "$TEXT" "$CMD"

# ========================
# Start Oracle Source
# ========================

TITLE="Start Oracle"
TEXT="Start Oracle source database instance, deploy schema and kick off application (may take a minute or so)"
CMD="${SCRIPT_DIR}/01_prep_source.sh"
do_stage "$TITLE" "$TEXT" "$CMD"

# ========================
# Verify Oracle schema
# ========================
TITLE="Check Oracle schema"
TEXT="Check Oracle source schema by describing both tables"
CMD="${DOCKER} exec -i orafree sqlplus / as sysdba @check_source"
do_stage "$TITLE" "$TEXT" "$CMD"

# ========================
# Start CRDB Target
# ========================

TITLE="Start CRDB"
TEXT="Start CRDB target cluster, deploy schema and kick off application (may take a minute or so)"
CMD="${SCRIPT_DIR}/02_prep_target.sh"
do_stage "$TITLE" "$TEXT" "$CMD"

# ========================
# Verify CRDB schema
# ========================
TITLE="Check CockroachDB schema"
TEXT="This command will verify that the tables have been successfully created in CockroachDB."
CMD="${DOCKER} exec -i cockroach cockroach sql --insecure --database=target -e 'SHOW CREATE orders;SHOW CREATE order_fills;' "
do_stage "$TITLE" "$TEXT" "$CMD"

TITLE="Check counts"
TEXT="Checking counts between Oracle and CockroachDB. Oracle should have data since we are loading orders and CockroachDB should have 0 rows as we have only created an empty schema"
CMD="checkcounts"
do_stage "$TITLE" "$TEXT" "$CMD"


# ========================
# Start MOLT container
# ========================
TITLE="Starting MOLT container"
TEXT="Start Oracle MOLT container with the custom image"
CMD="${SCRIPT_DIR}/03_start_molt.sh"
do_stage "$TITLE" "$TEXT" "$CMD"

# ========================
# Check connectivity
# ========================
TITLE="Check Oracle connectivity"
TEXT="Ensure that the MOLT container can successfully connect to the source Oracle instance. Type exit or quit when done."
CMD="${DOCKER} exec -i molt bash ./source_mig_user"
do_stage "$TITLE" "$TEXT" "$CMD"

TITLE="Check CRDB connectivity"
TEXT="Ensure that the MOLT container can successfully connect to the target CRDB cluster. Type exit or quit when done."
CMD="${DOCKER} exec -i molt bash ./target"
do_stage "$TITLE" "$TEXT" "$CMD"

# ========================
# Run molt fetch 
# ========================
TITLE="Run MOLT fetch"
TEXT="MOLT fetch does the initial data copy from Oracle to CockroachDB.  Ongoing replication will come in a later step."
CMD="${DOCKER} exec -i molt bash run_molt_fetch.sh | tee ${FETCH_LOG} "
do_stage "$TITLE" "$TEXT" "$CMD"

FETCH_SCN=$(grep 'backfillFromSCN' ${FETCH_LOG} | head -1 | jq '.cdc_cursor' | cut -d'=' -f2 | cut -d',' -f1)
if [[ -z "${FETCH_SCN}" ]]; then
  echo "❌ ERROR: Failed to extract FETCH_SCN from ${FETCH_LOG}. Check fetch output."
  exit 1
fi
echo "📌 Captured FETCH_SCN: ${FETCH_SCN}"

# ========================
# Run molt verify 
# ========================
verify 'We expect some missing rows due to ongoing application activity against the source'


TITLE="Check counts"
TEXT="Checking counts between Oracle and CockroachDB.  Oracle should be increasing, CockroachDB should not change (as ongoing replication has not been started yet)"
CMD=""
do_stage "$TITLE" "$TEXT" "$CMD"
checkcounts
echo "Sleeping for 10s ..."
echo
sleep 10
checkcounts

# ========================
# Run forward replication  
# ========================
TITLE="Run replication with replicator oraclelogminer"
TEXT="Replicator does the ongoing replication from Oracle to CockroachDB. We will supply the SCN captured from MOLT Fetch."
CMD="${DOCKER} exec molt bash run_replicator_oraclelogminer.sh ${FETCH_SCN}"
do_stage "$TITLE" "$TEXT" "$CMD"

# ========================
# Run molt verify 
# ========================
verify 'We still expect 1-3 missing rows due to replication lag'

# ========================
# Stop Oracle app
# ========================
TITLE="Stop the workload"
TEXT="Prepare for scheduled downtime.  Here you would stop the application connecting to Oracle and let the replication from pgsql->cockroachcomplete with any last rows."
CMD="${DOCKER} rm -f ora-app"
do_stage "$TITLE" "$TEXT" "$CMD"

# ===========================
# Start MOLT in failback mode
# ===========================
TITLE="Build certificates and keys for replicator failback"
TEXT="Replicator requires a number of certificates for secure authentication.  This will be used when CockroachDB communicates with replicator in failback mode."
CMD="${DOCKER} exec molt bash create_certs.sh"
do_stage "$TITLE" "$TEXT" "$CMD"

TITLE="---Begin of minimal downtime---"
TEXT="Stopping Replicator forward replication from Oracle to CockroachDB."
CMD="${DOCKER} exec molt bash kill_replicator.sh"
do_stage "$TITLE" "$TEXT" "$CMD"

# ========================
# Run molt verify 
# ========================
verify 'In this outage we expect source and target to be identical'

# =========================
# Start reverse replication 
# =========================

TITLE="Start MOLT Replicator in failback mode."
TEXT="Replicator in failback mode is needed just in case issues are discovered with the migration later on."
CMD="${DOCKER} exec molt bash run_replicator_failback.sh"
do_stage "$TITLE" "$TEXT" "$CMD"

TITLE="Get CRDB cluster logical timestamp"
TEXT="Now we will get the CockroachCB cluster logical timestamp for the changefeed cursor parameter.  This will allow the changefeed to begin from the moment after our forward migration was stopped."
CMD=""
do_stage "$TITLE" "$TEXT" "$CMD"
CLUSTER_LOGICAL_TIMESTAMP=$(${DOCKER} exec cockroach cockroach sql --database=target --insecure --format csv -e "SELECT cluster_logical_timestamp();" | tail -n -1)
echo ${CLUSTER_LOGICAL_TIMESTAMP}
echo

TITLE="Create changefeed to MOLT Replicator"
# for pgsql/cockroachsources, for failback, you need to include the schema as part of the URI
TEXT="We will use the various certificates, JWTs, and base64 encodings to create the changefeed that will allow for reverse replication from CockroachDB to replicator.

My next command...

CREATE CHANGEFEED FOR TABLE orders, order_fills
 INTO 'webhook-https://molt:30004/APP_USER?insecure_tls_skip_verify=true' 
 WITH updated, 
      resolved = '250ms', 
      min_checkpoint_frequency = '250ms', 
      initial_scan = 'no', 
      cursor = '${CLUSTER_LOGICAL_TIMESTAMP}'; "
CMD=""
do_stage "$TITLE" "$TEXT" "$CMD"
${DOCKER} exec cockroach cockroach sql --database=target --insecure -e "CREATE CHANGEFEED FOR TABLE orders, order_fills
 INTO 'webhook-https://molt:30004/APP_USER?insecure_tls_skip_verify=true' 
 WITH updated, 
      resolved = '250ms', 
      min_checkpoint_frequency = '250ms', 
      initial_scan = 'no', 
      cursor = '${CLUSTER_LOGICAL_TIMESTAMP}' "

TITLE="Check counts"
TEXT="Check the counts between Oracle and CockroachDB.  They should be the same."
CMD="checkcounts"
do_stage "$TITLE" "$TEXT" "$CMD"


TITLE="---End of downtime---"
TEXT="Reverse replication is set up.  Then this is where you would configure the application to connect to CockroacDB and restart the workload.  Perform your final go/no-go tests.
---Migration complete to CockroachDB with failback running---"
CMD=""
do_stage "$TITLE" "$TEXT" "$CMD"

TITLE="Start application against CockroachDB"
TEXT="Launch the application container to generate workload against CRDB"
CMD="${SCRIPT_DIR}/04_start_crdb_app.sh"
do_stage "$TITLE" "$TEXT" "$CMD"

TITLE="Check counts"
TEXT="Checking counts between Oracle and CockroachDB."
CMD=""
do_stage "$TITLE" "$TEXT" "$CMD"
checkcounts
echo "Sleeping for 10s ..."
sleep 10
checkcounts

# ========================
# Final molt verify 
# ========================
verify 'There may be some extraneous rows due to replication lag'

# ========================
# Done
# ========================
TITLE="Pipeline complete! Note that reverse replication (from CRDB to Oracle) is still running."
TEXT=""
CMD=""
do_stage "$TITLE" "$TEXT" "$CMD"

# ========= end of script ==========