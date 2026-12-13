#!/usr/bin/env python3
"""Tiny HTTPS static server used by scripts/serve-ipo.sh.

Binds the port as root (if needed), then drops privileges to the invoking
user before serving. Only serves the given directory.
"""
import functools
import http.server
import os
import ssl
import sys


def main() -> None:
    if len(sys.argv) != 5:
        print("usage: https_server.py <dir> <cert> <key> <port>", file=sys.stderr)
        sys.exit(2)

    web_dir, cert, key, port = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])

    handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=web_dir)
    httpd = http.server.ThreadingHTTPServer(("127.0.0.1", port), handler)

    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ctx.load_cert_chain(cert, key)
    httpd.socket = ctx.wrap_socket(httpd.socket, server_side=True)

    # Drop root privileges after binding the privileged port.
    if os.geteuid() == 0 and os.environ.get("SUDO_UID") and os.environ.get("SUDO_GID"):
        os.setgid(int(os.environ["SUDO_GID"]))
        os.setuid(int(os.environ["SUDO_UID"]))

    print(f"Serving {web_dir} at https://ipo.click:{port}", flush=True)
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
