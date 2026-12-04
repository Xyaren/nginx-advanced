# brotli_static serves the precompressed test.txt.br for clients accepting br
GET http://localhost:8080/test/brotli/test.txt
Accept-Encoding: gzip, br
HTTP 200
[Asserts]
header "Content-Encoding" == "br"
header "Content-Type" contains "text/plain"
# hurl decodes the br body, so this proves the payload is valid brotli
body == "hello brotli\n"

# without br support nothing is served: only the .br file exists
GET http://localhost:8080/test/brotli/test.txt
Accept-Encoding: gzip
HTTP 404
