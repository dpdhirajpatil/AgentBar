#!/bin/zsh
# Create a free, local, self-signed code-signing certificate ("AgentBar Local Signing")
# in the login keychain. Signing with a stable certificate lets macOS keep AgentBar's
# Accessibility permission across rebuilds. Safe to re-run: skips if it already exists.
set -euo pipefail
NAME="AgentBar Local Signing"

if security find-certificate -c "$NAME" >/dev/null 2>&1; then
  echo "✓ Certificate '$NAME' already exists"
  exit 0
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"

cat > cert.cnf <<CNF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = $NAME
[ext]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
CNF

openssl req -x509 -newkey rsa:2048 -nodes -keyout key.pem -out cert.pem -days 3650 -config cert.cnf 2>/dev/null
PASS=$(openssl rand -hex 12)
# Legacy algorithms so macOS `security` can import a p12 made by OpenSSL 3 or LibreSSL.
openssl pkcs12 -export -inkey key.pem -in cert.pem -name "$NAME" -out id.p12 -passout "pass:$PASS" \
  -keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES -macalg sha1
security import id.p12 -k ~/Library/Keychains/login.keychain-db -P "$PASS" -T /usr/bin/codesign
echo "✓ Created certificate '$NAME' (valid 10 years). It shows as 'not trusted'; that's fine for local signing."
