"""Check ELF LOAD alignment for every 64-bit library shipped in a Play bundle."""
import struct
import sys
import zipfile

def check_bundle(path):
    count = 0
    failures = []
    with zipfile.ZipFile(path) as bundle:
        for name in bundle.namelist():
            if not name.endswith(".so") or not any(f"/lib/{abi}/" in name for abi in ("arm64-v8a", "x86_64")):
                continue
            data = bundle.read(name)
            if data[:6] != b"\x7fELF\x02\x01":
                raise ValueError(f"Invalid 64-bit Android library: {name}")
            header_offset = struct.unpack_from("<Q", data, 32)[0]
            header_size, header_count = struct.unpack_from("<HH", data, 54)
            loads = []
            for i in range(header_count):
                offset = header_offset + i * header_size
                segment_type, _, file_offset, address, _, _, _, alignment = struct.unpack_from("<IIQQQQQQ", data, offset)
                if segment_type == 1:
                    loads.append(alignment >= 16384 and (address - file_offset) % 16384 == 0)
            if not loads or not all(loads):
                failures.append(name)
            count += 1
    if not count or failures:
        raise SystemExit("16 KB alignment check failed: " + ", ".join(failures))
    print(f"Verified 16 KB ELF alignment for {count} bundled 64-bit libraries.")

if __name__ == "__main__":
    check_bundle(sys.argv[1])
