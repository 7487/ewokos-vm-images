#!/usr/bin/env python3
"""Boot one release image, log in over serial, and capture the desktop when present."""

import argparse
import json
import os
from pathlib import Path
import re
import selectors
import socket
import subprocess
import tempfile
import time


def send_line(proc, text):
    for byte in text.encode("ascii") + b"\r":
        proc.stdin.write(bytes([byte]))
        proc.stdin.flush()
        time.sleep(0.06)


def expect(selector, proc, log, pending, pattern, timeout):
    deadline = time.monotonic() + timeout
    while True:
        match = re.search(pattern, pending)
        if match:
            del pending[:match.end()]
            return
        remaining = deadline - time.monotonic()
        if remaining <= 0 or not selector.select(remaining):
            raise RuntimeError(f"串口等待超时 {pattern!r}，请检查 {log.name}")
        data = os.read(proc.stdout.fileno(), 65536)
        if not data:
            raise RuntimeError(f"QEMU 已退出，请检查 {log.name}")
        log.write(data)
        log.flush()
        pending.extend(data)


def qmp(stream, command, arguments=None):
    request = {"execute": command}
    if arguments:
        request["arguments"] = arguments
    stream.write(json.dumps(request).encode() + b"\n")
    while True:
        response = json.loads(stream.readline())
        if "error" in response:
            raise RuntimeError(response["error"])
        if "return" in response:
            return response["return"]


def desktop_check(qmp_path, output):
    with socket.socket(socket.AF_UNIX) as control:
        control.settimeout(12)
        control.connect(str(qmp_path))
        with control.makefile("rwb", buffering=0) as stream:
            json.loads(stream.readline())
            qmp(stream, "qmp_capabilities")
            vnc = qmp(stream, "query-vnc")
            assert (vnc["host"], vnc["service"]) == ("127.0.0.1", "5901"), vnc
            with socket.create_connection(("127.0.0.1", 5901), timeout=5) as client:
                with client.makefile("rb") as rfb:
                    assert rfb.readline(20).startswith(b"RFB 003.")
            ppm = qmp_path.parent / "screen.ppm"
            for _ in range(70):
                qmp(stream, "screendump", {"filename": str(ppm)})
                with ppm.open("rb") as f:
                    magic, size, level = (f.readline().strip() for _ in range(3))
                    pixels = f.read()
                if (magic, size, level) == (b"P6", b"1280 720", b"255"):
                    # Match the three distinct icon backgrounds of the release's dock.
                    # A 1280x720 splash frame also passes a resolution-only test.
                    icons = [(384, bytes.fromhex("ad7836")), (512, bytes.fromhex("407885")),
                             (640, bytes.fromhex("324c63"))]
                    def icon_visible(x, color):
                        matches = 0
                        for y in range(614, 655, 4):
                            for col in range(x-22, x+22, 4):
                                offset = 3 * (1280*y + col)
                                matches += pixels[offset:offset+3] == color
                        return matches >= 55
                    if all(icon_visible(x, color) for x, color in icons):
                        qmp(stream, "screendump", {"filename": str(output / "desktop.png"), "format": "png"})
                        print("VNC 回环握手通过，1280×720 桌面上已绘制 xfinder、xapps 和 xterm 图标。")
                        return
                time.sleep(2)
            raise RuntimeError("未观测到 1280×720 彩色桌面")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("target", choices=("arm64-desktop", "arm64-console", "x86_64-pc"))
    p.add_argument("--image-dir", type=Path, default=Path("."))
    p.add_argument("--output", type=Path, required=True)
    args = p.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    target = args.target
    launcher = Path(__file__).resolve().with_name("run.sh")
    with tempfile.TemporaryDirectory(prefix="ewok-qmp-") as temp, (output / "serial.log").open("wb") as log:
        sock = Path(temp) / "qmp.sock"
        proc = subprocess.Popen(
            [launcher, target, args.image_dir.resolve()],
            env={**os.environ, "EWOK_SMOKE_QMP": str(sock)},
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, bufsize=0,
        )
        try:
            with selectors.DefaultSelector() as selector:
                selector.register(proc.stdout, selectors.EVENT_READ)
                pending = bytearray()
                def wait(pattern, timeout=45):
                    expect(selector, proc, log, pending, pattern, timeout)
                wait(rb"login: ", 240)
                send_line(proc, "root")
                wait(rb"password: ")
                send_line(proc, "root")
                wait(rb"/home/root#")
                send_line(proc, "uname -a")
                arch = b"x86" if target == "x86_64-pc" else b"virt"
                wait(rb"Ewok micro-kernel OS, " + arch + rb", V [0-9.]+")
                wait(rb"/home/root#")
                send_line(proc, "ls /")
                wait(rb"drivers\b")
                wait(rb"sbin\b")
                wait(rb"/home/root#")
            if target == "arm64-desktop":
                desktop_check(sock, output)
            print(f"{target} 已登录并验证 uname -a 和 ls /，串口日志 {log.name}")
        finally:
            proc.terminate()
            try:
                proc.wait(timeout=5)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait()


if __name__ == "__main__":
    main()
