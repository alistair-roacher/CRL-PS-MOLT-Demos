
replicator oraclelogminer \
  --sourceConn 'oracle://C%23%23MIGRATION_USER:migpass@localhost:1521/FREE' \
  --sourcePDBConn 'oracle://C%23%23MIGRATION_USER:migpass@localhost:1521/FREEPDB1' \
  --sourceSchema APP_USER \
  --targetConn 'postgres://root@localhost:26257/target?sslmode=disable' \
  --targetSchema target.public \
  --stagingConn 'postgres://root@localhost:26257/defaultdb?sslmode=disable' \
  --stagingSchema replicator_forward \
  --stagingCreateSchema \
  --backfillFromSCN xxxxxxx --scn xxxxxxx \
  --metricsAddr localhost:31005 \
  --parallelism 4 --targetMaxPoolSize 8 \
  -v
