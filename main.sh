#!/bin/bash

# Pterodactyl Ultimate Backup & Restore Tool
# Version: 2.0.0
# Author: Your Name

# Warna untuk tampilan keren
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color
BOLD='\033[1m'

# Konfigurasi
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/config/settings.conf"
MODULES_DIR="$SCRIPT_DIR/modules"
LOG_DIR="$SCRIPT_DIR/logs"
BACKUP_DIR="$SCRIPT_DIR/backups"

# Load modules
source "$MODULES_DIR/utils.sh"
source "$MODULES_DIR/database.sh"
source "$MODULES_DIR/backup.sh"
source "$MODULES_DIR/restore.sh"

# Buat direktori yang diperlukan
mkdir -p "$LOG_DIR" "$BACKUP_DIR" "$MODULES_DIR/config"

# Function untuk menampilkan banner
show_banner() {
    clear
    echo -e "${CYAN}"
    echo '╔════════════════════════════════════════════════════════════╗'
    echo '║           PTERODACTYL ULTIMATE BACKUP TOOL v2.0           ║'
    echo '║                    Auto Backup Every 12 Hours             ║'
    echo '║              Complete Server & Data Migration             ║'
    echo '╚════════════════════════════════════════════════════════════╝'
    echo -e "${NC}"
}

# Function untuk menampilkan menu utama
show_main_menu() {
    echo -e "\n${BOLD}${WHITE}📌 MAIN MENU${NC}\n"
    echo -e "${GREEN}1.${NC} 🔥 Start Auto Backup Service (Every 12 Hours)"
    echo -e "${GREEN}2.${NC} 💾 Manual Backup Sekarang"
    echo -e "${GREEN}3.${NC} 🔄 Restore Backup"
    echo -e "${GREEN}4.${NC} 📋 Lihat Daftar Backup"
    echo -e "${GREEN}5.${NC} ⚙️  Konfigurasi"
    echo -e "${GREEN}6.${NC} 📊 Status & Monitoring"
    echo -e "${RED}7.${NC} ❌ Exit"
    echo -ne "\n${BOLD}${WHITE}Pilih menu [1-7]: ${NC}"
    read -r menu_choice
    
    case $menu_choice in
        1) start_auto_backup ;;
        2) manual_backup ;;
        3) restore_menu ;;
        4) list_backups ;;
        5) config_menu ;;
        6) show_status ;;
        7) exit 0 ;;
        *) invalid_option ;;
    esac
}

# Function untuk auto backup service
start_auto_backup() {
    show_banner
    echo -e "${GREEN}📡 Memulai Auto Backup Service...${NC}\n"
    
    # Cek konfigurasi
    if [ ! -f "$CONFIG_FILE" ]; then
        echo -e "${YELLOW}⚠️  Konfigurasi belum ada. Silahkan konfigurasi dulu.${NC}"
        first_time_config
    fi
    
    # Load konfigurasi
    source "$CONFIG_FILE"
    
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "🕐 Auto Backup Schedule: ${GREEN}Every 12 Hours${NC}"
    echo -e "📁 Backup Location: ${YELLOW}$BACKUP_DIR${NC}"
    echo -e "🔄 Rotation Backup: ${BLUE}Keep last 10 backups${NC}"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"
    
    # Run auto backup loop
    while true; do
        echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')] 🔄 Menjalankan backup otomatis...${NC}"
        
        # Execute backup
        perform_complete_backup
        
        # Hitung waktu untuk backup berikutnya (12 jam)
        echo -e "\n${YELLOW}⏳ Menunggu 12 jam untuk backup berikutnya...${NC}"
        echo -e "${BLUE}Next backup: $(date -d '+12 hours' '+%Y-%m-%d %H:%M:%S')${NC}\n"
        
        # Sleep 12 jam (43200 detik)
        sleep 43200
    done
}

