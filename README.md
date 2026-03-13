# Oxidized Network Config Backup
YOUR_COMPANY_NAME — NMS Server YOUR_NMS_SERVER_IP

---

## สิ่งที่ระบบนี้ทำ

```
LibreNMS API ──▶ Oxidized ──SSH──▶ Switch/Router
										│
										├── Local Git (/opt/oxidized/data/configs.git)
										├── GitHub (YOUR_GITHUB_ORG/YOUR_GITHUB_REPO) [Private]
										└── Telegram (แจ้งเมื่อ backup ล้มเหลว / config เปลี่ยน)
```

---

## ขั้นตอนติดตั้ง

### Step 0 — เตรียม environment และเปิด pre-push guardrail
```bash
# 1) สร้างไฟล์ค่าจริงจาก template
cp .env.example .env

# 2) เปิดใช้งาน pre-push hook (กัน push ไฟล์ที่เผลอใส่ secret)
bash scripts/install-git-hooks.sh

# 3) รันทดสอบ checker ได้ด้วยตัวเอง
bash scripts/check-prepush.sh
```

```powershell
# 1) สร้างไฟล์ค่าจริงจาก template
Copy-Item .env.example .env

# 2) เปิดใช้งาน pre-push hook
powershell -ExecutionPolicy Bypass -File .\scripts\install-git-hooks.ps1

# 3) รันทดสอบ checker ได้ด้วยตัวเอง
powershell -ExecutionPolicy Bypass -File .\scripts\check-prepush.ps1
```

```cmd
:: 1) สร้างไฟล์ค่าจริงจาก template
copy .env.example .env

:: 2) เปิดใช้งาน pre-push hook
scripts\install-git-hooks.cmd

:: 3) รันทดสอบ checker ได้ด้วยตัวเอง
scripts\check-prepush.cmd
```

> guardrail จะตรวจ 3 อย่าง: placeholder สำคัญต้องยังอยู่ในไฟล์ template, ห้ามมี secret pattern ในไฟล์ที่ track, และห้าม track `.env`

### Step 1 — สร้าง GitHub Token ใหม่ (ถ้ายังไม่ได้ทำ)
```
GitHub → Settings → Developer settings → Personal access tokens
→ Tokens (classic) → Generate new token (classic)
Scope: ✅ repo เท่านั้น
```

### Step 2 — แก้ไข config ก่อนรัน

ก่อนรัน `setup.sh` ให้เปลี่ยนค่าตามตารางนี้ (ค้นจากไฟล์ทั้งโปรเจ็กต์แล้ว):

| หมวด | ไฟล์ | ค่าที่ต้องแก้ | ตัวอย่าง/หมายเหตุ |
|------|------|---------------|--------------------|
| Login กลาง | `oxidized-setup/oxidized/config` | `username`, `password` | บัญชี SSH ที่ใช้เข้าอุปกรณ์ส่วนใหญ่ |
| LibreNMS API | `oxidized-setup/oxidized/config` | `source.http.url` | URL API เช่น `https://nms.example.com/api/v0/oxidized` |
| LibreNMS API Token | `oxidized-setup/oxidized/config` | `headers.X-Auth-Token` | ใส่ token จริงของ LibreNMS |
| GitHub push hook | `oxidized-setup/oxidized/config` | `hooks.push_github.remote_repo` | เปลี่ยน user/repo/token ให้ตรงของจริง |
| Git setup script | `oxidized-setup/setup.sh` | `GITHUB_TOKEN` | ต้องใส่ก่อนรัน setup |
| Git user ใน repo backup | `oxidized-setup/setup.sh` | `GIT_USER`, `GIT_EMAIL` | ใช้กับ commit ใน `configs.git` |
| URL repo ปลายทาง | `oxidized-setup/setup.sh` | `GITHUB_REPO` และ `GITHUB_URL_WITH_TOKEN` | เปลี่ยน org/repo ให้ตรงของจริง |
| IP NMS สำหรับ DNS ภายใน container | `oxidized-setup/oxidized-stack.yml` | `extra_hosts` | เปลี่ยน `YOUR_NMS_DOMAIN:YOUR_NMS_SERVER_IP` ให้ตรงระบบ |
| SMC backup script | `oxidized-custom/scripts/smc_backup.py` | `NMS_IP`, `SMC_DEVICES[].host/username/password` | ใช้ตอน backup SMC ผ่าน TFTP + SSH |
| ER7206 backup script | `oxidized-custom/scripts/er7206_backup.py` | `DEVICE.host/username/password` | ใช้ตอน backup ER7206 แบบ custom |

### เช็กลิสต์ค่าที่ควรค้นหาแล้วแทนทีเดียว

ใช้คำสั่งนี้ใน root โปรเจ็กต์ เพื่อหา placeholder ทั้งหมด:

```bash
grep -R "YOUR_" -n .
```

ค่าที่มักต้องแทน:
- `YOUR_SWITCH_USERNAME`
- `YOUR_SWITCH_PASSWORD`
- `YOUR_NMS_API_TOKEN`
- `<YOUR_GITHUB_TOKEN>`

ไฟล์ template ตัวแปรทั้งหมดอยู่ที่ `.env.example`

> หมายเหตุ: ไฟล์นี้ไม่มีค่า Telegram โดยค่าเริ่มต้น หากจะใช้ Telegram hook ให้เพิ่ม config ใน `oxidized-setup/oxidized/config` เอง

