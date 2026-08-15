#!/bin/bash
# ============================================================
#  Minecraft Cross-Play Server Setup Script (macOS)
#  Sets up: PaperMC + Geyser + Floodgate
#  Allows Java + Bedrock players on the same server
# ============================================================

set -e

# Ensure Homebrew Java 21 is on PATH (keg-only formula)
export PATH="/opt/homebrew/opt/openjdk@25/bin:$PATH"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color
BOLD='\033[1m'

SERVER_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PLUGINS_DIR="$SERVER_DIR/plugins"
USER_AGENT="minecraft-crossplay-setup/1.0.0 (personal-use)"

echo ""
echo -e "${CYAN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║  ${BOLD}⛏️  Minecraft Cross-Play Server Setup${NC}${CYAN}                   ║${NC}"
echo -e "${CYAN}║  Paper + Geyser + Floodgate (Java ↔ Bedrock)            ║${NC}"
echo -e "${CYAN}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""

# ----------------------------------------------------------
# Step 0: Check prerequisites
# ----------------------------------------------------------
echo -e "${BLUE}[1/7]${NC} Checking prerequisites..."

# Check Java
if ! command -v java &> /dev/null; then
    echo -e "${RED}❌ Java is not installed!${NC}"
    echo -e "   Install it with: ${YELLOW}brew install openjdk@25${NC}"
    echo -e "   Or download from: https://adoptium.net"
    exit 1
fi

JAVA_VERSION=$(java -version 2>&1 | head -1 | cut -d'"' -f2 | cut -d'.' -f1)
echo -e "   ✅ Java found (version $JAVA_VERSION)"

if [ "$JAVA_VERSION" -lt 21 ] 2>/dev/null; then
    echo -e "${YELLOW}   ⚠️  Java 21+ recommended. You have Java $JAVA_VERSION.${NC}"
    echo -e "   Update with: ${YELLOW}brew install openjdk@25${NC}"
fi

# Check curl and jq
if ! command -v curl &> /dev/null; then
    echo -e "${RED}❌ curl is required but not found.${NC}"
    exit 1
fi
echo -e "   ✅ curl found"

# jq is optional - we'll use python as fallback
HAS_JQ=false
if command -v jq &> /dev/null; then
    HAS_JQ=true
    echo -e "   ✅ jq found"
else
    echo -e "   ${YELLOW}ℹ️  jq not found, using python for JSON parsing${NC}"
fi

# Helper function to parse JSON
json_extract() {
    local json="$1"
    local query="$2"
    if $HAS_JQ; then
        echo "$json" | jq -r "$query"
    else
        echo "$json" | python3 -c "import sys,json; data=json.load(sys.stdin); print(eval('data$query'))"
    fi
}

echo ""

# ----------------------------------------------------------
# Step 1: Download PaperMC
# ----------------------------------------------------------
echo -e "${BLUE}[2/7]${NC} Downloading PaperMC server..."

if [ -f "$SERVER_DIR/paper.jar" ]; then
    echo -e "   ${YELLOW}ℹ️  paper.jar already exists, skipping download.${NC}"
    echo -e "   (Delete it and re-run if you want to update)"
