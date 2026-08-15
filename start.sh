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