### ตัวอย่างค่าแบบ Template (คัดลอกไปปรับได้เลย)

**`oxidized-setup/oxidized/config` (ตัวอย่างขั้นต่ำที่ต้องแก้):**
```yaml
username: backupbot
password: "StrongPasswordHere"

source:
	http:
		url: https://nms.example.com/api/v0/oxidized
		headers:
			X-Auth-Token: YOUR_NMS_API_TOKEN

hooks:
	push_github:
		remote_repo: https://YOUR_GITHUB_USER:<YOUR_GITHUB_TOKEN>@github.com/YOUR_GITHUB_ORG/YOUR_GITHUB_REPO.git
```

**`oxidized-setup/setup.sh` (ตัวอย่างค่าเริ่มต้น):**
```bash
GITHUB_REPO="https://github.com/org/network-configs"
GITHUB_TOKEN="YOUR_GITHUB_TOKEN"
GIT_USER="backupbot"
GIT_EMAIL="backupbot@example.com"
```

**`oxidized-setup/oxidized-stack.yml` (ตัวอย่าง internal DNS mapping):**
```yaml
extra_hosts:
	- "nms.example.com:10.10.10.10"
```

**`oxidized-custom/scripts/smc_backup.py` (ตัวอย่าง):**
```python
NMS_IP = "10.10.10.10"
SMC_DEVICES = [{
		"name": "SMC-GS10P",
		"host": "10.10.10.42",
		"username": "backupbot",
		"password": "StrongPasswordHere",
}]
```

**`oxidized-custom/scripts/er7206_backup.py` (ตัวอย่าง):**
```python
DEVICE = {
		"name": "ER7206",
		"host": "10.10.10.1",
		"username": "backupbot",
		"password": "StrongPasswordHere",
}
```

### Step 3 — รัน setup
```bash
cd oxidized-setup
sudo bash setup.sh
```

### Step 4 — เปิด SSH บน MikroTik
```
Winbox → IP → Services → SSH → Enable
หรือ Terminal:
/ip service enable ssh
/ip service set ssh port=22
```

### Step 5 — Integrate กับ LibreNMS UI
```
LibreNMS → Settings (⚙️) → External Integration → Oxidized
→ Oxidized URL: http://YOUR_OXIDIZED_HOST:8888
→ Save
```

หลังจากนั้น ในหน้า device ของ switch ใน LibreNMS จะมี tab **"Config"** แสดง config ล่าสุดและ diff

---

## Device Support

| Device | LibreNMS OS | Oxidized Model | Status |
|--------|-------------|----------------|--------|
| Cisco SG350-28 (YOUR_SG350_IP) | `ciscosb` | `ciscosb` | ✅ |
| Cisco SG300-28 (YOUR_SG300_IP) | `ciscosb` | `ciscosb` | ✅ |
| MikroTik RB1100AHx4 (YOUR_MIKROTIK_IP) | `routeros` | `routeros` | ✅ (ต้องเปิด SSH) |
| SMC GS10P (YOUR_SMC_IP) | `generic` | TBD | ⚠️ ต้องทดสอบ SSH |

**Device ที่ Oxidized ข้าม (ignore_map):**
- Linux servers (YOUR_SERVER_IP, etc.)
- Windows servers
- QNAP NAS
- Proxmox

---

## คำสั่งที่ใช้บ่อย

```bash
# ดู logs
docker service logs -f oxidized_oxidized

# Restart
docker service update --force oxidized_oxidized

# ดู backup ล่าสุด
ls /opt/oxidized/data/configs.git/

# ดู git history
cd /opt/oxidized/data/configs.git && git log --oneline -20

# Force backup device เดียว (ผ่าน API)
curl http://YOUR_OXIDIZED_HOST:8888/node/next/SW-CORE-01

# ดู device ทั้งหมดที่ Oxidized รู้จัก
curl http://YOUR_OXIDIZED_HOST:8888/nodes.json
```

---

## โครงสร้างไฟล์

```
/opt/oxidized/data/
├── config                    ← Oxidized config หลัก
└── configs.git/              ← Git repo เก็บ backup
		├── .git/
		├── README.md
		├── SW-CORE-01            ← Cisco SG350
		├── SW-CORE-02            ← Cisco SG300
		└── MikroTik-GW           ← MikroTik
```

---

## Troubleshooting

### Oxidized ไม่เห็น device จาก LibreNMS
```bash
# ทดสอบ LibreNMS API ตรงๆ
curl -H "X-Auth-Token: YOUR_NMS_API_TOKEN" \
	https://YOUR_NMS_DOMAIN/api/v0/devices | python3 -m json.tool | head -50
```

### SSH connection refused
```bash
# ทดสอบ SSH จาก NMS server
ssh YOUR_SWITCH_USERNAME@YOUR_SG350_IP
ssh YOUR_SWITCH_USERNAME@YOUR_SG300_IP
ssh YOUR_MIKROTIK_USERNAME@YOUR_MIKROTIK_IP
```

### GitHub push ล้มเหลว
```bash
cd /opt/oxidized/data/configs.git
git remote -v                          # ดู remote URL
git push origin main                   # ลอง push ด้วยตนเอง
```

### ดู config ที่ backup ได้ใน LibreNMS ไม่มี tab Config
- ตรวจสอบ Settings → External Integration → Oxidized URL ถูกต้อง
- ตรวจสอบว่า hostname ใน Oxidized ตรงกับ hostname ใน LibreNMS
