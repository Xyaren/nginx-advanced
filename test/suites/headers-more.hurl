# more_set_headers adds a header
# more_clear_headers removes the Server header (core nginx can only hide the version)
GET http://localhost:8080/test/headers
HTTP 200
[Asserts]
header "X-Test" == "ok"
header "Server" not exists
