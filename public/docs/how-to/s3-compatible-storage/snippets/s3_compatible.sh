#!/usr/bin/env bash
# Register S3-compatible storage with the uc CLI, and check what the server vends.
#
# The CLI equivalents of s3_compatible.py. With a store running that has a
# bucket named lake, and its S3 endpoint in S3_ENDPOINT, its access key pair in
# S3_ACCESS_KEY_ID and S3_SECRET_ACCESS_KEY, and the role to assume on its STS
# in S3_ROLE_ARN, it runs every step in order.

AWS_ACCESS_KEY_ID=$S3_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY=$S3_SECRET_ACCESS_KEY \
  aws s3 mb s3://lake --endpoint-url "$S3_ENDPOINT"

uc() { docker exec unitycatalog bin/uc "$@"; }
UC=http://localhost:8080/api/2.1/unity-catalog

uc external_location delete --name lake --force true || true
uc credential delete --name lake_storage --force true || true

uc credential create --name lake_storage \
  --s3_access_key_id "$S3_ACCESS_KEY_ID" \
  --s3_secret_access_key "$S3_SECRET_ACCESS_KEY" \
  --s3_role_arn "$S3_ROLE_ARN" \
  --comment "Read/write on s3://lake" \
  --output jsonPretty

uc external_location create --name lake \
  --url s3://lake \
  --credential_name lake_storage \
  --endpoint "$S3_ENDPOINT" \
  --path_style_access true \
  --output jsonPretty

curl -s -X POST "$UC/temporary-path-credentials" \
  -H 'Content-Type: application/json' \
  -d '{"url": "s3://lake/landing", "operation": "PATH_READ_WRITE"}'

uc credential update --name lake_storage \
  --s3_access_key_id "$S3_ACCESS_KEY_ID" \
  --s3_secret_access_key "$S3_SECRET_ACCESS_KEY" \
  --output jsonPretty

uc external_location update --name lake \
  --path_style_access false \
  --output jsonPretty

uc external_location delete --name lake
uc credential delete --name lake_storage
