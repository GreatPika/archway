"""Maintainer archive lifecycle driver; expected SHA-256 requires a trusted channel."""

import argparse
from pathlib import Path

from archive import install, remove


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("install", "remove"))
    parser.add_argument("--destination", required=True, type=Path)
    parser.add_argument("--archive", type=Path)
    parser.add_argument("--sha256")
    args = parser.parse_args()
    if args.action == "install":
        if args.archive is None or args.sha256 is None:
            parser.error("install requires --archive and an independently trusted --sha256")
        install(args.archive, args.sha256, args.destination)
    else:
        if args.archive is not None or args.sha256 is not None:
            parser.error("remove accepts only --destination")
        remove(args.destination)


if __name__ == "__main__":
    main()
