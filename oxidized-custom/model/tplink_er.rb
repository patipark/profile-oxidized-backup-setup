class TplinkEr < Oxidized::Model
  # TP-Link ER Series (ER7206) Custom Model
  # CLI ไม่มี show running-config — รวม show commands แทน

  prompt /^[#>]\s?$/

  # รอ prompt นานขึ้นเพราะ ER7206 response ช้า
  comment "! "

  # เข้า enable mode ก่อน
  expect /^>/ do |data, re|
    send "enable\n"
    data
  end

  cmd :all do |cfg|
    cfg.gsub /\r\n?/, "\n"
  end

  # ─────────────────────────────────────────────
  # รวม show commands เป็น backup
  # ─────────────────────────────────────────────

  cmd "show system-info" do |cfg|
    "=== System Info ===\n" + cfg
  end

  cmd "show interface switchport 1" do |cfg|
    "=== Interface Port 1 (SFP WAN/LAN1) ===\n" + cfg
  end

  cmd "show interface switchport 2" do |cfg|
    "=== Interface Port 2 (WAN2) ===\n" + cfg
  end

  cmd "show interface switchport 3" do |cfg|
    "=== Interface Port 3 (WAN/LAN3) ===\n" + cfg
  end

  cmd "show interface switchport 4" do |cfg|
    "=== Interface Port 4 (WAN/LAN4) ===\n" + cfg
  end

  cmd "show interface switchport 5" do |cfg|
    "=== Interface Port 5 (WAN/LAN5) ===\n" + cfg
  end

  cmd "show interface switchport 6" do |cfg|
    "=== Interface Port 6 (WAN/LAN6) ===\n" + cfg
  end

  cmd "show ip route static" do |cfg|
    "=== Static Routes ===\n" + cfg
  end

  cmd "show nat virtual-server" do |cfg|
    "=== NAT Virtual Server ===\n" + cfg
  end

  cmd "show nat one-to-one" do |cfg|
    "=== NAT One-to-One ===\n" + cfg
  end

  cmd "show nat alg" do |cfg|
    "=== NAT ALG ===\n" + cfg
  end

  cmd "show ikev1 policy" do |cfg|
    "=== IKEv1 Policy ===\n" + cfg
  end

  cmd "show ikev2 policy" do |cfg|
    "=== IKEv2 Policy ===\n" + cfg
  end

  cmd "show transform-set" do |cfg|
    "=== Transform Set ===\n" + cfg
  end

  cmd "show crypto map" do |cfg|
    "=== Crypto Map ===\n" + cfg
  end

  cmd "show snmp-server" do |cfg|
    "=== SNMP Server ===\n" + cfg
  end

  cmd "show ssh configuration" do |cfg|
    "=== SSH Configuration ===\n" + cfg
  end
end
