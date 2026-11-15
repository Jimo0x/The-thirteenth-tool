#!/usr/bin/env python3
"""Downloads one member of a remote zip with HTTP range requests, resuming a partial download.

Usage: fetch_zip_member.py URL MEMBER OUTPUT
The Godot export templates archive is 1.2 GB; the project only needs the templates it exports with.
"""
import http.client
import io
import struct
import sys
import time
import urllib.request
import zipfile
import zlib
from pathlib import Path

ATTEMPTS = 10


def fetch_range(url: str, start: int, end: int):
    request = urllib.request.Request(url, headers={"Range": f"bytes={start}-{end}"})
    response = urllib.request.urlopen(request, timeout=60)
    if response.status != 206:
        sys.exit(f"fetch_zip_member: server ignored the range request (HTTP {response.status}); download the whole archive instead")
    return response


class RemoteFile(io.RawIOBase):
    """Just enough of a seekable file for zipfile to read the central directory."""

    def __init__(self, url: str):
        self.url = url
        self.position = 0
        with fetch_range(url, 0, 0) as response:
            self.size = int(response.headers["Content-Range"].rsplit("/", 1)[1])

    def seekable(self) -> bool:
        return True

    def readable(self) -> bool:
        return True

    def tell(self) -> int:
        return self.position

    def seek(self, offset: int, whence: int = io.SEEK_SET) -> int:
        self.position = offset + {io.SEEK_SET: 0, io.SEEK_CUR: self.position, io.SEEK_END: self.size}[whence]
        return self.position

    def read(self, count: int = -1) -> bytes:
        end = self.size if count < 0 else min(self.position + count, self.size)
        if end <= self.position:
            return b""
        with fetch_range(self.url, self.position, end - 1) as response:
            data = response.read()
        self.position += len(data)
        return data


def download(url: str, start: int, length: int, part: Path) -> None:
    for attempt in range(1, ATTEMPTS + 1):
        done = part.stat().st_size if part.exists() else 0
        if done >= length:
            return
        try:
            with fetch_range(url, start + done, start + length - 1) as response, part.open("ab") as out:
                while chunk := response.read(1 << 16):
                    out.write(chunk)
        except (OSError, http.client.HTTPException) as error:
            print(f"fetch_zip_member: interrupted at {done}/{length} bytes ({error}), attempt {attempt}/{ATTEMPTS}", file=sys.stderr)
            time.sleep(5)
    if not part.exists() or part.stat().st_size < length:
        sys.exit(f"fetch_zip_member: still incomplete after {ATTEMPTS} attempts; rerun to resume {part}")


def main(url: str, member: str, output: str) -> None:
    remote = RemoteFile(url)
    try:
        info = zipfile.ZipFile(remote).getinfo(member)
    except KeyError:
        sys.exit(f"fetch_zip_member: '{member}' is not in {url}")
    if info.compress_type not in (zipfile.ZIP_STORED, zipfile.ZIP_DEFLATED):
        sys.exit(f"fetch_zip_member: unsupported compression {info.compress_type} for '{member}'")

    # The local header repeats the name and has its own extra field, so its length is read, not assumed.
    remote.seek(info.header_offset)
    name_length, extra_length = struct.unpack("<HH", remote.read(30)[26:30])
    data_start = info.header_offset + 30 + name_length + extra_length

    part = Path(output + ".part")
    download(url, data_start, info.compress_size, part)

    raw = part.read_bytes()
    data = raw if info.compress_type == zipfile.ZIP_STORED else zlib.decompress(raw, -15)
    if zlib.crc32(data) != info.CRC:
        part.unlink()
        sys.exit(f"fetch_zip_member: checksum mismatch for '{member}'; the partial file was deleted, rerun to download it again")
    Path(output).write_bytes(data)
    part.unlink()


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    main(*sys.argv[1:])
