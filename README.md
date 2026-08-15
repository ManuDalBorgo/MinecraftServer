# ⛏️ Minecraft Cross-Play Server — Quick Reference

> Java Edition + Bedrock Edition on the same server, running on your Mac.

---

## 🚀 Start the Server

Open **Terminal** and run:

```bash
cd ~/Desktop/MinecraftServer && ./start.sh
```

To **stop** the server, type `stop` in the Terminal window and press Enter.

---

## 🎮 How to Connect

> ⚠️ Both players must be on the **same Wi-Fi network**.

| Player | Edition | How to Connect |
|--------|---------|----------------|
| **You** | ☕ Java | Multiplayer → Add Server → `192.168.1.135:25565` |
| **Your son** | 🎮 Bedrock | Play → Servers → Add Server → Address: `192.168.1.135` Port: `19132` |

> ✅ The IP `192.168.1.135` is set as a **static IP** on this Mac, so it won't change.

---

## 🔧 Useful Server Commands

Type these in the Terminal while the server is running:

| Command | What it does |
|---------|-------------|
| `stop` | Safely shuts down the server |
| `op YourName` | Makes a player an operator (admin) |
| `deop YourName` | Removes operator status |
| `gamemode creative YourName` | Switches to creative mode |
| `gamemode survival YourName` | Switches back to survival |
| `difficulty peaceful` | No monsters |
| `difficulty easy` | Easy monsters |
| `difficulty normal` | Normal difficulty |
| `time set day` | Sets time to daytime |
| `weather clear` | Clears rain/storms |
| `whitelist on` | Enables whitelist (only approved players) |
| `whitelist add PlayerName` | Adds player to whitelist |
| `tp YourName PlayerName` | Teleport to another player |
| `give YourName diamond 64` | Give yourself 64 diamonds |

---

## 📝 Good to Know

- **Bedrock player names** appear with a `.` prefix (e.g. `.SonName`). This is normal — it's how Floodgate distinguishes Bedrock players from Java players.

- **Your Mac must stay on and awake** while playing. Go to System Settings → Energy Saver and disable sleep.

- **Server RAM:** The server uses 2GB by default. If it's laggy, edit `start.sh` and change `-Xmx2G` to `-Xmx4G`.

---

## 📁 What's in This Folder

```
MinecraftServer/
├── README.md              ← This file
├── start.sh               ← Start server (run each time)
├── setup_server.sh        ← Initial setup (already done)
├── paper.jar              ← Paper server (Minecraft 26.2)
├── eula.txt               ← Minecraft EULA acceptance
├── server.properties      ← Server settings (port, difficulty, etc.)
├── plugins/
│   ├── Geyser-Spigot.jar  ← Translates Bedrock ↔ Java
│   ├── Floodgate-Spigot.jar ← Lets Bedrock join without Java account
│   ├── Geyser-Spigot/
│   │   └── config.yml     ← Geyser settings (port 19132, auth: floodgate)
│   └── floodgate/
│       └── config.yml     ← Floodgate settings
└── world/                 ← Your Minecraft world save data
```

---

## 🔄 How It Works

```
  ☕ You (Java Edition)
       │
       │  Port 25565 (TCP)
       ▼
  ┌─────────────────────┐
  │   Paper Server      │ ◄── Runs the Minecraft world
  │   (your Mac)        │
  └─────────┬───────────┘
            ▲
            │  Geyser translates
            │  Bedrock ↔ Java protocol
            │
       │  Port 19132 (UDP)
       │
  🎮 Your Son (Bedrock Edition)
```

| Component | Purpose |
|-----------|---------|
| **PaperMC** | Optimized Minecraft Java server |
| **Geyser** | Real-time protocol translator (Bedrock ↔ Java) |
| **Floodgate** | Lets Bedrock players join without a Java account |

---

## 🛠️ Troubleshooting

### "Can't connect" from Bedrock
- Make sure the server is fully loaded (shows "Done" in Terminal)
- Check Mac firewall: System Settings → Network → Firewall → allow Java
- Verify you're using the correct local IP (shown when `start.sh` runs)

### "Connection refused" from Java
- Make sure the server has fully started
- If connecting from the same Mac, try `localhost` instead of the IP

### Server crashes or won't start
- Make sure no other server is already running: `pkill -f paper.jar`
- Check you have enough free RAM (at least 3GB free)
- Check the `logs/latest.log` file for error details

### Need to update
- Delete `paper.jar` and the `plugins/*.jar` files, then re-run `./setup_server.sh`

---

## ⚙️ Technical Details

| Setting | Value |
|---------|-------|
| Server Software | PaperMC 26.2 |
| Java Version | OpenJDK 25 (Homebrew) |
| Java Port | 25565 (TCP) |
| Bedrock Port | 19132 (UDP) |
| Auth Type | Floodgate (Bedrock doesn't need Java account) |
| RAM Allocated | 2GB (-Xmx2G) |
| Local IP | 192.168.1.157 (may change) |
