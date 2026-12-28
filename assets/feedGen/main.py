import argparse
import os
import random
import string
import re
import sys

import pyexiv2

from os import listdir
from os.path import isfile, join

from pathlib import Path
from dataclasses import dataclass

ANONPRE = "Meow"
REGEX = r'-X\d+X-'
# Programming Gods fear me
MULTIFILE_OFFSET = 0

def get_highest(files: []) -> int:
    highest = 0
    for f in files:
        x = re.findall(REGEX, f)
        if x == []:
            continue
        n = int(re.findall(r'\d+', x[0])[0])
        if n > highest:
            highest = n

    return highest


def anon_file(file: str, prefix: str, idx: int):
    i = pyexiv2.Image(file)
    i.clear_exif()
    i.clear_xmp()
    i.clear_iptc()
    i.clear_xmp()
    i.clear_comment()
    i.clear_icc()
    i.clear_thumbnail()

    suffix = Path(file).suffix
    rstr = ''.join(random.choices(string.ascii_uppercase + string.digits, k=30))
    os.rename(file, f"{prefix}/{ANONPRE}-{rstr}-X{idx}X-{suffix}")

   # We should probably double check here as well 
    

def time():
    from datetime import datetime
    now = datetime.now()
    return now.strftime("%Y-%m-%dT%H:%M:%SZ")


@dataclass
class Item:
    title: str
    link: str

    def toXML(self) -> str:
        return f"""
    <entry>
        <title>{self.title}</title>
        <link href="{self.link}" rel="alternate"/>
    </entry>
        """
    

@dataclass
class Feed:
    items: []
    name: str
    link: str
    id: str

    def toXML(self) -> str:
        items = "" 
        for x in self.items:
            items = items + x.toXML()

        return f"""<?xml version="1.0" encoding="utf-8"?>
<feed xmlns="http://www.w3.org/2005/Atom" xml:lang="en">
<title>{self.name}</title>
<link href="{self.link}" rel="alternate"/>
<id>{self.id}</id>
<updated>{time()}</updated>
{items}
</feed>
        """

def main():
    global MULTIFILE_OFFSET

    items = []

    p = argparse.ArgumentParser(prog='rss')

    p.add_argument('--target', help='Target Folder of files')
    p.add_argument('--title', help='Title of the RSS feed')
    p.add_argument('--prefix', help='Server prefix')

    argz = vars(p.parse_args())

    #print(join(str(argz['target'], "someval")))
    onlyfiles = [f for f in listdir(argz['target']) if isfile(join(argz['target'], f)) and f != "rss.xml"]

    for f in onlyfiles:
        if not f.startswith(ANONPRE):
            highest = get_highest(onlyfiles) + 1
            try:
                anon_file(f"{argz['target']}/{f}", argz['target'], highest+MULTIFILE_OFFSET)
            except RuntimeError as e:
                print(f"skipping {f}: {e}", file=sys.stderr)
                continue
            MULTIFILE_OFFSET = MULTIFILE_OFFSET + 1

    servefiles = [f for f in listdir(argz['target']) if isfile(join(argz['target'], f)) and f.startswith(ANONPRE)]

    def getIndex(file_path: str):
        x = re.findall(REGEX, file_path)
        r = re.findall(r'\d+', x[0])
        return int(r[0])


    # sort by date
    servefiles.sort(key=getIndex)

    # generate feed
    for x in servefiles:
        # title, link
        tmp = Item(x, f"{argz['prefix']}/{x}")
        items.append(tmp)

    # items name link id
    f = Feed(items, argz['title'], argz['prefix'], argz['prefix'])

    cnt = f.toXML()

    with open(join(argz['target'], "rss.xml"), "w") as f:
        f.write(cnt)


if __name__ == "__main__":
    main()