# Function untuk backup lengkap
perform_complete_backup() {
    local backup_id=$(date '+%Y%m%d_%H%M%S')
    local backup_path="$BACKUP_DIR/backup_$backup_id"
    local log_file="$LOG_DIR/backup_$backup_id.log"
    
    echo -e "\n${PURPLE}════════════════════════════════════════════════════════════${NC}"
    echo -e "${BOLD}${WHITE}📦 MEMULAI BACKUP: $backup_id${NC}"
    echo -e "${PURPLE}════════════════════════════════════════════════════════════${NC}\n"
    
    # Buat struktur backup
    mkdir -p "$backup_path"/{database,files,config,users,servers}
    
    # 1. Backup Database Panel
    echo -e "${CYAN}[1/6]💾 Backup Database Panel...${NC}"
    backup_database "$backup_path/database" >> "$log_file" 2>&1
    show_progress 16
    
    # 2. Backup Konfigurasi Panel
    echo -e "\n${CYAN}[2/6]⚙️  Backup Konfigurasi Panel...${NC}"
    backup_panel_config "$backup_path/config" >> "$log_file" 2>&1
    show_progress 32
    
    # 3. Backup Data Users
    echo -e "\n${CYAN}[3/6]👥 Backup Data Users...${NC}"
    backup_users_data "$backup_path/users" >> "$log_file" 2>&1
    show_progress 48
    
    # 4. Backup Server Details
    echo -e "\n${CYAN}[4/6]🖥️  Backup Server Details...${NC}"
    backup_servers_data "$backup_path/servers" >> "$log_file" 2>&1
    show_progress 64
    
    # 5. Backup File Server (Eggs, Nests, dll)
    echo -e "\n${CYAN}[5/6]📁 Backup Server Files...${NC}"
    backup_server_files "$backup_path/files" >> "$log_file" 2>&1
    show_progress 80
    
    # 6. Backup Wings Configuration
    echo -e "\n${CYAN}[6/6]🔧 Backup Wings Config...${NC}"
    backup_wings_config "$backup_path/wings" >> "$log_file" 2>&1
    show_progress 100
    
    # Kompres backup
    echo -e "\n${YELLOW}🗜️  Mengkompres backup...${NC}"
    tar -czf "$BACKUP_DIR/backup_$backup_id.tar.gz" -C "$BACKUP_DIR" "backup_$backup_id" 2>> "$log_file"
    rm -rf "$backup_path"
    
    # Buat manifest file
    create_manifest "$backup_id" "$BACKUP_DIR/backup_$backup_id.tar.gz"
    
    echo -e "\n${GREEN}✅ Backup Completed Successfully!${NC}"
    echo -e "📦 Backup File: ${YELLOW}$BACKUP_DIR/backup_$backup_id.tar.gz${NC}"
    echo -e "📊 Total Size: $(du -h "$BACKUP_DIR/backup_$backup_id.tar.gz" | cut -f1)"
    echo -e "📝 Log File: $log_file"
    
    # Cleanup old backups (keep last 10)
    cleanup_old_backups
}

