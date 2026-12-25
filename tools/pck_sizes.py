#!/usr/bin/env python3
"""Godot 데이터 묶음(.pck)에서 무엇이 용량을 차지하는지 폴더별, 파일별로 보여 준다.

쓰는 법: python3 tools/pck_sizes.py <파일.pck>
가져온 에셋은 .godot/imported 대신 원본 파일의 폴더로 센다. MB는 1,048,576바이트다.
"""
import collections
import os
import re
import struct
import sys

MB = 1024 * 1024
DIR_ENCRYPTED = 1


def read_entries(path):
    """(경로, 시작 위치, 크기) 목록을 돌려준다."""
    with open(path, "rb") as f:
        magic, version, _, _, _, flags, base, directory = struct.unpack("<4s5IQQ", f.read(40))
        if magic != b"GDPC" or version not in (3, 4):
            raise ValueError("읽을 수 있는 pck가 아닙니다")
        if flags & DIR_ENCRYPTED:
            raise ValueError("목록이 암호화된 pck는 읽을 수 없습니다")
        f.seek(directory)
        entries = []
        for _ in range(struct.unpack("<I", f.read(4))[0]):
            name = f.read(struct.unpack("<I", f.read(4))[0]).rstrip(b"\0").decode()
            offset, size, _, _ = struct.unpack("<QQ16sI", f.read(36))
            entries.append((name.removeprefix("res://"), base + offset, size))
        return entries


def imported_sources(path, entries):
    """가져온 파일의 경로를 원본 파일의 경로로 잇는다."""
    sources = {}
    with open(path, "rb") as f:
        for name, offset, size in entries:
            if name.endswith((".import", ".remap")):
                f.seek(offset)
                text = f.read(size).decode("utf-8", "replace")
                for target in re.findall(r'"res://(\.godot/[^"]+)"', text):
                    sources[target] = name.rsplit(".", 1)[0]
    return sources


def main():
    path = sys.argv[1]
    entries = read_entries(path)
    sources = imported_sources(path, entries)
    folders, files = collections.Counter(), collections.Counter()
    for name, _, size in entries:
        source = sources.get(name, name)
        files[source] += size
        folders["/".join(source.split("/")[:-1][:2]) or "(맨 위)"] += size

    print(f"파일 {len(entries)}개, 내용 합계 {sum(files.values()) / MB:.1f}MB, pck 길이 {os.path.getsize(path) / MB:.1f}MB")
    print("폴더별(MB):")
    for name, size in folders.most_common():
        print(f"{size / MB:8.2f}  {name}")
    print("큰 파일 40개(MB):")
    for name, size in files.most_common(40):
        print(f"{size / MB:8.2f}  {name}")


if __name__ == "__main__":
    main()
