import numpy as np

from hbridge_rel.ltspice_raw import read_raw


def _write_raw(path, offset):
    names = ["time", "V(a)", "I(L1)"]
    hdr = (
        "Title: test\nDate: x\nPlotname: Transient Analysis\nFlags: real forward\n"
        f"No. Variables: 3\nNo. Points: 2\nOffset: {offset}\nCommand: test\nVariables:\n"
        + "".join(f"\t{i}\t{n}\t{'time' if i == 0 else 'voltage'}\n" for i, n in enumerate(names))
        + "Binary:\n"
    )
    rec = np.dtype([("t", "<f8"), ("v", "<f4", (2,))])
    arr = np.array([(0.0, (1.0, 2.0)), (1e-9, (3.0, 4.0))], dtype=rec)
    path.write_bytes(hdr.encode("utf-16-le") + arr.tobytes())


def test_binary_utf16_with_offset(tmp_path):
    p = tmp_path / "x.raw"
    _write_raw(p, 1.8e-4)
    r = read_raw(p)
    assert r.names == ["time", "V(a)", "I(L1)"]
    np.testing.assert_allclose(r.time, [1.8e-4, 1.8e-4 + 1e-9])
    np.testing.assert_allclose(r.trace("i(l1)"), [2.0, 4.0])
