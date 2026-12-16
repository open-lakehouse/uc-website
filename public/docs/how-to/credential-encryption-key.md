---
title: Set and rotate the credential encryption key
summary: Encrypt the secret keys of S3-compatible storage credentials with a key
  you hold, keep it with your database backups, and move the stored secrets to a
  new key.
diataxis: how-to
project: unitycatalog
canonical: https://unitycatalog.io/docs/how-to/credential-encryption-key/
companions:
  - url: "https://unitycatalog.io/docs/how-to/credential-encryption-key/snippets/encryption_key.sh"
    kind: shell
    purpose: "Encrypt the secrets of s3_compatible storage credentials with a key of your own, then move them to a new key. Each region is one step of the page."
    run: "bash encryption_key.sh"
---

## Companion files

CI-tested scripts that run this page's examples end to end. A script that exits 0 has passed its checks.

- [`encryption_key.sh`](https://unitycatalog.io/docs/how-to/credential-encryption-key/snippets/encryption_key.sh) (Shell): Encrypt the secrets of s3_compatible storage credentials with a key of your own, then move them to a new key. Each region is one step of the page.
  - run: `bash encryption_key.sh`

A [Unity Catalog](https://unitycatalog.io/docs/explanation/what-is-unity-catalog/ "The open-source reference server implementing the Unity Catalog specification.") server stores the secret access key of each `s3_compatible_access_key` storage credential in its metadata database, encrypted with AES-256-GCM. You provide the key, so the database alone doesn't reveal the secrets. The steps below run the server with JBang, as in [Run the Unity Catalog server with Java](https://unitycatalog.io/docs/how-to/run-server-with-java/); a container or the Helm chart takes the same variables.

> **Prerequisites**
>
> - A JDK, version 17 or later, and [JBang](https://www.jbang.dev/download/).
> - `curl` and `openssl`.
> - A server folder, `uc-server`, whose metadata survives a restart: an H2 file or [PostgreSQL](https://unitycatalog.io/docs/how-to/configure-backend-db/).
> - The access key pair of your S3-compatible storage, in `S3_ACCESS_KEY_ID` and `S3_SECRET_ACCESS_KEY`.

## Create a key

The key is 32 random bytes in base64. Create one in the folder above `uc-server`, readable by you only:

`encryption_key.sh`

```bash
openssl rand -base64 32 > credential-key
chmod 600 credential-key
```

Keep the key where you keep the database's backups and credentials, such as a secrets manager. A backup of the database restores credentials only together with the key that encrypted them.

## Start the server with the key

Pass the key in `UC_SERVER_CREDENTIAL_ENCRYPTION_KEY`:

`encryption_key.sh`

```bash
export UC_SERVER_CREDENTIAL_ENCRYPTION_KEY="$(cat credential-key)"
cd uc-server
jbang --main io.unitycatalog.server.UnityCatalogServer \
  io.unitycatalog:unitycatalog-server:0.8.0 --port 8080
```

Give every server instance that shares the database the same key. A key that isn't 32 bytes in base64 stops the server at startup. Without a key the server starts, but can't create or use these credentials.

In the Helm chart, put the key in a Kubernetes Secret and name it in `server.credentialEncryptionKeySecret.name`; the chart reads the `encryptionKey` entry unless you set `server.credentialEncryptionKeySecret.key`.

## Store a credential

Create a storage credential with the key pair:

`encryption_key.sh`

```bash
curl -s -X POST http://localhost:8080/api/2.1/unity-catalog/credentials \
  -H 'Content-Type: application/json' -d "{
    \"name\": \"lake-storage\", \"purpose\": \"STORAGE\",
    \"s3_compatible_access_key\": {
      \"access_key_id\": \"$S3_ACCESS_KEY_ID\",
      \"secret_access_key\": \"$S3_SECRET_ACCESS_KEY\"}}"
```

The response carries the `access_key_id` but not the secret. The database row holds the secret as `v1:<key id>:<ciphertext>`, where the key id is derived from the key, so the server can tell which key a stored value needs.

## Rotate the key

The server decrypts with one key at a time. To move the stored secrets to a new key, start the server with the new key, then supply each secret again; the server encrypts it with the key it runs with. Until you do, the credentials whose secrets you haven't supplied again can't vend credentials or reach storage.

1. Stop every server instance, and create the new key, keeping the old one:

   `encryption_key.sh`

   ```bash
   mv credential-key credential-key.old
   openssl rand -base64 32 > credential-key
   chmod 600 credential-key
   ```

2. Start the servers with the new key, with the same command as before.

3. List the credentials whose secrets the server can't read. At each start the server logs one warning per credential, naming the key id the secret was encrypted with and the server's key id:

   `encryption_key.sh`

   ```bash
   grep 'Cannot read the stored secret' uc-server/etc/logs/server.log
   ```

4. Supply the key pair of each listed credential again:

   `encryption_key.sh`

   ```bash
   curl -s -X PATCH http://localhost:8080/api/2.1/unity-catalog/credentials/lake-storage \
     -H 'Content-Type: application/json' -d "{
       \"s3_compatible_access_key\": {
         \"access_key_id\": \"$S3_ACCESS_KEY_ID\",
         \"secret_access_key\": \"$S3_SECRET_ACCESS_KEY\"}}"
   ```

   An update replaces the whole `s3_compatible_access_key` object, so include `assume_role` again if the credential has it.

5. Restart a server and check that the new start logs no warning. Then delete `credential-key.old`, or keep it with the backups taken before the rotation, which still need it.

If you don't have a credential's secret key, create a new key pair in the storage and supply that instead. Then disable the old pair in the storage.

## Next steps

- Restrict who can manage storage credentials: [Core concepts](https://unitycatalog.io/docs/explanation/uc-basics/).
- Keep the metadata in a shared database: [Configure PostgreSQL as the metadata database](https://unitycatalog.io/docs/how-to/configure-backend-db/).
