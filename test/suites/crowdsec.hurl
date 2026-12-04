# Client ips are from the RFC 5737 documentation ranges only:
#   198.51.100.0/24 (TEST-NET-2) - clean clients
#   203.0.113.0/24  (TEST-NET-3) - banned client (see run-tests.sh)

# clean request passes bouncer + appsec
GET http://localhost:8080/test/crowdsec
X-Forwarded-For: 198.51.100.10
HTTP 200
[Asserts]
body == "ok"

# appsec: crowdsecurity/appsec-generic-test (in-band) blocks its test uri
GET http://localhost:8080/crowdsec-test-NtktlJHV4TfBSK3wvlhiOBnl
X-Forwarded-For: 198.51.100.10
HTTP 403

# appsec: crowdsecurity/vpatch-env-access blocks .env access
GET http://localhost:8080/test/crowdsec/.env
X-Forwarded-For: 198.51.100.10
HTTP 403

# appsec: the generic test rule matches the exact uri only
GET http://localhost:8080/test/crowdsec?q=crowdsec-test-NtktlJHV4TfBSK3wvlhiOBnl
X-Forwarded-For: 198.51.100.10
HTTP 200

# lapi decision: ip banned via `cscli decisions add` in run-tests.sh
GET http://localhost:8080/test/crowdsec
X-Forwarded-For: 203.0.113.7
HTTP 403

# other ips are unaffected by the ban
GET http://localhost:8080/test/crowdsec
X-Forwarded-For: 198.51.100.11
HTTP 200
