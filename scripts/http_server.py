#!/usr/bin/env python3
"""Plain HTTP static server used by scripts/serve-ipo.sh (SCHEME=http).

Binds the port as root (if needed), then drops privileges to the invoking
user before serving. Only serves the given directory.
"""
import functools
import http.server
import os
import sys


def main() -> None:
    if len(sys.argv) != 3:
        print("usage: http_server.py <dir> <port>", file=sys.stderr)
        sys.exit(2)

    web_dir, port = sys.argv[1], int(sys.argv[2])

    handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=web_dir)
    httpd = http.server.ThreadingHTTPServer(("127.0.0.1", port), handler)

    # Drop root privileges after binding the privileged port.
    if os.geteuid() == 0 and os.environ.get("SUDO_UID") and os.environ.get("SUDO_GID"):
        os.setgid(int(os.environ["SUDO_GID"]))
        os.setuid(int(os.environ["SUDO_UID"]))

    print(f"Serving {web_dir} at http://ipo.rocks:{port}", flush=True)
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
