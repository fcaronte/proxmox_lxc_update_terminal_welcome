---
🌍 Language / Lingua

- [🇮🇹 Leggi in Italiano](#-proxmox-lxc-dynamic-motd-banner-italiano)
- [🇬🇧 Read in English](#-proxmox-lxc-dynamic-motd-banner-english)

---

# 🇮🇹 Proxmox LXC Dynamic MOTD Banner (Italiano)

## 🚀 Proxmox LXC Dynamic MOTD Banner (v3.4.0)

[![Bash Script](https://img.shields.io/badge/language-Bash-4EAA25.svg)](https://www.gnu.org/software/bash/)
[![Proxmox](https://img.shields.io/badge/Platform-Proxmox-E57020.svg)](https://www.proxmox.com)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

Script per installare negli LXC Proxmox un banner informativo dinamico (MOTD). A ogni accesso mostra in tempo reale lo stato del sistema e i link di tutti i container Docker attivi, anche quelli in `network_mode: host`.

Esempio di banner:

```text
PC-Galliate
 🏠 Hostname: Dockge
 🖥️  OS: Debian 13.2
 💡 IP: 192.168.178.15
 📂 FileBrowser: ❌ No
 🐳 Docker: ✅ Sì
 📊 RAM Usage: 1.8Gi/4.0Gi
 💾 Disk Usage: 17G/30G (59%)

Container Attivi (Link Live):
  - uptime-kuma http://192.168.178.15:3001
  - qbittorrent http://192.168.178.15:8181
  - code-server http://192.168.178.15:7070
```

---

## 🌟 Novità Versione 3.4.0

- **Porte lette dalle variabili d'ambiente:** per i container senza porte pubblicate (es. `network_mode: host`) il banner legge `WEBUI_PORT`, `WEB_PORT`, `HTTP_PORT`, `SERVER_PORT` o `PORT` dal container, prima di ricorrere all'elenco fisso. Es. qbittorrent con `WEBUI_PORT=8181` mostra il link corretto.
- **Banner una sola volta per sessione:** il banner è ora un comando a sé (`/usr/local/bin/lxc-banner`), richiamato da `/etc/profile.d/` e da `/root/.bashrc` con un controllo che lo esegue una volta sola. Compare sia via SSH/Termix sia con `pct enter`, senza doppia esecuzione.
- **Solo nelle shell interattive:** nelle sessioni non interattive (SFTP, SCP, rsync, file manager di Termix, comandi via SSH) il banner non viene mostrato e non interferisce con il trasferimento dei dati.
- **Esito reale per ogni LXC:** le LXC spente vengono saltate con un messaggio, gli errori di installazione vengono segnalati con il motivo e alla fine c'è un riepilogo con il nome di ogni LXC.
- **Modalità da riga di comando:** `all` o un elenco di ID, senza menu.
- **Correzioni:** porta predefinita di qbittorrent (`8080` invece di `6881`, che è la porta torrent), rilevamento di FileBrowser con `pgrep`.

---

## 🚀 Utilizzo

Lo script va eseguito sull'**host Proxmox**.

```bash
wget -qO /root/update-terminal-welcome.sh https://raw.githubusercontent.com/fcaronte/proxmox_lxc_update_terminal_welcome/refs/heads/main/update-terminal-welcome.sh
chmod +x /root/update-terminal-welcome.sh
```

| Comando | Descrizione |
| --- | --- |
| `update-terminal-welcome.sh` | Menu interattivo: scegli i container o `ALL`. |
| `update-terminal-welcome.sh all` | Installa o aggiorna il banner in tutti gli LXC accesi. |
| `update-terminal-welcome.sh 101 102` | Solo negli LXC indicati. |

Rilancia lo script dopo ogni aggiornamento per sostituire il banner negli LXC. Il vecchio aggancio nel `.bashrc` viene rimosso automaticamente.

---

## 📋 Rilevamento delle porte

Per ogni container Docker attivo il banner cerca la porta web in quest'ordine:

1. **Porte pubblicate:** quelle mostrate da `docker ps` (reti bridge/custom).
2. **Variabili d'ambiente:** `WEBUI_PORT`, `WEB_PORT`, `HTTP_PORT`, `SERVER_PORT`, `PORT` del container.
3. **File compose:** la sezione `ports:` del compose originale, trovato tramite le etichette di Docker Compose/Dockge.
4. **Porte predefinite note:** elenco interno per Home Assistant ed ecosistema (homeassistant, esphome, mosquitto, matter-server, wyoming-whisper/piper) e altri servizi (stirling-pdf, gitea, qbittorrent, jdownloader2, rustdesk, openspeedtest, ecc.).

Viene rilevato anche **FileBrowser** installato direttamente nell'LXC, con la sua porta di ascolto.

---

## 📂 File installati in ogni LXC

| File | Contenuto |
| --- | --- |
| `/usr/local/bin/lxc-banner` | Il banner (si può lanciare anche a mano). |
| `/etc/profile.d/00_lxc-details.sh` | Aggancio per le sessioni di login. |
| `/root/.bashrc` (una riga) | Aggancio per `pct enter` e nuove shell. |

Per rimuovere il banner da un LXC: cancella i primi due file ed elimina la riga con `lxc-banner` da `/root/.bashrc`.

---

## 📝 Licenza

Sviluppato con il supporto di **Gemini AI**. Licenza MIT.

---

# 🇬🇧 Proxmox LXC Dynamic MOTD Banner (English)

## 🚀 Proxmox LXC Dynamic MOTD Banner (v3.4.0)

[![Bash Script](https://img.shields.io/badge/language-Bash-4EAA25.svg)](https://www.gnu.org/software/bash/)
[![Proxmox](https://img.shields.io/badge/Platform-Proxmox-E57020.svg)](https://www.proxmox.com)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

Script to install a dynamic information banner (MOTD) in Proxmox LXCs. At every login it shows the live system status and the links of all running Docker containers, including those in `network_mode: host`. See the Italian section for an example (banner texts are in Italian).

---

## 🌟 Version 3.4.0 Highlights

- **Ports read from environment variables:** for containers without published ports (e.g., `network_mode: host`) the banner reads `WEBUI_PORT`, `WEB_PORT`, `HTTP_PORT`, `SERVER_PORT` or `PORT` from the container before falling back to the built-in list. E.g., qbittorrent with `WEBUI_PORT=8181` shows the correct link.
- **Banner once per session:** the banner is now a standalone command (`/usr/local/bin/lxc-banner`), called from `/etc/profile.d/` and `/root/.bashrc` with a guard that runs it only once. It shows up over SSH/Termix and with `pct enter`, without running twice.
- **Interactive shells only:** in non-interactive sessions (SFTP, SCP, rsync, Termix file manager, commands over SSH) the banner isn't shown and doesn't interfere with data transfers.
- **Real result for each LXC:** stopped LXCs are skipped with a message, installation errors are reported with their reason, and a summary with each LXC's name is printed at the end.
- **Command-line mode:** `all` or a list of IDs, without the menu.
- **Fixes:** qbittorrent default port (`8080` instead of `6881`, which is the torrent port), FileBrowser detection with `pgrep`.

---

## 🚀 Usage

Run the script on the **Proxmox host**.

```bash
wget -qO /root/update-terminal-welcome.sh https://raw.githubusercontent.com/fcaronte/proxmox_lxc_update_terminal_welcome/refs/heads/main/update-terminal-welcome.sh
chmod +x /root/update-terminal-welcome.sh
```

| Command | Description |
| --- | --- |
| `update-terminal-welcome.sh` | Interactive menu: pick containers or `ALL`. |
| `update-terminal-welcome.sh all` | Install or update the banner in all running LXCs. |
| `update-terminal-welcome.sh 101 102` | Only in the given LXCs. |

Run the script again after each update to replace the banner in the LXCs. The old `.bashrc` hook is removed automatically.

---

## 📋 Port detection

For each running Docker container the banner looks for the web port in this order:

1. **Published ports:** as shown by `docker ps` (bridge/custom networks).
2. **Environment variables:** the container's `WEBUI_PORT`, `WEB_PORT`, `HTTP_PORT`, `SERVER_PORT`, `PORT`.
3. **Compose file:** the `ports:` section of the original compose file, found via Docker Compose/Dockge labels.
4. **Known default ports:** built-in list for the Home Assistant ecosystem (homeassistant, esphome, mosquitto, matter-server, wyoming-whisper/piper) and other services (stirling-pdf, gitea, qbittorrent, jdownloader2, rustdesk, openspeedtest, etc.).

**FileBrowser** installed directly in the LXC is detected too, with its listening port.

---

## 📂 Files installed in each LXC

| File | Content |
| --- | --- |
| `/usr/local/bin/lxc-banner` | The banner (can also be run manually). |
| `/etc/profile.d/00_lxc-details.sh` | Hook for login sessions. |
| `/root/.bashrc` (one line) | Hook for `pct enter` and new shells. |

To remove the banner from an LXC: delete the first two files and remove the `lxc-banner` line from `/root/.bashrc`.

---

## 📝 License

Developed with **Gemini AI** support. MIT License.
