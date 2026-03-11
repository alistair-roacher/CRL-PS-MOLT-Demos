#!/bin/bash
# WARNING: --disableAuthentication is demo-only. Enable auth in production.
nohup replicator start \
  --targetConn 'oracle://app_user:apppass@orafree:1521/FREEPDB1' \
  --stagingConn 'postgres://root@cockroach:26257/defaultdb?sslmode=disable' \
  --stagingSchema replicator_failback \
  --stagingCreateSchema --bindAddr molt:30004 --metricsAddr molt:30005 \
  --tlsCertificate /molt/certs/server.crt \
  --tlsPrivateKey /molt/certs/server.key \
  --disableAuthentication  --parallelism 4 --targetMaxPoolSize 8 \
  -v  > replicator_reverse.log 2>&1 &
