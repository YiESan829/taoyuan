#!/usr/bin/env python3
"""
Fix Godot 4.8-stable non-Gradle Android export bug where every <provider>'s
android:authorities in binary AndroidManifest.xml is overwritten with
"<package>.fileprovider", causing Android PackageManager to reject the APK
with duplicate provider authority ("App not installed").

Restores androidx.startup.InitializationProvider's authority to
"<package>.androidx-startup" and verifies no duplicate provider authorities
remain inside AndroidManifest.xml.
"""

from __future__ import annotations

import shutil
import struct
import sys
import tempfile
import zipfile
from pathlib import Path

RES_XML_TYPE = 0x0003
RES_STRING_POOL_TYPE = 0x0001
RES_XML_START_ELEMENT_TYPE = 0x0102
TYPE_STRING = 0x03


def _read_string_pool(data: bytes, chunk_offset: int) -> tuple[list[str], int, int, int, bytes]:
    ctype, hsize, csize = struct.unpack_from("<HHI", data, chunk_offset)
    if ctype != RES_STRING_POOL_TYPE:
        raise ValueError(f"Expected RES_STRING_POOL_TYPE (0x0001), got {ctype:#x}")
    str_count, style_count, flags, strings_start, styles_start = struct.unpack_from(
        "<5I", data, chunk_offset + 8
    )
    if style_count != 0 or styles_start != 0:
        raise ValueError("Styled StringPool in AndroidManifest.xml is not supported")
    is_utf8 = bool(flags & (1 << 8))
    offsets = struct.unpack_from(f"<{str_count}I", data, chunk_offset + hsize)
    base = chunk_offset + strings_start
    strings: list[str] = []
    for off in offsets:
        p = base + off
        if is_utf8:
            l1 = data[p]
            p += 1
            if l1 & 0x80:
                p += 1
            l2 = data[p]
            p += 1
            if l2 & 0x80:
                l2 = ((l2 & 0x7F) << 8) | data[p]
                p += 1
            strings.append(data[p : p + l2].decode("utf-8"))
        else:
            length = struct.unpack_from("<H", data, p)[0]
            p += 2
            if length & 0x8000:
                length = ((length & 0x7FFF) << 16) | struct.unpack_from("<H", data, p)[0]
                p += 2
            strings.append(data[p : p + length * 2].decode("utf-16le"))
    return strings, csize, flags, hsize, data[chunk_offset + csize :]


def _encode_utf8_entry(text: str) -> bytes:
    u16_len = len(text.encode("utf-16le")) // 2
    raw = text.encode("utf-8")
    out = bytearray()
    for n in (u16_len, len(raw)):
        if n > 0x7F:
            out.append(((n >> 8) & 0x7F) | 0x80)
            out.append(n & 0xFF)
        else:
            out.append(n)
    out.extend(raw)
    out.append(0)
    return bytes(out)


def _encode_utf16_entry(text: str) -> bytes:
    raw = text.encode("utf-16le")
    u16_len = len(raw) // 2
    out = bytearray()
    if u16_len > 0x7FFF:
        out.extend(struct.pack("<HH", ((u16_len >> 16) & 0x7FFF) | 0x8000, u16_len & 0xFFFF))
    else:
        out.extend(struct.pack("<H", u16_len))
    out.extend(raw)
    out.extend(b"\x00\x00")
    return bytes(out)


def _build_string_pool(strings: list[str], flags: int) -> bytes:
    is_utf8 = bool(flags & (1 << 8))
    hsize = 28
    offsets: list[int] = []
    blob = bytearray()
    for s in strings:
        offsets.append(len(blob))
        blob.extend(_encode_utf8_entry(s) if is_utf8 else _encode_utf16_entry(s))
    while len(blob) % 4 != 0:
        blob.append(0)
    strings_start = hsize + 4 * len(strings)
    csize = strings_start + len(blob)
    header = struct.pack(
        "<HHI5I",
        RES_STRING_POOL_TYPE,
        hsize,
        csize,
        len(strings),
        0,  # style_count
        flags,
        strings_start,
        0,  # styles_start
    )
    offset_table = struct.pack(f"<{len(offsets)}I", *offsets)
    return header + offset_table + bytes(blob)


def _scan_manifest_elements(rest: bytes, strings: list[str]) -> tuple[str, list[dict]]:
    """Scan XML chunks after StringPool to find package name and all <provider> tags."""
    package_name = ""
    providers: list[dict] = []
    pos = 0
    while pos + 8 <= len(rest):
        ctype, hsize, csize = struct.unpack_from("<HHI", rest, pos)
        if csize < 8 or pos + csize > len(rest):
            raise ValueError(f"Corrupt AXML chunk at offset {pos}: type={ctype:#x}, size={csize}")
        if ctype == RES_XML_START_ELEMENT_TYPE:
            # ResXMLTree_node (16 bytes) + ResXMLTree_attrExt (20 bytes)
            name_idx = struct.unpack_from("<i", rest, pos + 20)[0]
            attr_start, attr_size, attr_count = struct.unpack_from("<HHH", rest, pos + 24)
            tag_name = strings[name_idx] if 0 <= name_idx < len(strings) else ""
            attr_base = pos + hsize + attr_start
            if tag_name == "manifest":
                for i in range(attr_count):
                    ap = attr_base + i * attr_size
                    a_name_idx, a_raw_val = struct.unpack_from("<ii", rest, ap + 4)
                    if 0 <= a_name_idx < len(strings) and strings[a_name_idx] == "package":
                        if 0 <= a_raw_val < len(strings):
                            package_name = strings[a_raw_val]
            elif tag_name == "provider":
                p_info: dict = {
                    "name": "",
                    "authorities": "",
                    "auth_str_idx": -1,
                    "auth_attr_offset": -1,
                }
                for i in range(attr_count):
                    ap = attr_base + i * attr_size
                    a_name_idx, a_raw_val = struct.unpack_from("<ii", rest, ap + 4)
                    val_type = rest[ap + 15]
                    val_data = struct.unpack_from("<i", rest, ap + 16)[0]
                    attr_name = strings[a_name_idx] if 0 <= a_name_idx < len(strings) else ""
                    if attr_name == "name" and 0 <= a_raw_val < len(strings):
                        p_info["name"] = strings[a_raw_val]
                    elif attr_name == "authorities" and val_type == TYPE_STRING:
                        idx = a_raw_val if a_raw_val >= 0 else val_data
                        if 0 <= idx < len(strings):
                            p_info["authorities"] = strings[idx]
                            p_info["auth_str_idx"] = idx
                            p_info["auth_attr_offset"] = ap
                providers.append(p_info)
        pos += csize
    return package_name, providers


