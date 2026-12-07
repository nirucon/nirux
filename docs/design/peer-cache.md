# Peer cache over Tailscale

Phase 6 of the NIRUX roadmap: one host downloads a release once, the others on
the same LAN take the files from it over the tailnet.

## Protocol

- Client: `NIRUX_MIRROR=peer:HOST[:PORT]` (default port 47833). HOST is a
  Tailscale IPv4 address, a name `tailscale ip -4 HOST` resolves to one, or a
  loopback address. Anything else is not used.
- Request: `GET /sha256/<64 lowercase hex digits>` over plain HTTP. Answer:
  200 with the file, 404 when the peer does not have it, 503 when four
  transfers already run, 403 for a client outside 100.64.0.0/10,
  fd7a:115c:a1e0::/48 and loopback.
- There are no names and no paths in the protocol, so a peer can only hand out
  a file whose checksum the client already knows from the signed SHA256SUMS of
  the release it installs.

## Trust

A peer is transport only. SHA256SUMS and SHA256SUMS.minisig always come from
the release (GitHub, then the GitLab mirror), and the signature is checked
before the first file is fetched, exactly as without a peer. A file from the
peer is kept only when its SHA-256 is the one the list names; then `verify`
checks it once more, as every download. Plain HTTP is therefore enough: the
tailnet encrypts the transport and the checksum decides the content.

## Fallback

`release_fetch` asks the peer first, then the delta, the zstd copy and the
whole file from GitHub (and the GitLab mirror). A peer that does not answer or
sends wrong content is not asked again in the same run (`PEER_CACHE_DOWN`);
a 404 only skips that file.

## Server

`nirux peer-cache serve [--port PORT] [--for SECONDS] [--until-stdin-closes]`

- Python standard library, started on demand, never a resident service. It
  stops after `--for` seconds (default 1800), or when its standard input closes
  (`--until-stdin-closes`, used by `nirurel rollout` over SSH, so the server
  ends with the rollout even if the SSH connection drops).
- Listens only on the address `tailscale ip -4` prints. The test override
  `NIRUX_PEER_TEST_BIND` takes a loopback address only.
- Index, built once at start: files named by their checksum in the asset cache
  (`~/.local/share/nirux/cache/assets`), and the regular files (no links) in
  `bin/` of the active and the other installed generations, hashed. Nothing
  else on the machine can be named in a request.
- Read-only: files are opened with `O_NOFOLLOW` and only read.

## nirurel rollout

`nirux fleet --json` reports `lan` per host: a hash of the default gateway's
address and MAC. `nirurel rollout --apply` groups the hosts after the canary
by `lan`. In a group with two or more hosts, one host (the canary when it is on
that LAN, otherwise the first host of the group, updated from GitHub) runs
`nirux peer-cache serve --until-stdin-closes` over SSH, and the others run
`env NIRUX_MIRROR=peer:ADDRESS:PORT nirux update`. A host whose nirux has no
peer cache yet ignores the setting (it is not `none`, so the GitLab fallback
stays on).

## Later

The Rust nirux core can take over both ends unchanged: the same request,
the same index, the same rule that only the signed checksum decides.
