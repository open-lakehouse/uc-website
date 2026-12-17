---
title: Configure S3-compatible storage
summary: Register MinIO AIStor, VAST, RustFS, or another S3-compatible store
  with an access key credential and an external location that names its
  endpoint, then vend path-scoped sessions.
diataxis: how-to
project: unitycatalog
canonical: https://unitycatalog.io/docs/how-to/s3-compatible-storage/
companions:
  - url: "https://unitycatalog.io/docs/how-to/s3-compatible-storage/snippets/s3_compatible.py"
    kind: python
    purpose: "Register S3-compatible storage with Unity Catalog, and check what it vends."
    run: "AWS_ENDPOINT_URL_S3=http://s3.uc-local.localhost:9000 AWS_REGION=us-east-1 UNITY_CATALOG_URL=http://localhost:8080/api/2.1/unity-catalog uv run https://unitycatalog.io/docs/how-to/s3-compatible-storage/snippets/s3_compatible.py"
    requires-python: ">=3.11"
    services: ["unitycatalog"]
  - url: "https://unitycatalog.io/docs/how-to/s3-compatible-storage/snippets/s3_compatible.sh"
    kind: shell
    purpose: "Register S3-compatible storage with the uc CLI, and check what the server vends."
    run: "bash s3_compatible.sh"
    services: ["unitycatalog"]
environment:
  title: "Unity Catalog 0.8.0 with PostgreSQL and RustFS on one machine"
  dir: "uc-docs-env/uc-local"
  start: ["curl -fsSL https://unitycatalog.io/docs/env/uc-local.tar.gz | tar -xz", "export UC_SERVER_CREDENTIAL_ENCRYPTION_KEY=\"${UC_SERVER_CREDENTIAL_ENCRYPTION_KEY:-$(openssl rand -base64 32)}\"", "cd uc-docs-env/uc-local && docker compose up -d --wait", "export AWS_ENDPOINT_URL_S3=http://s3.uc-local.localhost:9000", "export AWS_REGION=us-east-1", "export UNITY_CATALOG_URL=http://localhost:8080/api/2.1/unity-catalog"]
  stop: "docker compose down"
  elements: ["postgresql", "rustfs", "unityCatalogServer"]
  index: "https://unitycatalog.io/docs/env/environments.json"
---

## Companion files

CI-tested scripts that run this page's examples end to end. A script that exits 0 has passed its checks.

