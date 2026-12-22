# basic_auth

A program that uses basilisk for an everyday task: it prints the header that logs in to a web server by HTTP
Basic authentication.

```sh
../../tools/bazel.sh test //:basic_auth_test
../../tools/bazel.sh build //:basic_auth
bazel-bin/basic_auth Aladdin 'open sesame'
```

It prints `Authorization: Basic QWxhZGRpbjpvcGVuIHNlc2FtZQ==`, RFC 7617's example. `credentials` in
`src/main.rt` is proved to give what `specs/Lib.antt` says, from basilisk's contract alone.
