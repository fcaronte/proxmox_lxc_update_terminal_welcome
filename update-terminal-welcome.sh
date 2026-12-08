#!/bin/bash

# ======================================================================
# SCRIPT: update-terminal-welcome.sh
# Descrizione: Configura un banner MOTD DINAMICO (Live) negli LXC.
# Versione: 3.4.0 (banner eseguito una sola volta, porte lette dalle
#                  variabili d'ambiente dei container, esito reale per LXC)
# Autore: Proxmox LXC Docker Updater Mod
#
# Utilizzo:
#   update-terminal-welcome.sh              menu interattivo
#   update-terminal-welcome.sh all          tutti gli LXC accesi
#   update-terminal-welcome.sh 101 102      solo gli LXC indicati
# ======================================================================

SCRIPT_VERSION="3.4.0"
NODE_NAME=$(hostname)

C_RED='\033[0;31m'
C_GREEN='\033[0;32m'
C_YELLOW='\033[1;33m'
C_CYAN='\033[0;36m'
C_DEFAULT='\033[0m'

# ======================================================================
# SCELTA DEGLI LXC
# ======================================================================
if [ $# -gt 0 ]; then
    if [ "$1" = "all" ]; then
        TARGET_IDS=$(pct list | awk 'NR>1 && $2 == "running" {print $1}')
    else
        TARGET_IDS="$*"
    fi
else
    if ! command -v whiptail &> /dev/null; then echo "Errore: whiptail non trovato."; exit 1; fi

    TERM_WIDTH=$(tput cols 2>/dev/null || echo 80)
    TERM_HEIGHT=$(tput lines 2>/dev/null || echo 24)
    IFACE_WIDTH=$(( TERM_WIDTH * 80 / 100 ))
    IFACE_HEIGHT=$(( TERM_HEIGHT * 80 / 100 ))
    [ $IFACE_WIDTH -gt 75 ] && IFACE_WIDTH=75
    [ $IFACE_WIDTH -lt 50 ] && IFACE_WIDTH=50
    [ $IFACE_HEIGHT -gt 25 ] && IFACE_HEIGHT=25
    [ $IFACE_HEIGHT -lt 12 ] && IFACE_HEIGHT=12
    LIST_HEIGHT=$(( IFACE_HEIGHT - 7 ))

    MENU_ITEMS="ALL [Tutti_i_Container_attivi] off $(pct list | awk 'NR>1 {print $1 " [LXC_" $3 "] off"}')"
    CHOICES=$(whiptail --title "System & Service Inspector (LIVE) v$SCRIPT_VERSION - $NODE_NAME" \
        --checklist "Seleziona i container da rendere dinamici:" \
        $IFACE_HEIGHT $IFACE_WIDTH $LIST_HEIGHT $MENU_ITEMS 3>&1 1>&2 2>&3)
    [ $? -ne 0 ] && exit 0
    CHOICES=$(echo "$CHOICES" | tr -d '"')
    [ -z "$CHOICES" ] && exit 0

    if [[ " $CHOICES " == *" ALL "* ]]; then
        TARGET_IDS=$(pct list | awk 'NR>1 && $2 == "running" {print $1}')
    else
        TARGET_IDS=$CHOICES
    fi
fi

# ======================================================================
# BANNER (eseguito dentro l'LXC come /usr/local/bin/lxc-banner)
# ======================================================================
BANNER=$(mktemp)
cat << 'EOF' > "$BANNER"
#!/bin/bash
clear

# 1. Risorse dell'LXC
OS_V=$(cat /etc/debian_version 2>/dev/null || echo "N/A")
IP_V=$(hostname -I | awk '{print $1}' | tr -d '[:space:]')
HN_V=$(hostname)

# FileBrowser: porta dal processo, poi dalle porte in ascolto, altrimenti 8080
FB_V="❌ No"
if [ -f "/usr/local/bin/filebrowser" ] || command -v filebrowser &>/dev/null; then
    FB_PORT=$(pgrep -a filebrowser 2>/dev/null | grep -oP '(-p|--port)[ =]\K[0-9]+' | head -n1)
    if [ -z "$FB_PORT" ] && command -v ss &>/dev/null; then
        FB_PORT=$(ss -tlnp 2>/dev/null | grep -i filebrowser | grep -oP ':\K[0-9]+(?=\s)' | head -n1)
    fi
    [ -z "$FB_PORT" ] && FB_PORT="8080"
    FB_V="✅ Sì \033[0;36mhttp://$IP_V:$FB_PORT\033[0m"
fi

DK_V="❌ No"
command -v docker &>/dev/null && DK_V="✅ Sì"

# Sostituito da Proxmox al momento dell'installazione
NODE_NAME="REPLACE_NODE_NAME"

echo -e "\033[1;36m$NODE_NAME\033[0m"
echo -e " 🏠 \033[33mHostname:\033[0m $HN_V"
echo -e " 🖥️  \033[33mOS:\033[0m Debian $OS_V"
echo -e " 💡 \033[33mIP:\033[0m $IP_V"
echo -e " 📂 \033[33mFileBrowser:\033[0m $FB_V"
echo -e " 🐳 \033[33mDocker:\033[0m $DK_V"
echo -e " 📊 \033[33mRAM Usage:\033[0m $(free -h | awk '/^Mem:/ {print $3 "/" $2}')"
echo -e " 💾 \033[33mDisk Usage:\033[0m $(df -h / | awk 'NR==2 {print $3 "/" $2 " (" $5 ")"}')"

# 2. Container Docker attivi con link
if [ "$DK_V" == "✅ Sì" ]; then
    CT_DATA=$(docker ps --format "{{.Names}}|{{.Ports}}" 2>/dev/null)

    if [ -n "$CT_DATA" ]; then
        echo -e "\n\033[1;32mContainer Attivi (Link Live):\033[0m"

        echo "$CT_DATA" | while read -r line; do
            [ -z "$line" ] && continue
            NAME=$(echo "$line" | cut -d'|' -f1 | tr -d '[:space:]')
            PORTS_RAW=$(echo "$line" | cut -d'|' -f2)
            PORT=""

            # Strategia 1: porte pubblicate (docker ps)
            if [ -n "$PORTS_RAW" ]; then
                PORT=$(echo "$PORTS_RAW" | grep -oP '(0\.0\.0\.0:|\[::\]:)\K[0-9]+(?=->)' | head -n1)
            fi

            # Strategia 2: variabili d'ambiente del container (utile in network_mode: host)
            if [ -z "$PORT" ]; then
                PORT=$(docker inspect --format '{{range .Config.Env}}{{println .}}{{end}}' "$NAME" 2>/dev/null \
                    | grep -E '^(WEBUI_PORT|WEB_PORT|HTTP_PORT|SERVER_PORT|PORT)=[0-9]+$' \
                    | head -n1 | cut -d= -f2)
            fi

            # Strategia 3: porte nel file compose
            if [ -z "$PORT" ]; then
                COMPOSE_FILE=$(docker inspect --format='{{index .Config.Labels "com.docker.compose.project.config_files"}}' "$NAME" 2>/dev/null)
                if [ -n "$COMPOSE_FILE" ] && [ -f "$COMPOSE_FILE" ]; then
                    PORT=$(awk "/container_name:.*$NAME/,/^[^ ]/" "$COMPOSE_FILE" 2>/dev/null | grep -A 2 -E "ports:" | grep -oP '\s*-\s*"?\K[0-9]+(?=:[0-9]+)' | head -n1)
                fi
            fi

            # Strategia 4: porte predefinite note
            if [ -z "$PORT" ]; then
                case "$NAME" in
                    "homeassistant")       PORT="8123" ;;
                    "dockge")              PORT="5001" ;;
                    "syncthing")           PORT="8384" ;;
                    "wakeonlan"|"gptwol")  PORT="1234" ;;
                    "esphome")             PORT="6052" ;;
                    "mosquitto")           PORT="1883" ;;
                    "matter-server")       PORT="5580" ;;
                    "wyoming-whisper")     PORT="10200" ;;
                    "wyoming-piper")       PORT="10300" ;;
                    "stirling-pdf")        PORT="8888" ;;
                    "rustdesk_web")        PORT="5000" ;;
                    "qbittorrent")         PORT="8080" ;;
                    "gitea")               PORT="3000" ;;
                    "jdownloader2")        PORT="3129" ;;
                    "rustdesk_server")     PORT="21116" ;;
                    "openspeedtest")       PORT="3004" ;;
                esac
            fi

            PORT=$(echo "$PORT" | tr -d -c '0-9')
            if [ -n "$PORT" ]; then
                echo -e "  - \033[1;37m$NAME\033[0m \033[0;36mhttp://$IP_V:$PORT\033[0m"
            else
                echo -e "  - \033[1;37m$NAME\033[0m"
            fi
        done
    fi
