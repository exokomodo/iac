# Bootstrap

Terraform remote state for `digitalocean/main/` lives in a private, versioned DigitalOcean Space
(`exokomodo-tfstate` in `nyc3`) using Terraform's `s3` backend with `use_lockfile = true`.

Because a backend must exist before Terraform can store state in it, `digitalocean-state.bash`
creates and checks the Space directly via `curl --aws-sigv4` (no `awscli` required).

## Prerequisites

Set `SPACES_ACCESS_KEY_ID` and `SPACES_SECRET_ACCESS_KEY` (Full Access Spaces key) in `.env` at
the repository root or export them in your shell.

Required tools: `curl` (with `--aws-sigv4`), `openssl`, and `jq`.

## Commands

Run from the repository root (use `gmake` on macOS):

```bash
gmake bootstrap          # create private Space, enable versioning, probe locking
gmake bootstrap/doctor   # read-only check of ACL, versioning, and state object
```

Or invoke the script directly to override defaults:

```bash
./bootstrap/digitalocean-state.bash --help
./bootstrap/digitalocean-state.bash create --bucket exokomodo-tfstate --region nyc3
./bootstrap/digitalocean-state.bash doctor --bucket exokomodo-tfstate --region nyc3
```

Both commands are safe to re-run: `create` is idempotent and `doctor` is strictly read-only.
Credentials are written to a `0600` curl config file inside a `0700` temporary directory deleted on
exit, so secrets never appear in process arguments or terminal output.

## Recovering state from versioning

Versioning is enabled on `exokomodo-tfstate`, so previous state snapshots are preserved when
state is overwritten. You can list and download prior versions of `digitalocean/main.tfstate` from
the DigitalOcean Spaces console or any S3-compatible client using `SPACES_ACCESS_KEY_ID` and
`SPACES_SECRET_ACCESS_KEY`, then verify the JSON before restoring it.

If a failed apply leaves a stale lock file (`digitalocean/main.tfstate.tflock`), confirm no apply
is running in GitHub Actions or locally before unlocking with `terraform force-unlock <lock-id>`.
