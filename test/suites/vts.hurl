# warm-up request so the server zone has traffic
GET http://localhost:8080/test/health
HTTP 200

GET http://localhost:8080/test/vts
HTTP 200
[Asserts]
header "Content-Type" contains "application/json"
jsonpath "$.nginxVersion" exists
jsonpath "$.connections.active" >= 1
jsonpath "$.serverZones" exists
jsonpath "$.serverZones['*'].requestCounter" >= 1
