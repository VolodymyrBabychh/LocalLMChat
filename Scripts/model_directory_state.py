#!/usr/bin/env python3

import json
import os
import sys
from pathlib import Path
from typing import List, Optional, Tuple


def resolved_file_size(path: Path) -> Optional[int]:
    try:
        return path.resolve().stat().st_size
    except OSError:
        return None


def model_manifest(directory: Path) -> Optional[Tuple[List[str], Optional[int]]]:
    index_path = directory / "model.safetensors.index.json"
    if not index_path.is_file():
        return None

    try:
        payload = json.loads(index_path.read_text())
    except (OSError, json.JSONDecodeError):
        return None

    weight_map = payload.get("weight_map")
    if not isinstance(weight_map, dict):
        return None

    required_files = sorted({str(value) for value in weight_map.values()})
    metadata = payload.get("metadata")
    total_size = metadata.get("total_size") if isinstance(metadata, dict) else None
    if not isinstance(total_size, int):
        total_size = None

    return required_files, total_size


def is_model_directory_complete(directory: Path) -> bool:
    if not (directory / "config.json").is_file():
        return False

    manifest = model_manifest(directory)
    if manifest is None:
        return (directory / "model.safetensors").is_file()

    required_files, total_size = manifest
    downloaded_bytes = 0

    for file_name in required_files:
        file_path = directory / file_name
        file_size = resolved_file_size(file_path)
        if file_size is None:
            return False
        downloaded_bytes += file_size

    return total_size is None or downloaded_bytes >= total_size


def first_complete(paths: List[str]) -> int:
    for raw_path in paths:
        candidate = Path(os.path.expanduser(raw_path))
        if is_model_directory_complete(candidate):
            print(candidate)
            return 0
    return 1


def main(argv: List[str]) -> int:
    if len(argv) < 3:
        print("usage: model_directory_state.py first-complete <dir> [<dir> ...]", file=sys.stderr)
        return 2

    command = argv[1]
    if command == "first-complete":
        return first_complete(argv[2:])

    print(f"unknown command: {command}", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
