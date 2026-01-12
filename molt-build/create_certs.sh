mkdir -p /molt/certs
MOLT_IP=`getent -A ahostsv4 molt|head -1|awk '{print $1}'`
openssl req -x509 -newkey rsa:2048 -sha256 -days 365 -nodes \
  -keyout /molt/certs/server.key \
  -out    /molt/certs/server.crt \
  -subj   "/CN=molt" \
  -addext "subjectAltName=DNS:molt,IP:${MOLT_IP}"