# go-gost/x local replace

`go-gost-x` is a copy of `github.com/go-gost/x@v0.28.1` with one fix:

**File:** `connector/socks/v5/connector.go` — `connectUDP` no longer calls `ResolveUDPAddr` on empty `address`.

Stock gost UDP ASSOCIATE does `Router.Dial(ctx, "udp", "")`. Upstream socks5 with `metadata.relay=udp` (RFC ASSOCIATE) must tolerate that empty address; otherwise ASSOCIATE fails with REP=1 before talking to the upstream.

`go.mod` uses:

```text
replace github.com/go-gost/x => ./third_party/go-gost-x
```

Rebuild and redeploy the `gost` binary after pulling this change:

```bash
go build -o gost ./cmd/gost
```
