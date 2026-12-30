#!/usr/bin/python3 -I
# SPDX-License-Identifier: GPL-2.0-only
"""Optional Fn+F11 bridge: listens only for KEY_PROG3 via an evdev mask."""
import ctypes
import fcntl
import os
from pathlib import Path
import struct
import sys

SYS = Path('/sys')
KEYBOARD = '/dev/input/by-path/platform-i8042-serio-0-event-kbd'
KEY_PROG3 = 202
EV_KEY = 1
EVENT = struct.Struct('@llHHi')


def profile(root):
    info = root / 'class/dmi/id'
    if ((info / 'sys_vendor').read_text().strip() != 'SAMSUNG' or
            (info / 'product_name').read_text().strip() != 'NP350V5C'):
        raise RuntimeError('not a Samsung NP350V5C')
    devices = list((root / 'class/platform-profile').glob('platform-profile-*'))
    if len(devices) != 1:
        raise RuntimeError('expected one profile provider')
    dev = devices[0]
    if ((dev / 'name').read_text().strip() != 'samsung-galaxybook' or
            set((dev / 'choices').read_text().split()) != {'balanced', 'quiet'}):
        raise RuntimeError('not the expected profile provider')
    return dev / 'profile'


def toggle(root):
    path = profile(root)
    old = path.read_text().strip()
    if old not in ('quiet', 'balanced'):
        raise RuntimeError('unknown initial profile')
    target = 'quiet' if old == 'balanced' else 'balanced'
    path.write_text(target + '\n')
    if path.read_text().strip() != target:
        raise RuntimeError('profile change not confirmed')
    return target


def mask(fd, kind, nbytes, wanted):
    bits = (ctypes.c_ubyte * nbytes)()
    bits[wanted // 8] = 1 << (wanted % 8)
    # Linux x86-64: EVIOCSMASK, struct input_mask.
    fcntl.ioctl(fd, 0x40104593, struct.pack('=IIQ', kind, nbytes, ctypes.addressof(bits)))


def events(fd, action):
    last = -1000000
    while True:
        raw = os.read(fd, EVENT.size)
        if not raw:
            return
        sec, usec, kind, code, value = EVENT.unpack(raw)
        now = sec * 1000000 + usec
        if (kind, code, value) != (EV_KEY, KEY_PROG3, 1):
            continue
        delta = now - last
        last = now
        if delta >= 450000:
            action()


def main():
    if sys.argv[1:] not in (['--monitor'], ['--switch']):
        raise SystemExit('usage: toggle.py --monitor | --switch')
    path = profile(SYS)
    print('Initial profile:', path.read_text().strip(), flush=True)
    with open(KEYBOARD, 'rb', buffering=0) as f:
        fd = f.fileno()
        if struct.unpack('=HHHH', fcntl.ioctl(fd, 0x80084502, bytes(8)))[0] != 0x11:
            raise RuntimeError('not i8042')
        mask(fd, EV_KEY, 96, KEY_PROG3)
        mask(fd, 0, 8, EV_KEY)
        fcntl.ioctl(fd, 0x400445a0, struct.pack('=i', 1))  # EVIOCSCLOCKID: monotonic
        def action():
            msg = toggle(SYS) if sys.argv[1] == '--switch' else 'detected, no change'
            print('Fn+F11:', msg, flush=True)
        events(fd, action)


if __name__ == '__main__':
    try:
        main()
    except (OSError, RuntimeError) as err:
        raise SystemExit(str(err))
