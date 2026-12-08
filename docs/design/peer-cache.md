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

- `nirux-core peer-cache serve` (core/src/peer.rs, std only, no Python since
  the a-fleet branch), started on demand, never a resident service. It
  stops after `--for` seconds (default 1800), or when its standard input closes
  (`--until-stdin-closes`, used by `nirurel rollout` over SSH, so the server
  ends with the rollout even if the SSH connection drops).
- Listens only on the address `tailscale ip -4` prints. The test override
  `NIRUX_PEER_TEST_BIND` takes a loopback address only.
- Index, built once at start: files named by their checksum in the asset cache
  (`~/.local/share/nirux/cache/assets`) and the content store
  (`~/.local/share/nirux/store`), and the regular files (no links) in `bin/`
  of the active and the other installed generations, hashed. Nothing else on
  the machine can be named in a request.
- Read-only: a file is opened only when it is still the regular file the
  index found (lstat, then the same device and inode after opening), and
  only read.

## nirurel rollout

`nirux fleet --json` reports `lan` per host: a hash of the default gateway's
address and MAC. `nirurel rollout --apply` groups the hosts after the canary
by `lan`. In a group with two or more hosts, one host (the canary when it is on
that LAN, otherwise the first host of the group, updated from GitHub) runs
`nirux peer-cache serve --until-stdin-closes` over SSH, and the others run
`env NIRUX_MIRROR=peer:ADDRESS:PORT nirux update`. A host whose nirux has no
peer cache yet ignores the setting (it is not `none`, so the GitLab fallback
stays on).

## In nirux-core

Both ends are nirux-core's (core/src/peer.rs) with the same request, the same
rules and the same messages as the Python server and the curl client before:

- The server binds only the address `tailscale ip -4` prints (or loopback
  with `NIRUX_PEER_TEST_BIND`), answers 403 to any client outside
  100.64.0.0/10, fd7a:115c:a1e0::/48 and 127.0.0.0/8, serves only
  `GET /sha256/<sum>` from its index, lists nothing, and opens a file only
  when it is still the regular file (same device and inode) the index found,
  so a link swapped in afterwards is never followed. At most four transfers
  (503 beyond) and 32 connections at a time; a client that sends nothing is
  dropped after 30 seconds.
- The index also takes the content store (`$STATE/store/<sha256>`), named by
  checksum like the asset cache, and hashes each inode of the generations
  once, so a start costs a directory listing where the store already has the
  programs.
- `nirux-core fetch` asks the peer first for every file, before deltas, the
  zstd copy and the whole file; a peer that sent wrong content or did not
  answer is not asked again in that run (one message, even with four parallel
  downloads). The shell's own download path asks through
  `nirux-core peer-cache fetch SUM OUT` (0: in place, 4: the peer does not have
  it, 1: do not ask this peer again).
