#!/usr/bin/env bash
# Encrypt the secrets of s3_compatible storage credentials with a key of your
# own, then move them to a new key. Each region is one step of the page.

openssl rand -base64 32 > credential-key
chmod 600 credential-key

export UC_SERVER_CREDENTIAL_ENCRYPTION_KEY="$(cat credential-key)"
cd uc-server
jbang --main io.unitycatalog.server.UnityCatalogServer \
  io.unitycatalog:unitycatalog-server:0.8.0 --port 8080

curl -s -X POST http://localhost:8080/api/2.1/unity-catalog/credentials \
  -H 'Content-Type: application/json' -d "{
    \"name\": \"lake-storage\", \"purpose\": \"STORAGE\",
    \"s3_compatible_access_key\": {
      \"access_key_id\": \"$S3_ACCESS_KEY_ID\",
      \"secret_access_key\": \"$S3_SECRET_ACCESS_KEY\"}}"

mv credential-key credential-key.old
openssl rand -base64 32 > credential-key
chmod 600 credential-key

grep 'Cannot read the stored secret' uc-server/etc/logs/server.log

curl -s -X PATCH http://localhost:8080/api/2.1/unity-catalog/credentials/lake-storage \
  -H 'Content-Type: application/json' -d "{
    \"s3_compatible_access_key\": {
      \"access_key_id\": \"$S3_ACCESS_KEY_ID\",
      \"secret_access_key\": \"$S3_SECRET_ACCESS_KEY\"}}"
