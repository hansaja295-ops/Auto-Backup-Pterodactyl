#!/bin/bash

# Module: Backup Functions

backup_database() {
    local dest="$1"
    source "$CONFIG_FILE"
    
    echo "Backing up database to $dest"
    
    # Backup semua tabel terkait Pterodactyl
    tables=(
        "users" "servers" "eggs" "nests" "nodes"
        "allocations" "databases" "schedules" "locations"
        "api_keys" "permissions" "subusers" "mounts"
    )
    
    for table in "${tables[@]}"; do
        mysqldump -h "$DB_HOST" -u "$DB_USER" -p"$DB_PASS" \
            "$DB_NAME" "$table" > "$dest/$table.sql" 2>/dev/null
    done
    
    # Backup full database structure
    mysqldump -h "$DB_HOST" -u "$DB_USER" -p"$DB_PASS" \
        --no-data "$DB_NAME" > "$dest/schema.sql" 2>/dev/null
}

backup_panel_config() {
    local dest="$1"
    source "$CONFIG_FILE"
    
    # Backup .env file
    if [ -f "$PANEL_PATH/.env" ]; then
        cp "$PANEL_PATH/.env" "$dest/"
    fi
    
    # Backup config files
    cp -r "$PANEL_PATH/config" "$dest/" 2>/dev/null
}

backup_users_data() {
    local dest="$1"
    source "$CONFIG_FILE"
    
    # Get users via API
    curl -s -H "Authorization: Bearer $APP_API_KEY" \
        "$PANEL_URL/api/application/users" | jq '.' > "$dest/users.json"
    
    # Get detailed user data
    local users=$(curl -s -H "Authorization: Bearer $APP_API_KEY" \
        "$PANEL_URL/api/application/users" | jq -r '.data[].attributes.id')
    
    for user_id in $users; do
        curl -s -H "Authorization: Bearer $APP_API_KEY" \
            "$PANEL_URL/api/application/users/$user_id" | jq '.' > "$dest/user_$user_id.json"
    done
}

backup_servers_data() {
    local dest="$1"
    source "$CONFIG_FILE"
    
    # Get all servers via API
    curl -s -H "Authorization: Bearer $APP_API_KEY" \
        "$PANEL_URL/api/application/servers" | jq '.' > "$dest/servers.json"
    
    # Get detailed server data
    local servers=$(curl -s -H "Authorization: Bearer $APP_API_KEY" \
        "$PANEL_URL/api/application/servers" | jq -r '.data[].attributes.id')
    
    for server_id in $servers; do
        mkdir -p "$dest/server_$server_id"
        
        # Server details
        curl -s -H "Authorization: Bearer $APP_API_KEY" \
            "$PANEL_URL/api/application/servers/$server_id" | jq '.' > "$dest/server_$server_id/details.json"
        
        # Server databases
        curl -s -H "Authorization: Bearer $APP_API_KEY" \
            "$PANEL_URL/api/application/servers/$server_id/databases" | jq '.' > "$dest/server_$server_id/databases.json"
        
        # Server allocations
        curl -s -H "Authorization: Bearer $APP_API_KEY" \
            "$PANEL_URL/api/application/servers/$server_id/allocations" | jq '.' > "$dest/server_$server_id/allocations.json"
    done
}

backup_server_files() {
    local dest="$1"
    source "$CONFIG_FILE"
    
    # Backup eggs
    mkdir -p "$dest/eggs"
    cp -r "$PANEL_PATH"/storage/egg-uploads/* "$dest/eggs/" 2>/dev/null
    
    # Backup server files from /var/lib/pterodactyl/volumes
    if [ -d "/var/lib/pterodactyl/volumes" ]; then
        tar -czf "$dest/server_volumes.tar.gz" -C /var/lib/pterodactyl volumes 2>/dev/null
    fi
}

backup_wings_config() {
    local dest="$1"
    
    # Backup wings config
    if [ -f "/etc/pterodactyl/config.yml" ]; then
        cp "/etc/pterodactyl/config.yml" "$dest/"
    fi
    
    # Backup wings systemd service
    if [ -f "/etc/systemd/system/wings.service" ]; then
        cp "/etc/systemd/system/wings.service" "$dest/"
    fi
}

create_manifest() {
    local backup_id="$1"
    local backup_file="$2"
    
    cat > "$BACKUP_DIR/manifest_$backup_id.json" << EOF
{
    "backup_id": "$backup_id",
    "created_at": "$(date -Iseconds)",
    "file": "$backup_file",
    "size": "$(du -b "$backup_file" | cut -f1)",
    "type": "full_backup",
    "version": "2.0.0",
    "contents": {
        "database": true,
        "config": true,
        "users": true,
        "servers": true,
        "files": true,
        "wings": true
    }
}
EOF
}

cleanup_old_backups() {
    source "$CONFIG_FILE"
    local keep=${KEEP_BACKUPS:-10}
    
    # List backups sorted by date (oldest first)
    local backups=($(ls -t "$BACKUP_DIR"/*.tar.gz 2>/dev/null))
    local count=${#backups[@]}
    
    if [ $count -gt $keep ]; then
        local to_delete=$((count - keep))
        echo -e "\n${YELLOW}🧹 Membersihkan $to_delete backup lama...${NC}"
        
        for ((i=keep; i<count; i++)); do
            rm -f "${backups[$i]}"
            # Also remove manifest
            local backup_name=$(basename "${backups[$i]}" .tar.gz | sed 's/backup_//')
            rm -f "$BACKUP_DIR/manifest_$backup_name.json"
        done
    fi
}
