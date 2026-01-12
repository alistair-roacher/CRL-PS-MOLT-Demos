
FETCH_SCN=$1

nohup replicator oraclelogminer \
  --sourceConn 'oracle://C%23%23MIGRATION_USER:migpass@orafree:1521/FREE' \
  --sourcePDBConn 'oracle://C%23%23MIGRATION_USER:migpass@orafree:1521/FREEPDB1' \
  --sourceSchema APP_USER \
  --targetConn 'postgres://root@cockroach:26257/target?sslmode=disable' \
  --targetSchema target.public \
  --stagingConn 'postgres://root@cockroach:26257/defaultdb?sslmode=disable' \
  --stagingSchema replicator_forward --stagingCreateSchema \
  --backfillFromSCN $FETCH_SCN --scn $FETCH_SCN \
  --metricsAddr molt:31005 \
  --parallelism 4 --targetMaxPoolSize 8 \
  -v > replicator_forward.log 2>&1 &