else
    echo -e "   Fetching latest Paper version info..."

    # Use PaperMC v3 API
    PAPER_API_RESPONSE=$(curl -s -H "User-Agent: $USER_AGENT" \
        "https://fill.papermc.io/v3/projects/paper" 2>/dev/null || echo "FAIL")

    if [ "$PAPER_API_RESPONSE" = "FAIL" ] || [ -z "$PAPER_API_RESPONSE" ]; then
        echo -e "${RED}❌ Could not reach PaperMC API.${NC}"
        echo -e "   Please download paper.jar manually from: ${CYAN}https://papermc.io/downloads${NC}"
        echo -e "   Place it in: $SERVER_DIR/paper.jar"
        exit 1
    fi

    # Get the latest stable version (prefer 1.21.x stable releases, skip pre/rc)
    LATEST_VERSION=$(echo "$PAPER_API_RESPONSE" | python3 -c "
import sys, json
data = json.load(sys.stdin)
versions = data.get('versions', {})
# Look through version groups for stable releases
best = None
for group_key, sub_versions in versions.items():
    for v in sub_versions:
        # Skip pre-releases and release candidates
        if '-pre' in v or '-rc' in v:
            continue
        best = v
        break
    if best:
        break
if best:
    print(best)
else:
    # Fallback: first value of first key
    for key in versions:
        print(versions[key][0])
        break
")
    echo -e "   Latest Paper version: ${GREEN}$LATEST_VERSION${NC}"

    # Get builds for this version (v3 returns a list)
    BUILDS_RESPONSE=$(curl -s -H "User-Agent: $USER_AGENT" \
        "https://fill.papermc.io/v3/projects/paper/versions/$LATEST_VERSION/builds" 2>/dev/null || echo "FAIL")

    DOWNLOAD_URL=$(echo "$BUILDS_RESPONSE" | python3 -c "
import sys, json
data = json.load(sys.stdin)
# v3 API returns a list of builds directly
if isinstance(data, list) and len(data) > 0:
    last_build = data[-1]
    dl = last_build.get('downloads', {}).get('server:default', {}).get('url', '')
    print(dl)
elif isinstance(data, dict):
    builds = data.get('builds', [])
    if builds:
        last_build = builds[-1]
        dl = last_build.get('downloads', {}).get('server:default', {}).get('url', '')
        if not dl:
            dl = last_build.get('downloads', {}).get('application', {}).get('url', '')
        print(dl)
" 2>/dev/null || echo "")

    if [ -z "$DOWNLOAD_URL" ]; then
        echo -e "${RED}❌ Could not determine download URL.${NC}"
        echo -e "   Please download paper.jar manually from: ${CYAN}https://papermc.io/downloads${NC}"
        echo -e "   Place it in: $SERVER_DIR/paper.jar"
        exit 1
    fi

    echo -e "   Downloading Paper $LATEST_VERSION..."
    curl -L -H "User-Agent: $USER_AGENT" -o "$SERVER_DIR/paper.jar" "$DOWNLOAD_URL" 2>/dev/null

    if [ -f "$SERVER_DIR/paper.jar" ]; then
        FILE_SIZE=$(ls -lh "$SERVER_DIR/paper.jar" | awk '{print $5}')
        echo -e "   ${GREEN}✅ Downloaded paper.jar ($FILE_SIZE)${NC}"
    else
        echo -e "${RED}❌ Download failed.${NC}"
        echo -e "   Please download manually from: ${CYAN}https://papermc.io/downloads${NC}"
        exit 1
    fi
fi

echo ""

# ----------------------------------------------------------
# Step 2: Accept EULA
# ----------------------------------------------------------
echo -e "${BLUE}[3/7]${NC} Setting up EULA..."

echo "eula=true" > "$SERVER_DIR/eula.txt"
echo -e "   ${GREEN}✅ EULA accepted (eula.txt created)${NC}"

echo ""

# ----------------------------------------------------------
# Step 3: First run to generate configs
# ----------------------------------------------------------
echo -e "${BLUE}[4/7]${NC} Running server for initial setup (this may take a minute)..."

if [ -f "$SERVER_DIR/server.properties" ]; then
    echo -e "   ${YELLOW}ℹ️  Server configs already exist, skipping first run.${NC}"
else
    cd "$SERVER_DIR"
    SETUP_LOG="$SERVER_DIR/.setup_run.log"
    > "$SETUP_LOG"

    # Start server in background
    java -Xmx2G -Xms1G -jar paper.jar --nogui > "$SETUP_LOG" 2>&1 &
    SERVER_PID=$!

    # Wait for "Done" message or timeout after 120 seconds
    ELAPSED=0
    while [ $ELAPSED -lt 120 ]; do
        if grep -q "Done" "$SETUP_LOG" 2>/dev/null; then
            echo -e "   ${GREEN}Server loaded successfully${NC}"
            break
        fi
        sleep 2
        ELAPSED=$((ELAPSED + 2))
        # Show last new line for progress
        LAST_LINE=$(tail -1 "$SETUP_LOG" 2>/dev/null)
        if [ -n "$LAST_LINE" ]; then
            echo -e "   ${CYAN}|${NC} $LAST_LINE"
        fi
    done

    # Stop the server
    kill $SERVER_PID 2>/dev/null || true
    wait $SERVER_PID 2>/dev/null || true
    sleep 2
    rm -f "$SETUP_LOG"

    echo -e "   ${GREEN}✅ Initial server setup complete${NC}"
fi

echo ""

# ----------------------------------------------------------
# Step 4: Create plugins directory and download plugins
# ----------------------------------------------------------
echo -e "${BLUE}[5/7]${NC} Downloading cross-play plugins..."

mkdir -p "$PLUGINS_DIR"

# Download Geyser
if [ -f "$PLUGINS_DIR/Geyser-Spigot.jar" ]; then
    echo -e "   ${YELLOW}ℹ️  Geyser-Spigot.jar already exists, skipping.${NC}"
else
    echo -e "   Downloading Geyser-Spigot..."
    curl -L -o "$PLUGINS_DIR/Geyser-Spigot.jar" \
        "https://download.geysermc.org/v2/projects/geyser/versions/latest/builds/latest/downloads/spigot" 2>/dev/null

    if [ -f "$PLUGINS_DIR/Geyser-Spigot.jar" ]; then
        FILE_SIZE=$(ls -lh "$PLUGINS_DIR/Geyser-Spigot.jar" | awk '{print $5}')
        echo -e "   ${GREEN}✅ Downloaded Geyser-Spigot.jar ($FILE_SIZE)${NC}"
    else
        echo -e "   ${RED}❌ Geyser download failed. Download manually from: https://geysermc.org/download${NC}"
    fi
fi

# Download Floodgate
if [ -f "$PLUGINS_DIR/Floodgate-Spigot.jar" ]; then
    echo -e "   ${YELLOW}ℹ️  Floodgate-Spigot.jar already exists, skipping.${NC}"
else
    echo -e "   Downloading Floodgate-Spigot..."
    curl -L -o "$PLUGINS_DIR/Floodgate-Spigot.jar" \
        "https://download.geysermc.org/v2/projects/floodgate/versions/latest/builds/latest/downloads/spigot" 2>/dev/null

    if [ -f "$PLUGINS_DIR/Floodgate-Spigot.jar" ]; then
        FILE_SIZE=$(ls -lh "$PLUGINS_DIR/Floodgate-Spigot.jar" | awk '{print $5}')
        echo -e "   ${GREEN}✅ Downloaded Floodgate-Spigot.jar ($FILE_SIZE)${NC}"
    else
        echo -e "   ${RED}❌ Floodgate download failed. Download manually from: https://geysermc.org/download${NC}"
    fi
fi

echo ""

# ----------------------------------------------------------
# Step 5: Second run to generate plugin configs
# ----------------------------------------------------------
echo -e "${BLUE}[6/7]${NC} Generating plugin configurations..."

GEYSER_CONFIG="$PLUGINS_DIR/Geyser-Spigot/config.yml"

if [ -f "$GEYSER_CONFIG" ]; then
    echo -e "   ${YELLOW}ℹ️  Plugin configs already exist, skipping.${NC}"
else
    cd "$SERVER_DIR"
    SETUP_LOG="$SERVER_DIR/.setup_run2.log"
    > "$SETUP_LOG"

    # Start server to generate plugin configs
    java -Xmx2G -Xms1G -jar paper.jar --nogui > "$SETUP_LOG" 2>&1 &
    SERVER_PID=$!

    ELAPSED=0
    while [ $ELAPSED -lt 120 ]; do
        if grep -q "Done" "$SETUP_LOG" 2>/dev/null; then
            echo -e "   ${GREEN}Server loaded with plugins${NC}"
            break
        fi
        sleep 2
        ELAPSED=$((ELAPSED + 2))
        LAST_LINE=$(tail -1 "$SETUP_LOG" 2>/dev/null)
        if [ -n "$LAST_LINE" ]; then
            echo -e "   ${CYAN}|${NC} $LAST_LINE"
        fi
    done

    # Stop the server
    kill $SERVER_PID 2>/dev/null || true
    wait $SERVER_PID 2>/dev/null || true
    sleep 2
    rm -f "$SETUP_LOG"

    echo -e "   ${GREEN}✅ Plugin configurations generated${NC}"
fi

echo ""

# ----------------------------------------------------------
# Step 6: Configure Geyser for Floodgate auth
# ----------------------------------------------------------
echo -e "${BLUE}[7/7]${NC} Configuring Geyser for Bedrock cross-play..."

if [ -f "$GEYSER_CONFIG" ]; then
    # Change auth-type from online to floodgate
    if grep -q "auth-type: online" "$GEYSER_CONFIG"; then
        sed -i '' 's/auth-type: online/auth-type: floodgate/' "$GEYSER_CONFIG"
        echo -e "   ${GREEN}✅ Set auth-type to 'floodgate'${NC}"
    elif grep -q "auth-type: floodgate" "$GEYSER_CONFIG"; then
        echo -e "   ${GREEN}✅ auth-type already set to 'floodgate'${NC}"
    else
        echo -e "   ${YELLOW}⚠️  Could not find auth-type in config. You may need to edit manually.${NC}"
        echo -e "   File: $GEYSER_CONFIG"
    fi

    # Verify Bedrock port
    if grep -q "port: 19132" "$GEYSER_CONFIG"; then
        echo -e "   ${GREEN}✅ Bedrock port confirmed: 19132${NC}"
    fi
else
    echo -e "   ${RED}❌ Geyser config not found. Run the server once with plugins to generate it.${NC}"
fi

echo ""

# ----------------------------------------------------------
# Step 7: Configure server.properties for better experience
# ----------------------------------------------------------
PROPERTIES="$SERVER_DIR/server.properties"
if [ -f "$PROPERTIES" ]; then
    # Set online-mode to true (Java auth stays on, Floodgate handles Bedrock)
    if grep -q "online-mode=true" "$PROPERTIES"; then
        echo -e "   ${GREEN}✅ online-mode=true (Java accounts verified)${NC}"
    fi

    # Set a nice MOTD
    sed -i '' 's/motd=.*/motd=\\u00a7b\\u00a7l⛏ Family Minecraft Server \\u00a7r\\u00a77- Java \\u0026 Bedrock/' "$PROPERTIES" 2>/dev/null || true
fi

# ----------------------------------------------------------
# Create the start script
# ----------------------------------------------------------
cat > "$SERVER_DIR/start.sh" << 'STARTSCRIPT'
#!/bin/bash
# ============================================================
#  Start Minecraft Server
#  Use: ./start.sh
#  Stop: Type "stop" in the console and press Enter
# ============================================================

GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Ensure Homebrew Java 21 is on PATH
export PATH="/opt/homebrew/opt/openjdk@25/bin:$PATH"

SERVER_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SERVER_DIR"

# Get local IP for LAN play
LOCAL_IP=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || echo "unknown")

echo ""
echo -e "${CYAN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║  ${GREEN}⛏️  Starting Minecraft Cross-Play Server${NC}${CYAN}               ║${NC}"
echo -e "${CYAN}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "  ${GREEN}How to connect (same Wi-Fi):${NC}"
echo -e "  ─────────────────────────────────────────────────"
echo -e "  ${CYAN}Java Edition:${NC}    Add Server → ${YELLOW}${LOCAL_IP}:25565${NC}"
echo -e "  ${CYAN}Bedrock Edition:${NC} Add Server → ${YELLOW}${LOCAL_IP}${NC} Port: ${YELLOW}19132${NC}"
echo -e "  ─────────────────────────────────────────────────"
echo ""
echo -e "  ${GREEN}To stop the server:${NC} type ${YELLOW}stop${NC} and press Enter"
echo ""

# Allocate 2GB RAM (adjust -Xmx4G for more if needed)
java -Xmx2G -Xms1G -jar paper.jar --nogui
STARTSCRIPT

chmod +x "$SERVER_DIR/start.sh"
chmod +x "$SERVER_DIR/setup_server.sh"

# ----------------------------------------------------------
# Done!
# ----------------------------------------------------------
echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  ${BOLD}✅  Setup Complete!${NC}${GREEN}                                      ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""

LOCAL_IP=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || echo "unknown")

echo -e "  ${BOLD}To start the server:${NC}"
echo -e "  ${YELLOW}cd ~/Desktop/MinecraftServer && ./start.sh${NC}"
echo ""
echo -e "  ${BOLD}How to connect (same Wi-Fi):${NC}"
echo -e "  ─────────────────────────────────────────────────"
echo -e "  ${CYAN}Your local IP:${NC}       ${GREEN}${LOCAL_IP}${NC}"
echo -e ""
echo -e "  ${CYAN}☕ Java Edition:${NC}     Add Server → ${YELLOW}${LOCAL_IP}:25565${NC}"
echo -e "  ${CYAN}🎮 Bedrock Edition:${NC}  Add Server → ${YELLOW}${LOCAL_IP}${NC} Port: ${YELLOW}19132${NC}"
echo -e "  ─────────────────────────────────────────────────"
echo ""
echo -e "  ${BOLD}Bedrock players:${NC} Their username will show as ${CYAN}.PlayerName${NC}"
echo -e "  (the dot prefix is added by Floodgate)"
echo ""
echo -e "  ${BOLD}Server files:${NC} $SERVER_DIR"
echo -e "  ${BOLD}To stop:${NC} Type ${YELLOW}stop${NC} in the server console"
echo ""
