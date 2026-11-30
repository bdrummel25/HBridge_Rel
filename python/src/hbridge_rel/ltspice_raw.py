"""Reader for LTspice .raw files (prototype of matlab/ltspice_toolchain/readLTspiceRaw.m)."""

from __future__ import annotations

from dataclasses import dataclass, field
from pathlib import Path

import numpy as np


@dataclass
class RawFile:
    header: dict[str, str]
    names: list[str]
    kinds: list[str]
    data: np.ndarray  # shape (points, variables); column 0 is the axis
    flags: set[str] = field(default_factory=set)

    def trace(self, name: str) -> np.ndarray:
        """Return one trace by name. Case is ignored."""
        low = [n.lower() for n in self.names]
        key = name.lower()
        if key not in low:
            raise KeyError(f"{name} not in raw file. Available: {', '.join(self.names)}")
        return self.data[:, low.index(key)]

    @property
    def time(self) -> np.ndarray:
        """Time axis in seconds. LTspice 26 stores time relative to the 'Offset' header value."""
        return np.abs(self.data[:, 0]) + float(self.header.get("Offset", 0) or 0)


def _encoding(b: bytes) -> str:
    return "utf-16-le" if len(b) > 1 and b[1] == 0 else "latin-1"


def read_raw(path: str | Path) -> RawFile:
    """Read a real-valued LTspice .raw file in binary or ASCII form.

    The function handles UTF-16 and 8-bit headers, the transient layout with a
    double-precision time axis and single-precision values, and the double layout.
    It does not handle complex (AC) data or .step runs.
    """
    b = Path(path).read_bytes()
    enc = _encoding(b)
    binary = True
    i = b.find("Binary:\n".encode(enc))
    if i < 0:
        binary = False
        i = b.find("Values:\n".encode(enc))
    if i < 0:
        raise ValueError("No 'Binary:' or 'Values:' line found.")
    text = b[:i].decode(enc).replace("\r", "")
    body = b[i + len("Binary:\n".encode(enc)) if binary else i + len("Values:\n".encode(enc)):]

    header: dict[str, str] = {}
    names: list[str] = []
    kinds: list[str] = []
    in_vars = False
    for line in text.split("\n"):
        if in_vars:
            parts = line.split()
            if len(parts) >= 3:
                names.append(parts[1])
                kinds.append(parts[2])
            continue
        if line.startswith("Variables:"):
            in_vars = True
            continue
        if ":" in line:
            k, v = line.split(":", 1)
            header.setdefault(k.strip(), v.strip())

    nvar = int(header["No. Variables"])
    npts = int(header["No. Points"])
    flags = set(header.get("Flags", "").split())
    if "complex" in flags:
        raise NotImplementedError("Complex (AC) data is not handled.")
    if len(names) != nvar:
        raise ValueError(f"Header lists {nvar} variables but {len(names)} were parsed.")

    if binary:
        if "double" in flags:
            data = np.frombuffer(body, dtype="<f8", count=npts * nvar).reshape(npts, nvar)
        else:
            rec = np.dtype([("t", "<f8"), ("v", "<f4", (nvar - 1,))])
            if len(body) < npts * rec.itemsize:
                raise ValueError("Binary block is shorter than the header says.")
            arr = np.frombuffer(body, dtype=rec, count=npts)
            data = np.empty((npts, nvar))
            data[:, 0] = arr["t"]
            data[:, 1:] = arr["v"]
    else:
        tokens = body.decode(enc).split()
        vals = []
        k = 0
        for _ in range(npts):
            k += 1  # point index
            vals.extend(float(t) for t in tokens[k:k + nvar])
            k += nvar
        data = np.array(vals).reshape(npts, nvar)

    return RawFile(header=header, names=names, kinds=kinds, data=data, flags=flags)