def patch_android_manifest_bytes(data: bytes) -> tuple[bytes, bool]:
    ftype, fhsize, fsize = struct.unpack_from("<HHI", data, 0)
    if ftype != RES_XML_TYPE or fhsize != 8 or fsize != len(data):
        raise ValueError(
            f"Invalid AXML header: type={ftype:#x}, hsize={fhsize}, fsize={fsize}, actual={len(data)}"
        )

    strings, _sp_size, flags, _sp_hsize, rest = _read_string_pool(data, fhsize)
    package_name, providers = _scan_manifest_elements(rest, strings)
    if not package_name:
        raise ValueError("Could not find package attribute in AndroidManifest.xml")

    rest_mut = bytearray(rest)
    changed = False

    # Count how many providers reference each string index to avoid clobbering shared indices
    idx_usage: dict[int, int] = {}
    for p in providers:
        idx = p["auth_str_idx"]
        if idx >= 0:
            idx_usage[idx] = idx_usage.get(idx, 0) + 1

    for p in providers:
        if p["name"] == "androidx.startup.InitializationProvider":
            expected = f"{package_name}.androidx-startup"
            if p["authorities"] != expected:
                old_idx = p["auth_str_idx"]
                if old_idx >= 0 and idx_usage.get(old_idx, 0) == 1:
                    strings[old_idx] = expected
                else:
                    new_idx = len(strings)
                    strings.append(expected)
                    ap = p["auth_attr_offset"]
                    # Update both rawValue (+8) and typedValue.data (+16)
                    struct.pack_into("<i", rest_mut, ap + 8, new_idx)
                    struct.pack_into("<i", rest_mut, ap + 16, new_idx)
                changed = True

    new_pool = _build_string_pool(strings, flags)
    new_total_size = 8 + len(new_pool) + len(rest_mut)
    new_data = struct.pack("<HHI", RES_XML_TYPE, 8, new_total_size) + new_pool + bytes(rest_mut)

    # Re-parse and assert zero duplicate provider authorities remain
    v_strings, _, _, _, v_rest = _read_string_pool(new_data, 8)
    _, v_providers = _scan_manifest_elements(v_rest, v_strings)
    seen: dict[str, str] = {}
    for p in v_providers:
        auth = p["authorities"]
        if not auth:
            continue
        if auth in seen:
            raise ValueError(
                f"Duplicate provider authority '{auth}' between {seen[auth]} and {p['name']}"
            )
        seen[auth] = p["name"]

    return new_data, changed


def patch_apk(apk_path: Path) -> None:
    with zipfile.ZipFile(apk_path, "r") as zin:
        manifest_bytes = zin.read("AndroidManifest.xml")
        patched_manifest, changed = patch_android_manifest_bytes(manifest_bytes)
        if not changed:
            print(f"[fix_android_manifest] {apk_path}: provider authorities already valid.")
            return

        with tempfile.NamedTemporaryFile(dir=apk_path.parent, suffix=".apk", delete=False) as tf:
            tmp_path = Path(tf.name)

        try:
            with zipfile.ZipFile(tmp_path, "w") as zout:
                for item in zin.infolist():
                    # Strip stale APK signatures before zipalign + apksigner re-signing
                    if item.filename.startswith("META-INF/"):
                        continue
                    payload = (
                        patched_manifest
                        if item.filename == "AndroidManifest.xml"
                        else zin.read(item.filename)
                    )
                    new_info = zipfile.ZipInfo(filename=item.filename, date_time=item.date_time)
                    new_info.compress_type = item.compress_type
                    new_info.external_attr = item.external_attr
                    new_info.create_system = item.create_system
                    zout.writestr(new_info, payload, compress_type=item.compress_type)
            shutil.move(str(tmp_path), str(apk_path))
            print(
                f"[fix_android_manifest] Patched {apk_path}: restored unique "
                "androidx.startup.InitializationProvider authority (re-zipalign & re-sign required)."
            )
        finally:
            if tmp_path.exists():
                tmp_path.unlink()


def main() -> int:
    if len(sys.argv) != 2:
        print(f"Usage: {sys.argv[0]} <path/to/app.apk>", file=sys.stderr)
        return 2
    patch_apk(Path(sys.argv[1]))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
