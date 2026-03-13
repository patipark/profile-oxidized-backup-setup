#!/usr/bin/env python3
import sys, time, logging, subprocess, threading, paramiko
from pathlib import Path
from datetime import datetime

NMS_IP   = "YOUR_NMS_SERVER_IP"
TFTP_DIR = Path("/srv/tftp")
GIT_REPO = "/opt/oxidized/data/configs.git"
LOG_FILE = "/opt/oxidized/data/logs/smc-backup.log"

SMC_DEVICES = [{
    "name":     "SMC-GS10P",
    "host":     "YOUR_SMC_IP",
    "username": "YOUR_SWITCH_USERNAME",
    "password": "YOUR_SWITCH_PASSWORD",
}]

Path(LOG_FILE).parent.mkdir(parents=True, exist_ok=True)
logging.basicConfig(level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    handlers=[logging.FileHandler(LOG_FILE), logging.StreamHandler(sys.stdout)])
log = logging.getLogger(__name__)

def watch_tftp(filename, result, timeout=60):
    """Watch /srv/tftp/ for file in background thread"""
    target   = TFTP_DIR / filename
    deadline = time.time() + timeout
    while time.time() < deadline:
        if target.exists() and target.stat().st_size > 0:
            log.info(f"File received: {target} ({target.stat().st_size:,} bytes)")
            result["path"] = target
            return
        time.sleep(1)
    log.error(f"Timeout waiting for {filename}")

def ssh_trigger(device, filename):
    try:
        t = paramiko.Transport((device["host"], 22))
        t.connect(username=device["username"], password=device["password"])
        ch = t.open_session()
        ch.get_pty()
        ch.invoke_shell()
        time.sleep(1.5)

        # drain prompt
        while ch.recv_ready():
            ch.recv(4096)

        cmd = f"Config Save {NMS_IP} {filename}\r\n"
        log.info(f"Sending: {cmd.strip()}")
        ch.send(cmd)

        # รอ SMC ส่งไฟล์เสร็จ (อย่า disconnect เร็วเกินไป)
        time.sleep(40)
        ch.send("Logout\n")
        t.close()
    except Exception as e:
        log.error(f"SSH error: {e}")

def git_commit(name, content):
    try:
        fp = Path(GIT_REPO) / name
        fp.write_text(content, encoding="utf-8")
        ts  = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        msg = f"backup {name} {ts}"
        subprocess.run(["git","-C",GIT_REPO,"add",name], check=True)
        r = subprocess.run(["git","-C",GIT_REPO,"diff","--cached","--quiet"], capture_output=True)
        if r.returncode != 0:
            subprocess.run(["git","-C",GIT_REPO,"commit","-m",msg], check=True)
            subprocess.run(["git","-C",GIT_REPO,"push","origin","main"], capture_output=True)
            log.info(f"Git committed & pushed: {msg}")
        else:
            log.info("No changes")
        return True
    except Exception as e:
        log.error(f"Git error: {e}")
        return False

def backup_device(device):
    name     = device["name"]
    ts       = datetime.now().strftime("%Y%m%d_%H%M%S")
    filename = f"{name}_{ts}.cfg"
    result   = {}

    # เริ่ม watch thread ก่อน SSH
    watcher = threading.Thread(target=watch_tftp, args=(filename, result, 60))
    watcher.daemon = True
    watcher.start()

    time.sleep(0.3)  # รอ watcher พร้อม

    # SSH trigger (blocking ~40s)
    ssh_trigger(device, filename)

    # รอ watcher เสร็จ (เผื่อไฟล์ยังไม่มา)
    watcher.join(timeout=65)

    if "path" not in result:
        return False

    content = result["path"].read_text(encoding="utf-8", errors="replace")
    try:
        result["path"].unlink()
    except Exception:
        pass

    return git_commit(name, content)

for device in SMC_DEVICES:
    ok = backup_device(device)
    log.info(f"  {'✅ SUCCESS' if ok else '❌ FAILED'}: {device['name']}")
sys.exit(0)