# Function untuk restore menu
restore_menu() {
    show_banner
    echo -e "${GREEN}🔄 RESTORE BACKUP${NC}\n"
    
    # List available backups
    local backups=($(ls -t "$BACKUP_DIR"/*.tar.gz 2>/dev/null))
    
    if [ ${#backups[@]} -eq 0 ]; then
        echo -e "${RED}❌ Tidak ada backup yang tersedia!${NC}"
        sleep 2
        return
    fi
    
    echo -e "${BOLD}${WHITE}Daftar Backup Tersedia:${NC}\n"
    for i in "${!backups[@]}"; do
        local backup_file=$(basename "${backups[$i]}")
        local backup_date=$(echo "$backup_file" | sed 's/backup_\(.*\)\.tar\.gz/\1/')
        local backup_size=$(du -h "${backups[$i]}" | cut -f1)
        echo -e "${GREEN}$((i+1)).${NC} ${YELLOW}$backup_date${NC} - ${BLUE}$backup_size${NC}"
    done
    
    echo -ne "\n${BOLD}${WHITE}Pilih backup yang akan direstore [1-${#backups[@]}]: ${NC}"
    read -r restore_choice
    
    if [[ "$restore_choice" =~ ^[0-9]+$ ]] && [ "$restore_choice" -ge 1 ] && [ "$restore_choice" -le "${#backups[@]}" ]; then
        local selected_backup="${backups[$((restore_choice-1))]}"
        perform_restore "$selected_backup"
    else
        invalid_option
    fi
}

# Function untuk perform restore
perform_restore() {
    local backup_file="$1"
    local restore_id=$(date '+%Y%m%d_%H%M%S')
    local restore_log="$LOG_DIR/restore_$restore_id.log"
    
    show_banner
    echo -e "${RED}⚠️  PERINGATAN: Proses restore akan MENIMPA data yang ada!${NC}"
    echo -e "${YELLOW}Pastikan Anda sudah backup data terbaru sebelum melanjutkan.${NC}\n"
    
    echo -e "📦 Backup File: ${BLUE}$(basename "$backup_file")${NC}"
    echo -e "📊 File Size: $(du -h "$backup_file" | cut -f1)"
    echo -e "📝 Log File: $restore_log\n"
    
    echo -ne "${BOLD}${WHITE}Apakah Anda yakin ingin melanjutkan? (y/n): ${NC}"
    read -r confirm
    
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo -e "${YELLOW}Restore dibatalkan.${NC}"
        sleep 2
        return
    fi
    
    echo -e "\n${PURPLE}════════════════════════════════════════════════════════════${NC}"
    echo -e "${BOLD}${WHITE}🔧 MEMULAI PROSES RESTORE...${NC}"
    echo -e "${PURPLE}════════════════════════════════════════════════════════════${NC}\n"
    
    # Ekstrak backup
    echo -e "${CYAN}[1/6]📦 Mengekstrak backup file...${NC}"
    local temp_dir="$BACKUP_DIR/temp_restore_$restore_id"
    mkdir -p "$temp_dir"
    tar -xzf "$backup_file" -C "$temp_dir" >> "$restore_log" 2>&1
    show_progress 16
    
    # Restore Database
    echo -e "\n${CYAN}[2/6]💾 Merestore Database...${NC}"
    restore_database "$temp_dir"/*/database >> "$restore_log" 2>&1
    show_progress 32
    
    # Restore Konfigurasi
    echo -e "\n${CYAN}[3/6]⚙️  Merestore Konfigurasi...${NC}"
    restore_config "$temp_dir"/*/config >> "$restore_log" 2>&1
    show_progress 48
    
    # Restore Users
    echo -e "\n${CYAN}[4/6]👥 Merestore Data Users...${NC}"
    restore_users "$temp_dir"/*/users >> "$restore_log" 2>&1
    show_progress 64
    
    # Restore Servers
    echo -e "\n${CYAN}[5/6]🖥️  Merestore Server Data...${NC}"
    restore_servers "$temp_dir"/*/servers >> "$restore_log" 2>&1
    show_progress 80
    
    # Restore Server Files
    echo -e "\n${CYAN}[6/6]📁 Merestore Server Files...${NC}"
    restore_server_files "$temp_dir"/*/files >> "$restore_log" 2>&1
    show_progress 100
    
    # Cleanup
    rm -rf "$temp_dir"
    
    echo -e "\n${GREEN}✅ Restore Completed Successfully!${NC}"
    echo -e "📝 Log File: $restore_log"
    
    echo -e "\n${YELLOW}⚠️  Jangan lupa untuk:${NC}"
    echo -e "  • Restart Panel: ${CYAN}systemctl restart pteroq${NC}"
    echo -e "  • Restart Wings: ${CYAN}systemctl restart wings${NC}"
    echo -e "  • Clear cache: ${CYAN}php /var/www/pterodactyl/artisan cache:clear${NC}"
    
    echo -ne "\n${BOLD}${WHITE}Tekan Enter untuk kembali ke menu...${NC}"
    read -r
}

# Function untuk konfigurasi awal
first_time_config() {
    echo -e "\n${YELLOW}⚙️  Konfigurasi Awal${NC}\n"
    
    echo -ne "📌 Panel URL (contoh: https://panel.domain.com): "
    read -r panel_url
    
    echo -ne "🔑 Client API Key: "
    read -r client_api_key
    
    echo -ne "🔑 Application API Key: "
    read -r app_api_key
    
    echo -ne "🗄️  Database Host [localhost]: "
    read -r db_host
    db_host=${db_host:-localhost}
    
    echo -ne "🗄️  Database Name [panel]: "
    read -r db_name
    db_name=${db_name:-panel}
    
    echo -ne "👤 Database User: "
    read -r db_user
    
    echo -ne "🔐 Database Password: "
    read -rs db_pass
    echo
    
    echo -ne "📁 Panel Path [/var/www/pterodactyl]: "
    read -r panel_path
    panel_path=${panel_path:-/var/www/pterodactyl}
    
    # Save configuration
    cat > "$CONFIG_FILE" << EOF
# Pterodactyl Backup Configuration
PANEL_URL="$panel_url"
CLIENT_API_KEY="$client_api_key"
APP_API_KEY="$app_api_key"
DB_HOST="$db_host"
DB_NAME="$db_name"
DB_USER="$db_user"
DB_PASS="$db_pass"
PANEL_PATH="$panel_path"
BACKUP_DIR="$BACKUP_DIR"
LOG_DIR="$LOG_DIR"
KEEP_BACKUPS=10
AUTO_BACKUP=true
BACKUP_INTERVAL=43200
EOF
    
    chmod 600 "$CONFIG_FILE"
    echo -e "\n${GREEN}✅ Konfigurasi berhasil disimpan!${NC}"
    sleep 2
}

# Jalankan program
while true; do
    show_banner
    show_main_menu
done
