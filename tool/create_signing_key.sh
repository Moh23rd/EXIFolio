#!/usr/bin/env bash
# Makes the stable release key for Frames. Run it one time, then keep the key.
#
#   bash tool/create_signing_key.sh
#
# The key, the passwords and the GitHub secret values go to android/signing/.
# Git ignores that directory. Back up the files.

set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
dir="$root/android/signing"
keystore="$dir/frames-release.p12"
props="$root/android/key.properties"
secrets="$dir/github-secrets.txt"
password_file="$dir/password.txt"
alias="frames"

if [ -e "$keystore" ]; then
  echo "A signing key already exists: $keystore"
  echo "Keep it. Do not make a new key, or updates will stop."
  exit 0
fi

mkdir -p "$dir"
umask 077

password="$(dd if=/dev/urandom bs=48 count=1 2>/dev/null | base64 | tr -dc 'A-Za-z0-9' | cut -c1-32)"
printf '%s' "$password" > "$password_file"

if command -v keytool >/dev/null 2>&1; then
  keytool -genkeypair \
    -keystore "$keystore" \
    -storetype PKCS12 \
    -keyalg RSA \
    -keysize 2048 \
    -validity 10000 \
    -alias "$alias" \
    -storepass "$password" \
    -keypass "$password" \
    -dname "CN=Frames, OU=Android, O=Moh23rd, C=US"
elif command -v openssl >/dev/null 2>&1; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  openssl req -x509 -newkey rsa:2048 -sha256 -days 10000 -nodes \
    -keyout "$tmp/key.pem" -out "$tmp/cert.pem" \
    -subj "/CN=Frames/OU=Android/O=Moh23rd/C=US"
  openssl pkcs12 -export \
    -inkey "$tmp/key.pem" -in "$tmp/cert.pem" \
    -name "$alias" -out "$keystore" \
    -passout "file:$password_file"
else
  echo "Install a JDK (keytool) or OpenSSL, then run this again." >&2
  exit 1
fi

# Gradle reads storeFile from android/app, so this path is relative to that
# directory. A local clone then finds the key without an absolute path.
store_file="../signing/$(basename "$keystore")"
cat > "$props" <<EOF
storePassword=$password
keyPassword=$password
keyAlias=$alias
storeFile=$store_file
storeType=PKCS12
EOF

base64_value="$(base64 < "$keystore" | tr -d '\n')"
cat > "$secrets" <<EOF
KEYSTORE_BASE64=$base64_value
KEYSTORE_PASSWORD=$password
KEY_ALIAS=$alias
KEY_PASSWORD=$password
EOF

rm -f "$password_file"
chmod 600 "$keystore" "$props" "$secrets"

echo "Created $keystore"
echo "Wrote the passwords to $props"
echo "Wrote the GitHub secret values to $secrets"
echo "Back up the key and the passwords now. See SIGNING.md."
