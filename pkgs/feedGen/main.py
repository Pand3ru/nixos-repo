import argparse
import mimetypes
import fcntl
import os
import random
import re
import shutil
import string
import sys

from datetime import datetime, timezone
from pathlib import Path
from xml.sax.saxutils import escape, quoteattr

import pyexiv2

ANONPRE = "Meow"
FEED = "rss.xml"
# Meow-<30 random chars>-X<upload index>X<suffix>; the optional dash is the old naming
ANONNAME = re.compile(ANONPRE + r"-[A-Z0-9]{30}-X(\d+)X-?(\.\w+)?$")


def index_of(name: str) -> int | None:
    m = ANONNAME.match(name)
    return int(m.group(1)) if m else None


def anon_file(src: Path, idx: int):
    rstr = ''.join(random.choices(string.ascii_uppercase + string.digits, k=30))
    dst = src.with_name(f"{ANONPRE}-{rstr}-X{idx}X{src.suffix.lower()}")
    tmp = src.with_name(f".{dst.name}.tmp")

    # Work on a copy: copyparty dedups uploads into hard-/symlinks, editing in place would
    # strip the metadata of the original somewhere else in the cloud too
    shutil.copyfile(src, tmp)
    try:
        with pyexiv2.Image(str(tmp)) as i:
            i.clear_exif()
            i.clear_xmp()
            i.clear_iptc()
            i.clear_comment()
            i.clear_icc()
            i.clear_thumbnail()
        os.chmod(tmp, 0o644)
        os.rename(tmp, dst)
    except BaseException:
        tmp.unlink(missing_ok=True)
        raise
    src.unlink()


def rfc3339(ts: float) -> str:
    return datetime.fromtimestamp(ts, timezone.utc).isoformat(timespec="seconds")


def feed_xml(title: str, prefix: str, files: list[Path]) -> str:
    entries = []
    for f in files:
        link = f"{prefix}/{f.name}"
        mime = mimetypes.guess_type(f.name)[0] or "image/jpeg"
        img = f"<img src={quoteattr(link)} alt=\"\"/>"
        # Readers pick their list thumbnail from any of these, depending on the reader
        entries.append(f"""
    <entry>
        <title>{escape(f.name)}</title>
        <link href={quoteattr(link)} rel="alternate"/>
        <link href={quoteattr(link)} rel="enclosure" type={quoteattr(mime)} length="{f.stat().st_size}"/>
        <media:thumbnail url={quoteattr(link)}/>
        <media:content url={quoteattr(link)} medium="image" type={quoteattr(mime)}/>
        <content type="html">{escape(img)}</content>
        <id>{escape(link)}</id>
        <updated>{rfc3339(f.stat().st_mtime)}</updated>
    </entry>""")

    updated = max((f.stat().st_mtime for f in files), default=0)
    return f"""<?xml version="1.0" encoding="utf-8"?>
<feed xmlns="http://www.w3.org/2005/Atom" xmlns:media="http://search.yahoo.com/mrss/" xml:lang="en">
<title>{escape(title)}</title>
<link href={quoteattr(prefix + "/")} rel="alternate"/>
<link href={quoteattr(f"{prefix}/{FEED}")} rel="self"/>
<id>{escape(prefix + "/")}</id>
<updated>{rfc3339(updated)}</updated>{"".join(entries)}
</feed>
"""


def main():
    p = argparse.ArgumentParser(prog='feedGen')

    p.add_argument('--target', required=True, help='Target Folder of files')
    p.add_argument('--title', required=True, help='Title of the RSS feed')
    p.add_argument('--prefix', required=True, help='Public URL of the target folder')

    argz = p.parse_args()
    target = Path(argz.target)
    prefix = argz.prefix.rstrip("/")

    # copyparty may fire the upload and delete hooks at the same time
    lock = os.open(target, os.O_RDONLY)
    fcntl.flock(lock, fcntl.LOCK_EX)

    # Whoever serves the folder (caddy) has to be able to read it
    os.chmod(target, 0o755)

    def files() -> list[Path]:
        # dotfiles are our temp files, .PARTIAL are copyparty uploads still in flight
        return [f for f in target.iterdir()
                if f.is_file() and not f.name.startswith(".")
                and not f.name.endswith(".PARTIAL") and f.name != FEED]

    nxt = max((index_of(f.name) or 0 for f in files()), default=0) + 1
    for f in sorted(files(), key=lambda f: f.stat().st_mtime):
        if index_of(f.name) is not None:
            continue
        try:
            anon_file(f, nxt)
        except Exception as e:
            # Stays under its original name, out of the feed and unserved
            print(f"skipping {f.name}: {e}", file=sys.stderr)
            continue
        nxt += 1

    served = sorted((f for f in files() if index_of(f.name) is not None),
                    key=lambda f: index_of(f.name))

    tmp = target / f".{FEED}.tmp"
    tmp.write_text(feed_xml(argz.title, prefix, served))
    os.chmod(tmp, 0o644)
    os.rename(tmp, target / FEED)


if __name__ == "__main__":
    main()
