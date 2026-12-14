"""Start the engine without a server and verify loopback IPC + clean shutdown."""
import json
from pathlib import Path
import secrets
import socket
import subprocess
import time

root = Path(__file__).resolve().parent
key = secrets.token_hex(16)
with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
    sock.bind(("127.0.0.1", 0))
    sock.settimeout(8)
    proc = subprocess.Popen(["bash", str(root / "run.sh"), str(sock.getsockname()[1]), key, "offline"])
    try:
        for i in range(10):
            data, addr = sock.recvfrom(64000)
            frame = json.loads(data)
            assert frame.pop("key") == key and addr[0] == "127.0.0.1"
            assert frame["impacts"] == [] and frame["placement"] == [] and frame["buildings"] == [] and frame["portals"] == [] and frame["turrets"] == [] and frame["pickups"] == []
            assert frame["grenades"] == [] and frame["blasts"] == []
            assert frame["weapon_state"] == 0 and frame["fov"] == 90
            assert frame["state"] == 0 and not frame["active"]
            action = 9 if i == 9 else 0
            sock.sendto(f"{key} 0 0 0 0 {action}".encode(), addr)
        assert proc.wait(timeout=5) == 0
        print("Offline engine IPC passed", frame)
    finally:
        if proc.poll() is None:
            proc.kill()
            proc.wait()