fi
EOF
sed -i "s/REPLACE_NODE_NAME/$NODE_NAME/g" "$BANNER"
B64_BANNER=$(base64 -w 0 "$BANNER")
rm -f "$BANNER"

# Aggancio: mostra il banner una sola volta per sessione interattiva,
# sia dai login (profile.d) sia da pct enter / nuove shell (.bashrc)
HOOK='case $- in *i*) [ -z "$LXC_BANNER_SHOWN" ] && export LXC_BANNER_SHOWN=1 && /usr/local/bin/lxc-banner ;; esac'
B64_HOOK=$(printf '%s\n' "$HOOK" | base64 -w 0)

# ======================================================================
# INSTALLAZIONE NEGLI LXC
# ======================================================================
declare -a REPORT
N_OK=0
N_ERR=0

for LXC_ID in $TARGET_IDS; do
    NOME=$(pct config "$LXC_ID" 2>/dev/null | awk '/^hostname:/ {print $2}')
    LABEL="LXC $LXC_ID (${NOME:-?})"

    if [ "$(pct status "$LXC_ID" 2>/dev/null)" != "status: running" ]; then
        echo -e "${C_YELLOW}⏸️  $LABEL non in esecuzione: saltato.${C_DEFAULT}"
        REPORT+=("⏸️  $LABEL: spento, saltato")
        continue
    fi

    echo -e "${C_CYAN}Installazione banner in $LABEL...${C_DEFAULT}"
    if pct exec "$LXC_ID" -- bash -c "
        set -e
        echo '$B64_BANNER' | base64 -d > /usr/local/bin/lxc-banner
        chmod 755 /usr/local/bin/lxc-banner
        echo '$B64_HOOK' | base64 -d > /etc/profile.d/00_lxc-details.sh
        chmod 644 /etc/profile.d/00_lxc-details.sh
        touch /root/.bashrc
        sed -i '/00_lxc-details.sh/d; /lxc-banner/d' /root/.bashrc
        echo '$B64_HOOK' | base64 -d >> /root/.bashrc
    " 2>/tmp/welcome_err.$$; then
        echo -e "${C_GREEN}✅ $LABEL aggiornato.${C_DEFAULT}"
        REPORT+=("✅ $LABEL")
        ((N_OK++))
    else
        ERR=$(tail -n 1 /tmp/welcome_err.$$ 2>/dev/null)
        echo -e "${C_RED}❌ $LABEL: installazione fallita (${ERR:-errore sconosciuto}).${C_DEFAULT}"
        REPORT+=("❌ $LABEL: ${ERR:-errore sconosciuto}")
        ((N_ERR++))
    fi
    rm -f /tmp/welcome_err.$$
done

# ======================================================================
# REPORT
# ======================================================================
echo "--------------------------------------------------------"
echo "Riepilogo ($NODE_NAME): $N_OK aggiornati, $N_ERR errori"
for R in "${REPORT[@]}"; do echo "  $R"; done
[ "$N_ERR" -gt 0 ] && exit 1
exit 0
