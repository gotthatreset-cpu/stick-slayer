"""Read and write Ogg Vorbis with the libsndfile that comes with Blender.

There is no ffmpeg here and nothing may be downloaded, but Blender has both
numpy and sndfile.dll. So run anything that imports this with Blender's own
Python, which is an ordinary one:

    "<Blender>/5.x/python/bin/python.exe" tools/audio/make_sounds.py
"""

import ctypes
import os
import sys

import numpy as np

OGG_VORBIS = 0x200000 | 0x0060
SET_QUALITY = 0x1300


class Info(ctypes.Structure):
    _fields_ = [("frames", ctypes.c_int64), ("rate", ctypes.c_int), ("channels", ctypes.c_int),
                ("format", ctypes.c_int), ("sections", ctypes.c_int), ("seekable", ctypes.c_int)]


def _library():
    home = os.path.dirname(os.path.abspath(sys.executable))
    for _up in range(5):
        shared = os.path.join(home, "blender.shared")
        if os.path.isfile(os.path.join(shared, "sndfile.dll")):
            os.add_dll_directory(shared)
            return ctypes.CDLL(os.path.join(shared, "sndfile.dll"))
        home = os.path.dirname(home)
    raise SystemExit("run this with Blender's python: see tools/audio/ogg.py")


LIB = _library()
LIB.sf_open.restype = ctypes.c_void_p
LIB.sf_open.argtypes = [ctypes.c_char_p, ctypes.c_int, ctypes.POINTER(Info)]
for call in ("sf_writef_float", "sf_readf_float"):
    getattr(LIB, call).argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_int64]
    getattr(LIB, call).restype = ctypes.c_int64
LIB.sf_close.argtypes = [ctypes.c_void_p]
LIB.sf_command.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p, ctypes.c_int]


def write(path, samples, rate=44100, quality=0.45):
    data = np.ascontiguousarray(samples, dtype=np.float32)
    info = Info(0, rate, 1 if data.ndim == 1 else data.shape[1], OGG_VORBIS, 0, 0)
    file = LIB.sf_open(os.fsencode(path), 0x20, ctypes.byref(info))
    if not file:
        raise SystemExit("cannot write " + path)
    LIB.sf_command(file, SET_QUALITY, ctypes.byref(ctypes.c_double(quality)), 8)
    # In pieces: the encoder keeps each call on the stack.
    for at in range(0, len(data), 4096):
        piece = np.ascontiguousarray(data[at:at + 4096])
        LIB.sf_writef_float(file, piece.ctypes.data, len(piece))
    LIB.sf_close(file)


def read(path):
    """(samples as one channel, rate)"""
    info = Info()
    file = LIB.sf_open(os.fsencode(path), 0x10, ctypes.byref(info))
    if not file:
        raise SystemExit("cannot read " + path)
    data = np.zeros((info.frames, info.channels), dtype=np.float32)
    LIB.sf_readf_float(file, data.ctypes.data, info.frames)
    LIB.sf_close(file)
    return data.mean(axis=1), info.rate
