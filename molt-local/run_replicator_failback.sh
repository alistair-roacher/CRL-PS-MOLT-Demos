replicator start \
  --targetConn 'oracle://app_user:apppass@localhost:1521/FREEPDB1' \
  --stagingConn 'postgres://root@localhost:26257/defaultdb?sslmode=disable' \
  --stagingSchema replicator_failback \
  --stagingCreateSchema --bindAddr localhost:30004 --metricsAddr localhost:30005 \
  --tlsCertificate certs/server.crt \
  --tlsPrivateKey certs/server.key \
  --disableAuthentication  --parallelism 4 --targetMaxPoolSize 8 \
  -v  
