mkdir -p certs
openssl req -x509 -newkey rsa:2048 -sha256 -days 365 -nodes \
  -keyout certs/server.key \
  -out    certs/server.crt \
  -subj   "/CN=molt" \
  -addext "subjectAltName=DNS:localhost,IP:127.0.0.1"
