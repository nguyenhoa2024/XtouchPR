# keys.sh <folder>: throw-away keys, certificates and signatures made by the openssl program, for keys.lua
set -e; mkdir -p "$1"; cd "$1"; [ -f ok ] && exit 0
openssl req -x509 -newkey rsa:2048 -nodes -keyout ca.key -out ca.pem -days 3650 -subj "/CN=Test CA/O=Org" 2>/dev/null
openssl req -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -keyout srv.key -out srv.csr -subj "/CN=localhost" 2>/dev/null
printf 'subjectAltName=DNS:localhost,DNS:*.example.test,IP:127.0.0.1' > ext
openssl x509 -req -in srv.csr -CA ca.pem -CAkey ca.key -CAcreateserial -out srv.pem -days 3650 -extfile ext 2>/dev/null
openssl req -x509 -newkey rsa:2048 -nodes -keyout other.key -out other.pem -days 3650 -subj "/CN=localhost" 2>/dev/null
openssl rsa -in ca.key -pubout -out ca.pub 2>/dev/null; openssl rsa -in ca.key -RSAPublicKey_out -out ca.rpub 2>/dev/null
openssl pkcs8 -topk8 -in ca.key -v2 aes128 -passout pass:geheim -out ca.enc 2>/dev/null
openssl rsa -in ca.key -traditional -out ca.trad 2>/dev/null; openssl rsa -in ca.key -outform DER -traditional -out ca.der 2>/dev/null
printf 'hello key' > msg; openssl dgst -sha256 -sign ca.key -out msg.sig msg; openssl dgst -sha1 -sign srv.key -out msg.ecsig msg
openssl pkeyutl -encrypt -pubin -inkey ca.pub -in msg -out msg.enc; openssl pkeyutl -encrypt -pubin -inkey ca.pub -in msg -pkeyopt rsa_padding_mode:oaep -out msg.oaep
openssl x509 -in srv.pem -noout -serial -startdate -enddate -fingerprint -sha256 > srv.info; touch ok