They need Unity Catalog 0.8.0 with PostgreSQL and RustFS on one machine running. To start it (also `environment` in this file's frontmatter):

```bash
curl -fsSL https://unitycatalog.io/docs/env/uc-local.tar.gz | tar -xz
export UC_SERVER_CREDENTIAL_ENCRYPTION_KEY="${UC_SERVER_CREDENTIAL_ENCRYPTION_KEY:-$(openssl rand -base64 32)}"
cd uc-docs-env/uc-local && docker compose up -d --wait
export AWS_ENDPOINT_URL_S3=http://s3.uc-local.localhost:9000
export AWS_REGION=us-east-1
export UNITY_CATALOG_URL=http://localhost:8080/api/2.1/unity-catalog
```

- [`s3_compatible.py`](https://unitycatalog.io/docs/how-to/s3-compatible-storage/snippets/s3_compatible.py) (Python): Register S3-compatible storage with Unity Catalog, and check what it vends.
  - run: `AWS_ENDPOINT_URL_S3=http://s3.uc-local.localhost:9000 AWS_REGION=us-east-1 UNITY_CATALOG_URL=http://localhost:8080/api/2.1/unity-catalog uv run https://unitycatalog.io/docs/how-to/s3-compatible-storage/snippets/s3_compatible.py`
- [`s3_compatible.sh`](https://unitycatalog.io/docs/how-to/s3-compatible-storage/snippets/s3_compatible.sh) (Shell): Register S3-compatible storage with the uc CLI, and check what the server vends.
  - run: `bash s3_compatible.sh` from `uc-docs-env/uc-local`

A [Unity Catalog](https://unitycatalog.io/docs/explanation/what-is-unity-catalog/ "The open-source reference server implementing the Unity Catalog specification.") server reaches S3-compatible storage, such as MinIO AIStor, VAST, Ceph, or RustFS, with an access key pair of the store instead of an IAM role. With the store's Security Token Service (STS), the server vends short-lived sessions scoped to a path. Two catalog objects are involved:

| Name on this page                 | What it is                                                                                                   |
| --------------------------------- | ------------------------------------------------------------------------------------------------------------ |
| Storage credential `lake_storage` | The store's access key pair, and optionally a role to assume on its STS. The server encrypts the secret key. |
| External location `lake`          | Binds `s3://lake` to the credential and names the store's S3 endpoint.                                       |

Paths stay `s3://<bucket>/<path>`. The server sends requests for a path to the endpoint of the external location that covers it, and every credential it vends carries that endpoint, so clients don't need their own endpoint setting.

> **Prerequisites**
>
> - [Docker](https://docs.docker.com/get-started/get-docker/) with Compose v2, for the local environment.
> - [uv](https://docs.astral.sh/uv/getting-started/installation/), for the Python examples, and the [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html).
> - A server with a credential encryption key: [Set and rotate the credential encryption key](https://unitycatalog.io/docs/how-to/credential-encryption-key/).
> - A bucket named `lake` on the store.

## Start a store

The steps below read the store from four variables: its S3 endpoint in `S3_ENDPOINT`, its access key pair in `S3_ACCESS_KEY_ID` and `S3_SECRET_ACCESS_KEY`, and the role to assume on its STS in `S3_ROLE_ARN`. Export them for your own store, or start one of the docs' environments, each with Unity Catalog and a PostgreSQL metastore beside the store:

**RustFS**

RustFS runs on this machine, and its root key pair can assume any role:

```bash
curl -fsSL https://unitycatalog.io/docs/env/uc-local.tar.gz | tar -xz
export UC_SERVER_CREDENTIAL_ENCRYPTION_KEY="${UC_SERVER_CREDENTIAL_ENCRYPTION_KEY:-$(openssl rand -base64 32)}"
cd uc-docs-env/uc-local && docker compose up -d --wait
export AWS_ENDPOINT_URL_S3=http://s3.uc-local.localhost:9000
export AWS_REGION=us-east-1
export UNITY_CATALOG_URL=http://localhost:8080/api/2.1/unity-catalog
```

The services Unity Catalog 0.8.0 with PostgreSQL and RustFS on one machine runs and how clients reach them

```mermaid
flowchart LR
    n0(["<b>Clients</b>"]):::clients
    n1["<b>Postgres</b><br/>relational db"]:::component
    n2["<b>RustFS</b><br/>object store"]:::component
    n3["<b>Unity Catalog (OSS)</b><br/>data catalog"]:::component
    n0 -->|":9000"| n2
    n0 -->|":8080"| n3
    n3 -->|"PostgreSQL: unitycatalog"| n1
    n3 -->|"S3: unity"| n2
    classDef clients fill:#f1f5f9,stroke:#64748b
    classDef gateway fill:#ede9fe,stroke:#7c3aed
    classDef component fill:#eff6ff,stroke:#2563eb
    classDef external fill:#fafafa,stroke:#737373,stroke-dasharray: 4 3
```

```bash
export S3_ENDPOINT=http://s3.uc-local.localhost:9000
export S3_ACCESS_KEY_ID=rustfs-root S3_SECRET_ACCESS_KEY=rustfs-root-secret
export S3_ROLE_ARN=arn:aws:iam:::role/lake
```

Create the bucket:

`s3_compatible.sh`

```bash
AWS_ACCESS_KEY_ID=$S3_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY=$S3_SECRET_ACCESS_KEY \
  aws s3 mb s3://lake --endpoint-url "$S3_ENDPOINT"
```

**MinIO AIStor**

MinIO AIStor runs on this machine on an AIStor Free license, which covers a single node. Its setup creates the `lake` bucket and a user allowed only that bucket, because MinIO refuses `AssumeRole` with the root keys:

1. **Download the environment**

   ```bash
   curl -fsSL https://unitycatalog.io/docs/env/uc-aistor.tar.gz | tar -xz
   cd uc-docs-env/uc-aistor
   bash
   ```

   Every later step runs in this bash shell, from this folder.

2. **Set the MinIO AIStor license**

   MinIO AIStor denies every S3 call without a license. Its free license covers a single node, which is what the stack runs: sign up at [min.io/pricing](https://www.min.io/pricing) (Free), then in [SUBNET](https://subnet.min.io) open Deployments → License Key and copy the key. The server reads it from `AISTOR_LICENSE` in the environment of the process that starts the stack; Compose passes it through, and it is never written into this directory.

   ```sh
   export AISTOR_LICENSE="<the license key>"
   ```

   With `trestle up`, keep it in this machine's keychain instead (`<target>` is the workspace or environment, as for any `trestle var set`): `trestle var set <target> --secret AISTOR_LICENSE`.

3. **Set Unity Catalog's credential encryption key**

   Unity Catalog seals the secrets of the storage credentials it stores (an S3-compatible store's keys) with a key read from `UC_SERVER_CREDENTIAL_ENCRYPTION_KEY` in the environment of the process that starts the stack. Compose passes it through to the server, and it is never written into this directory. When the server registers an S3-compatible store, the stack doesn't start without it. The key is 32 random bytes, base64. Generate one once and keep it: secrets sealed under one can't be read with another.

   ```sh
   export UC_SERVER_CREDENTIAL_ENCRYPTION_KEY="$(openssl rand -base64 32)"
   ```

   `trestle up` generates one the first time and keeps it in this machine's keychain. To set your own (`<target>` is the workspace or environment, as for any `trestle var set`): `openssl rand -base64 32 | trestle var set <target> --secret UC_SERVER_CREDENTIAL_ENCRYPTION_KEY`.

4. **Set the services' own credentials**

   The services the stack runs use these credentials. Unless `secrets.env` sets them, they are fixed development values, the same in every environment.

   | Credential                                  | Name in `secrets.env`        |
   | ------------------------------------------- | ---------------------------- |
   | Postgres superuser password                 | `LOCAL_POSTGRES_PASSWORD`    |
   | MinIO AIStor root user                      | `LOCAL_AISTOR_ROOT_USER`     |
   | MinIO AIStor root password                  | `LOCAL_AISTOR_ROOT_PASSWORD` |
   | MinIO AIStor access key of the stack's user | `LOCAL_AISTOR_ACCESS_KEY`    |
   | MinIO AIStor secret key of the stack's user | `LOCAL_AISTOR_SECRET_KEY`    |

   To replace them with random ones, add them to `secrets.env` and render again. Rendering writes each value into every file that uses it (`.env`, `modules/*/.env/`, `modules/*/secrets/`):

   ```bash
   cat >> secrets.env <<EOF
   LOCAL_POSTGRES_PASSWORD=$(openssl rand -hex 32)
   LOCAL_AISTOR_ROOT_USER=$(openssl rand -hex 10)
   LOCAL_AISTOR_ROOT_PASSWORD=$(openssl rand -hex 20)
   LOCAL_AISTOR_ACCESS_KEY=$(openssl rand -hex 10)
   LOCAL_AISTOR_SECRET_KEY=$(openssl rand -hex 20)
   EOF
   trestle env render .
   ```

   Do this before the first start. Services keep the credentials they first started with in their persisted data (under the data root, `.data/` by default), so a later change also needs that data removed, or the credential changed inside the service.

5. **Start the stack**

   Start every service and wait until each one is healthy:

   ```bash
   docker compose up -d --wait
   ```

   Each service is then published on its own host port. `LAYOUT.md` lists every route and address.

   Then point your clients at it:

   ```bash
   export AWS_ENDPOINT_URL_S3=http://s3.uc-aistor.localhost:9000
   export AWS_REGION=us-east-1
   export UNITY_CATALOG_URL=http://localhost:8080/api/2.1/unity-catalog
   ```

The services Unity Catalog 0.8.0 with MinIO AIStor and PostgreSQL runs and how clients reach them

```mermaid
flowchart LR
    n0(["<b>Clients</b>"]):::clients
    n1["<b>MinIO AIStor</b><br/>object store"]:::component
    n2["<b>Postgres</b><br/>relational db"]:::component
    n3["<b>Unity Catalog (OSS)</b><br/>data catalog"]:::component
    n0 -->|":9000"| n1
    n0 -->|":8080"| n3
    n3 -->|"PostgreSQL: unitycatalog"| n2
    n3 -->|"S3: lake"| n1
    classDef clients fill:#f1f5f9,stroke:#64748b
    classDef gateway fill:#ede9fe,stroke:#7c3aed
    classDef component fill:#eff6ff,stroke:#2563eb
    classDef external fill:#fafafa,stroke:#737373,stroke-dasharray: 4 3
```

```bash
export S3_ENDPOINT=http://s3.uc-aistor.localhost:9000
export S3_ACCESS_KEY_ID=aistor-stack S3_SECRET_ACCESS_KEY=aistor-stack-secret
export S3_ROLE_ARN=arn:aws:iam:::role/lake
```

MinIO ignores the role: a session gets the policy of the user who assumed it, narrowed to the path the server vends for.

On an [AIStor server](https://www.min.io/download/aistor-server) of your own, register a user other than root, with a policy that allows the bucket. Unity Catalog calls the endpoint from the server and clients call it from their own hosts, so use a host name both resolve, never `localhost`.

**VAST**

A VAST cluster serves S3 at a virtual IP pool of the tenant that owns the bucket. Unity Catalog and PostgreSQL run on this machine, and the setup creates the `lake` bucket on the cluster with an S3 user's key pair. Export the cluster's `VAST_S3_ENDPOINT`, `VAST_S3_ACCESS_KEY_ID`, `VAST_S3_SECRET_ACCESS_KEY`, and `VAST_S3_ROLE_ARN` before the bucket step. Only that step reads them, so the stack starts without rendering again:

1. **Download the environment**

   ```bash
   curl -fsSL https://unitycatalog.io/docs/env/uc-vast.tar.gz | tar -xz
   cd uc-docs-env/uc-vast
   bash
   ```

   Every later step runs in this bash shell, from this folder.

2. **Load the deployment helpers**

   The steps below read the secrets they need from `secrets.env` and save the ones they create there:

   ```bash
   # Secrets kept in secrets.env (git-ignored) are read like exported ones.
   if [ -f secrets.env ]; then
     set -a
     # shellcheck source=/dev/null
     . ./secrets.env
     set +a
   fi

   # save_secret NAME VALUE: record NAME in secrets.env (and this shell), unless secrets.env
   # already sets it.
   save_secret() {
     if [ -f secrets.env ] && grep -q "^$1=" secrets.env; then
       echo "secrets.env already sets $1; leaving it as is"
     else
       (umask 077 && printf '%s=%s\n' "$1" "$2" >> secrets.env)
       echo "saved $1 to secrets.env"
     fi
     export "$1=$2"
   }
   ```

3. **Create the buckets**

   Create the buckets the stack uses: `lake`, through the S3-compatible API at `${VAST_S3_ENDPOINT}`. The script needs the AWS CLI, signed in with credentials that may create buckets (a profile, SSO, or keys); without any, it uses the stack's key. Set `VAST_S3_ACCESS_KEY_ID` and `VAST_S3_SECRET_ACCESS_KEY` to a key that may read and write them. The stack's key must also be allowed to assume `${VAST_S3_ROLE_ARN}`.

   On the VAST cluster, the endpoint is a virtual IP pool of the tenant that owns the buckets, with S3 enabled on its views. VAST answers path-style requests only, and accepts any signing region. The key is an S3 user's, with an identity policy that allows `s3:*` on the buckets. VAST's STS answers only over HTTPS: `${VAST_S3_ENDPOINT}` must be an `https://` endpoint, and the role's trust policy must name the S3 user.

   ```bash
   region='us-east-1'
   endpoint=(--endpoint-url "${VAST_S3_ENDPOINT}")
   # A VAST S3 user's key creates its buckets: the stack's, unless the AWS CLI has its own.
   if [ -z "${AWS_ACCESS_KEY_ID:-}" ] && [ -z "${AWS_PROFILE:-}" ]; then
     export AWS_ACCESS_KEY_ID="${VAST_S3_ACCESS_KEY_ID}"
     export AWS_SECRET_ACCESS_KEY="${VAST_S3_SECRET_ACCESS_KEY}"
   fi
   for bucket in 'lake' ; do
     if aws s3api head-bucket --bucket "$bucket" ${endpoint[@]+"${endpoint[@]}"} 2>/dev/null; then
       echo "bucket $bucket exists"
     elif [ "$region" = us-east-1 ]; then
       aws s3api create-bucket --bucket "$bucket" --region "$region" \
         ${endpoint[@]+"${endpoint[@]}"} >/dev/null
       echo "created bucket $bucket"
     else
       aws s3api create-bucket --bucket "$bucket" --region "$region" \
         --create-bucket-configuration "LocationConstraint=$region" \
         ${endpoint[@]+"${endpoint[@]}"} >/dev/null
       echo "created bucket $bucket"
     fi
   done
   ```

4. **Set Unity Catalog's credential encryption key**

   Unity Catalog seals the secrets of the storage credentials it stores (an S3-compatible store's keys) with a key read from `UC_SERVER_CREDENTIAL_ENCRYPTION_KEY` in the environment of the process that starts the stack. Compose passes it through to the server, and it is never written into this directory. When the server registers an S3-compatible store, the stack doesn't start without it. The key is 32 random bytes, base64. Generate one once and keep it: secrets sealed under one can't be read with another.

   ```sh
   export UC_SERVER_CREDENTIAL_ENCRYPTION_KEY="$(openssl rand -base64 32)"
   ```

   `trestle up` generates one the first time and keeps it in this machine's keychain. To set your own (`<target>` is the workspace or environment, as for any `trestle var set`): `openssl rand -base64 32 | trestle var set <target> --secret UC_SERVER_CREDENTIAL_ENCRYPTION_KEY`.

5. **Supply the hosted resources' secrets**

   The hosted resources read `VAST_S3_ACCESS_KEY_ID`, `VAST_S3_ENDPOINT`, `VAST_S3_ROLE_ARN`, `VAST_S3_SECRET_ACCESS_KEY`. Set them in `secrets.env` beside `env.toml` (git-ignored; the scripts above save what they create there) or export them, then render again so the stack picks them up:

   ```bash
   trestle env render .
   ```

6. **Set the services' own credentials**

   The services the stack runs use these credentials. Unless `secrets.env` sets them, they are fixed development values, the same in every environment.

   | Credential                  | Name in `secrets.env`     |
   | --------------------------- | ------------------------- |
   | Postgres superuser password | `LOCAL_POSTGRES_PASSWORD` |

   To replace them with random ones, add them to `secrets.env` and render again. Rendering writes each value into every file that uses it (`.env`, `modules/*/.env/`, `modules/*/secrets/`, all git-ignored):

   ```bash
   cat >> secrets.env <<EOF
   LOCAL_POSTGRES_PASSWORD=$(openssl rand -hex 32)
   EOF
   trestle env render .
   ```

   Do this before the first start. Services keep the credentials they first started with in their persisted data (under the data root, `.data/` by default), so a later change also needs that data removed, or the credential changed inside the service.

7. **Start the stack**

   Start every service and wait until each one is healthy:

   ```bash
   docker compose up -d --wait
   ```

   Each service is then published on its own host port. `LAYOUT.md` lists every route and address.

   Then point your clients at it:

   ```bash
   export AWS_REGION=us-east-1
   export UNITY_CATALOG_URL=http://localhost:8080/api/2.1/unity-catalog
   ```

The services Unity Catalog 0.8.0 with PostgreSQL and a VAST cluster runs and how clients reach them

```mermaid
flowchart LR
    n0(["<b>Clients</b>"]):::clients
    n1["<b>Postgres</b><br/>relational db"]:::component
    n3["<b>Unity Catalog (OSS)</b><br/>data catalog"]:::component
    subgraph cloud0["Hosted"]
        n2["<b>VAST DataStore</b><br/>object store"]:::external
    end
    n0 -->|":8080"| n3
    n3 -->|"PostgreSQL: unitycatalog"| n1
    n3 -->|"S3: lake · token"| n2
    classDef clients fill:#f1f5f9,stroke:#64748b
    classDef gateway fill:#ede9fe,stroke:#7c3aed
    classDef component fill:#eff6ff,stroke:#2563eb
    classDef external fill:#fafafa,stroke:#737373,stroke-dasharray: 4 3
```

```bash
export S3_ENDPOINT=$VAST_S3_ENDPOINT
export S3_ACCESS_KEY_ID=$VAST_S3_ACCESS_KEY_ID S3_SECRET_ACCESS_KEY=$VAST_S3_SECRET_ACCESS_KEY
export S3_ROLE_ARN=$VAST_S3_ROLE_ARN
```

VAST's STS answers only over HTTPS, so `S3_ENDPOINT` is an `https://` URL, and the role's trust policy names the S3 user. For a cluster without a role, create the credential as in [Vend without STS](#vend-without-sts).

## Set up the client

Set up the client for your interface:

**Python SDK**

Start Python with the SDK:

```bash
uv run --with unitycatalog-client==0.8.0 --with obstore==0.11.1 python -m asyncio
```

`s3_compatible.py`

```python
import os

import obstore
from obstore.store import S3Store
from unitycatalog.client import (
    ApiClient,
    Configuration,
    CreateCredentialRequest,
    CreateExternalLocation,
    CredentialPurpose,
    CredentialsApi,
    ExternalLocationsApi,
    GenerateTemporaryPathCredential,
    PathOperation,
    S3CompatibleAccessKeyRequest,
    TemporaryCredentialsApi,
    UpdateCredentialRequest,
    UpdateExternalLocation,
)

config = Configuration(host="http://localhost:8080/api/2.1/unity-catalog")
```

Create the API objects from an open client: `async with ApiClient(config) as api: credentials = CredentialsApi(api)`.

**CLI**

`s3_compatible.sh`

```bash
uc() { docker exec unitycatalog bin/uc "$@"; }
UC=http://localhost:8080/api/2.1/unity-catalog
```

The CLI connects to `http://localhost:8080` by default. Pass `--server` and `--auth_token` to reach a different server.

## Create a storage credential

Register the key pair as an `s3_compatible_access_key` credential with the `STORAGE` purpose:

**Python SDK**

`s3_compatible.py`

```python
cred = await credentials.create_credential(
    CreateCredentialRequest(
        name="lake_storage",
        purpose=CredentialPurpose.STORAGE,
        s3_compatible_access_key=S3CompatibleAccessKeyRequest(
            access_key_id=os.environ["S3_ACCESS_KEY_ID"],
            secret_access_key=os.environ["S3_SECRET_ACCESS_KEY"],
            role_arn=os.environ["S3_ROLE_ARN"],
        ),
        comment="Read/write on s3://lake",
    )
)
print(cred.s3_compatible_access_key)
```

**CLI**

`s3_compatible.sh`

```bash
uc credential create --name lake_storage \
  --s3_access_key_id "$S3_ACCESS_KEY_ID" \
  --s3_secret_access_key "$S3_SECRET_ACCESS_KEY" \
  --s3_role_arn "$S3_ROLE_ARN" \
  --comment "Read/write on s3://lake" \
  --output jsonPretty
```

The response carries `access_key_id` and `role_arn`, never the secret key.

`role_arn` makes the server call `AssumeRole` on the store's STS with the key pair and vend the resulting session, narrowed to the requested path and operation. It must start with `arn:`. A store that ignores roles, such as MinIO, still needs an ARN-shaped value. The server sends `AssumeRole` to the external location's endpoint. If the store's STS answers elsewhere, set `sts_endpoint` (`--s3_sts_endpoint`) to its `http[s]://host[:port]`, with no path. The server calls it itself and never vends it. Without `role_arn`, see [Vend without STS](#vend-without-sts).

**Required privileges:** ownership of the metastore, or `CREATE STORAGE
CREDENTIAL` on it.

## Create an external location

An external location makes the server use the credential for every path under its URL. For an S3-compatible credential, it must be an `s3://` URL and must name the store's `endpoint`, as `http[s]://host[:port]`:

**Python SDK**

`s3_compatible.py`

```python
location = await locations.create_external_location(
    CreateExternalLocation(
        name="lake",
        url="s3://lake",
        credential_name="lake_storage",
        endpoint=os.environ["S3_ENDPOINT"],
        path_style_access=True,
    )
)
print(location.url, location.endpoint, location.path_style_access)
```

**CLI**

`s3_compatible.sh`

```bash
uc external_location create --name lake \
  --url s3://lake \
  --credential_name lake_storage \
  --endpoint "$S3_ENDPOINT" \
  --path_style_access true \
  --output jsonPretty
```

`path_style_access: true` makes clients name the bucket in the request path (`http://s3.uc-local.localhost:9000/lake/…`). Without it, they use virtual-hosted requests, which put the bucket in the host name (`http://lake.s3.uc-local.localhost:9000/…`). Virtual-hosted is the default because it's the Amazon S3 addressing style that S3 clients send unless told otherwise. It needs a store that answers on `<bucket>.<host>` and DNS that resolves those names, and a bucket name that's a host name label: 3 to 63 lowercase letters, digits, and hyphens, without dots. Turn on path style for a store reached by an IP address, or by a host name without a wildcard record.

Each external location has one endpoint, so one credential can serve buckets on several stores, and one bucket name can live on two stores under different locations. Locations can't overlap.

**Required privileges:** ownership of the metastore; or `CREATE EXTERNAL
LOCATION` on the metastore plus ownership of, or `CREATE EXTERNAL LOCATION` on, the storage credential.

## Check that the server vends credentials

Ask for temporary credentials on a path under the location. With `role_arn`, the response holds a session from the store's STS in `aws_temp_credentials`, and the location's settings in `external_location_settings.s3_compatible`: its `endpoint`, `region`, and `path_style_access`.

**Python SDK**

The example writes and lists a file with the vended session, at the vended endpoint. obstore sends path-style requests to a custom endpoint:

`s3_compatible.py`

```python
vended = await vending.generate_temporary_path_credentials(
    GenerateTemporaryPathCredential(
        url="s3://lake/landing",
        operation=PathOperation.PATH_READ_WRITE,
    )
)
keys = vended.aws_temp_credentials
settings = vended.external_location_settings.s3_compatible
print(settings.endpoint, settings.region, settings.path_style_access)

store = S3Store(
    "lake",
    prefix="landing",
    endpoint=settings.endpoint,
    region=settings.region,
    access_key_id=keys.access_key_id,
    secret_access_key=keys.secret_access_key,
    session_token=keys.session_token,
    client_options={"allow_http": True},
)
await obstore.put_async(store, "hello.txt", b"vended by Unity Catalog\n")
print([meta["path"] for meta in await obstore.list(store).collect_async()])
```

**CLI**

The `uc` CLI has no command for this, so call the REST API:

`s3_compatible.sh`

```bash
curl -s -X POST "$UC/temporary-path-credentials" \
  -H 'Content-Type: application/json' \
  -d '{"url": "s3://lake/landing", "operation": "PATH_READ_WRITE"}'
```

To use the session with the AWS CLI, export `access_key_id`, `secret_access_key`, and `session_token` as `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, and `AWS_SESSION_TOKEN`, and the endpoint as `AWS_ENDPOINT_URL_S3`.

The session reaches only the requested path. Keys vended for `s3://lake/landing` with `PATH_READ_WRITE` can't write to, list, or read `s3://lake/curated` or `s3://lake/landing-other`, and keys vended with `PATH_READ` can't write under `s3://lake/landing`. The region is the one the store reports for the bucket, or `us-east-1` if it reports none.

A client that ignores `external_location_settings` sends the vended keys to Amazon S3 instead of your store. Give such clients the endpoint themselves, or don't vend keys to them.

**Required privileges:** for a path that no table, volume, or registered model owns, ownership of the metastore or of the external location, or `READ FILES` on the location (`PATH_READ`) or both `READ FILES` and `WRITE FILES` (`PATH_READ_WRITE`). For a path inside a table or volume, the usual privileges on that object apply instead.

## Vend without STS

For a store without STS, register the credential without `role_arn`. An update replaces the whole key, so it repeats the secret key, and leaving out `role_arn` removes it:

**Python SDK**

`s3_compatible.py`

```python
await credentials.update_credential(
    name="lake_storage",
    update_credential_request=UpdateCredentialRequest(
        s3_compatible_access_key=S3CompatibleAccessKeyRequest(
            access_key_id=os.environ["S3_ACCESS_KEY_ID"],
            secret_access_key=os.environ["S3_SECRET_ACCESS_KEY"],
        ),
    ),
)
endpoint_only = await vending.generate_temporary_path_credentials(
    GenerateTemporaryPathCredential(
        url="s3://lake/landing", operation=PathOperation.PATH_READ
    )
)
print(endpoint_only.aws_temp_credentials)  # None: bring your own keys
print(endpoint_only.external_location_settings.s3_compatible.endpoint)
```

**CLI**

`s3_compatible.sh`

```bash
uc credential update --name lake_storage \
  --s3_access_key_id "$S3_ACCESS_KEY_ID" \
  --s3_secret_access_key "$S3_SECRET_ACCESS_KEY" \
  --output jsonPretty
```

The key pair is then the server's own identity for the store, and the server property `server.s3-compatible-storage.static-key-vending` decides what clients receive:

- `endpoint-only`, the default: the location's settings, but no keys. Engines bring their own key pair.
- `static-key`: the key pair itself. It isn't narrowed to the requested path or operation, so any client that may read one table can use it for everything the key reaches, writes included. Changing privileges in Unity Catalog doesn't revoke a key pair the server already vended.

To vend the key pair, set the property in `server.properties` and restart the server:

`server.properties`

```properties
# Vend the credential's own key pair to clients, for S3-compatible storage
# without STS. The default, endpoint-only, vends no keys.
server.s3-compatible-storage.static-key-vending=static-key
```

Without `role_arn`, the vended `expiration_time` is an hour ahead in both modes. It's when a client may fetch again to pick up a changed endpoint or key pair, not when the keys expire.

## Update or delete an external location

Update an external location's endpoint, addressing style, credential, comment, or name:

**Python SDK**

`s3_compatible.py`

```python
await locations.update_external_location(
    name="lake",
    update_external_location=UpdateExternalLocation(
        path_style_access=False,
    ),
)
```

**CLI**

`s3_compatible.sh`

```bash
uc external_location update --name lake \
  --path_style_access false \
  --output jsonPretty
```

> **Warning**
>
> A new `endpoint` moves data access for every path under the location to the new host, including tables and volumes that other principals own. While a table, volume, or registered model is stored under the location, or a catalog or schema keeps its managed storage there, the server refuses to change `endpoint` or `path_style_access` unless you pass `force`.

A location keeps its kind of storage: one with an endpoint takes only another `s3_compatible_access_key` credential. To move a location to other storage, delete it and create a new one. Delete the location first, then the credential:

**Python SDK**

`s3_compatible.py`

```python
await locations.delete_external_location(name="lake")
await credentials.delete_credential(name="lake_storage")
```

**CLI**

`s3_compatible.sh`

```bash
uc external_location delete --name lake
uc credential delete --name lake_storage
```

Deleting either object removes only the catalog entry. The bucket and its data stay.

**Required privileges:** to update, ownership of the metastore, or ownership of or `MANAGE` on the location plus ownership of (or `CREATE EXTERNAL LOCATION` on) any new credential. To delete, ownership of or `MANAGE` on the object, or ownership of the metastore.

## Next steps

- [Set managed storage for catalogs and schemas](https://unitycatalog.io/docs/how-to/managed-storage-s3/) under this external location.
- [Read and write files with obstore](https://unitycatalog.io/docs/how-to/obstore-credentials/) using the credentials the server vends.
- Learn [how credential vending works](https://unitycatalog.io/docs/explanation/credential-vending/).
