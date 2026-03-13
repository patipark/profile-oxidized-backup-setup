#!/usr/bin/env python3
import sys, time, logging, subprocess, paramiko
from pathlib import Path
from datetime import datetime

DEVICE = {
    "name":     "ER7206",
    "host":     "YOUR_ER7206_IP",
    "username": "YOUR_SWITCH_USERNAME",
    "password": "YOUR_SWITCH_PASSWORD",
}

GIT_REPO = "/opt/oxidized/data/configs.git"
LOG_FILE = "/opt/oxidized/data/logs/er7206-backup.log"

COMMANDS = [
    "show system-info",
    "show interface switchport 1",
    "show interface switchport 2",
    "show interface switchport 3",
    "show interface switchport 4",
    "show interface switchport 5",
    "show interface switchport 6",
    "show ip route static",
    "show nat virtual-server",
    "show nat one-to-one",
    "show nat alg",
    "show ikev1 policy",
    "show ikev2 policy",
    "show transform-set",
    "show crypto map",
    "show snmp-server",
    "show ssh configuration",
]

Path(LOG_FILE).parent.mkdir(parents=True, exist_ok=True)
logging.basicConfig(level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    handlers=[logging.FileHandler(LOG_FILE), logging.StreamHandler(sys.stdout)])
log = logging.getLogger(__name__)

def ssh_run_commands(device):
    t = paramiko.Transport((device["host"], 22))
    t.get_security_options().key_types      = ['ssh-rsa']
    t.get_security_options().kex = ['curve25519-sha256@libssh.org','diffie-hellman-group14-sha1']
    t.get_security_options().ciphers = ['aes128-ctr','aes256-ctr']
    t.connect(username=device["username"], password=device["password"])

    ch = t.open_session()
    ch.get_pty()
    ch.invoke_shell()
    time.sleep(1.5)

    def recv_until_prompt(prompt="#", timeout=10):
        buf = ""
        deadline = time.time() + timeout
        while time.time() < deadline:
            if ch.recv_ready():
                buf += ch.recv(4096).decode("utf-8", errors="replace")
                if prompt in buf:
                    break
            time.sleep(0.2)
        return buf

    # drain initial
    recv_until_prompt(">", 5)

    # enable
    ch.send("enable\r\n")
    recv_until_prompt("#", 5)

    output = []
    output.append(f"! ER7206 Config Backup")
    output.append(f"! Backup Time: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    output.append(f"! Device: {device['host']}")
    output.append("")

    for cmd in COMMANDS:
        ch.send(f"{cmd}\r\n")
        resp = recv_until_prompt("#", 10)
        # strip echo และ prompt
        lines = resp.replace('\r','').split('\n')
        lines = [l for l in lines if l.strip() and l.strip() != '#' and cmd not in l]
        output.append(f"! === {cmd} ===")
        output.extend(lines)
        output.append("")

    ch.send("exit\r\n")
    t.close()
    return "\n".join(output)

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

try:
    log.info(f"Starting backup: {DEVICE['name']} ({DEVICE['host']})")
    content = ssh_run_commands(DEVICE)
    ok = git_commit(DEVICE["name"], content)
    log.info(f"  {'✅ SUCCESS' if ok else '❌ FAILED'}: {DEVICE['name']}")
    sys.exit(0 if ok else 1)
except Exception as e:
    log.error(f"Backup failed: {e}")
    sys.exit(1)
