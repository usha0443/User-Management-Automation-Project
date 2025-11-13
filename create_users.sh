#!/usr/bin/env bash
set -o pipefail

INPUT_FILE="$1"
LOG_FILE="/var/log/user_management.log"
CREDENTIALS_DIR="/var/secure"
CREDENTIALS_FILE="$CREDENTIALS_DIR/user_passwords.txt"

# Ensure script is run as root
if [[ $EUID -ne 0 ]]; then
  echo "ERROR: This script must be run as root. Use sudo." >&2
  exit 2
fi

# Validate input file
if [[ -z "$INPUT_FILE" ]]; then
  echo "Usage: $0 <users_file>" >&2
  exit 2
fi
if [[ ! -f "$INPUT_FILE" ]]; then
  echo "ERROR: Input file '$INPUT_FILE' not found." >&2
  exit 2
fi

# Prepare secure directories/files
mkdir -p "$CREDENTIALS_DIR"
touch "$CREDENTIALS_FILE" "$LOG_FILE"
chown root:root "$CREDENTIALS_DIR" "$CREDENTIALS_FILE" "$LOG_FILE" 2>/dev/null || true
chmod 700 "$CREDENTIALS_DIR" || true
chmod 600 "$CREDENTIALS_FILE" "$LOG_FILE" || true

# Logging helper
log() {
  local level="$1"; shift
  local msg="$*"
  local ts
  ts=$(date -u "+%Y-%m-%dT%H:%M:%SZ")
  echo "${ts} ${level} ${msg}" | tee -a "$LOG_FILE"
}

# Generate a 12-character password (alphanumeric + safe punctuation)
generate_password() {
  local len=12
  local pw
  pw=$(tr -dc 'A-Za-z0-9@%+=:,._-' </dev/urandom | head -c "$len")
  if [[ ${#pw} -lt $len ]]; then
    # fallback if /dev/urandom filtering returned too few chars
    pw=$(openssl rand -base64 16 | tr -dc 'A-Za-z0-9@%+=:,._-' | head -c "$len")
  fi
  echo "$pw"
}

# Ensure group exists
ensure_group() {
  local g="$1"
  if getent group "$g" >/dev/null; then
    return 0
  fi
  if groupadd "$g"; then
    log INFO "Created group '$g'"
    return 0
  else
    log ERROR "Failed to create group '$g'"
    return 1
  fi
}

# Ensure user exists (or create) and ensure home & groups
ensure_user() {
  local user="$1"
  local primary_group="$2"
  local extra_groups_csv="$3"

  if id "$user" &>/dev/null; then
    log INFO "User '$user' already exists — ensuring groups/home"
    ensure_group "$primary_group"
    if [[ -n "$extra_groups_csv" ]]; then
      if usermod -a -G "$extra_groups_csv" "$user"; then
        log INFO "Added existing user '$user' to: $extra_groups_csv"
      else
        log ERROR "Failed to add existing user '$user' to: $extra_groups_csv"
      fi
    fi
    local homedir="/home/$user"
    if [[ ! -d "$homedir" ]]; then
      mkdir -p "$homedir" && chown "$user:$primary_group" "$homedir" && chmod 700 "$homedir"
      log INFO "Created missing home for existing user '$user'"
    else
      chown -R "$user:$primary_group" "$homedir"
      chmod 700 "$homedir"
      log INFO "Ensured ownership and permissions for $homedir"
    fi
    return 0
  fi

  # Create new user
  if ! ensure_group "$primary_group"; then
    log ERROR "Cannot create primary group '$primary_group' for $user"
    return 1
  fi

  local cmd=(useradd -m -d "/home/$user" -s /bin/bash -g "$primary_group")
  if [[ -n "$extra_groups_csv" ]]; then
    cmd+=( -G "$extra_groups_csv" )
  fi
  cmd+=( "$user" )

  if "${cmd[@]}"; then
    chmod 700 "/home/$user" 2>/dev/null || true
    chown "$user:$primary_group" "/home/$user" 2>/dev/null || true
    log INFO "Created user '$user' with home /home/$user"
    return 0
  else
    log ERROR "Failed to create user '$user'"
    return 1
  fi
}

# Set user password (plaintext). Use chpasswd which requires root.
set_user_password() {
  local user="$1"
  local password="$2"
  if echo "${user}:${password}" | chpasswd; then
    log INFO "Password set for '$user'"
    return 0
  else
    log ERROR "Failed to set password for '$user'"
    return 1
  fi
}

# Main processing loop
while IFS= read -r rawline || [[ -n "$rawline" ]]; do
  # Trim whitespace
  line="$(echo "$rawline" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
  # Skip blank lines
  [[ -z "$line" ]] && continue
  # Skip comments
  if [[ "$line" =~ ^[[:space:]]*# ]]; then
    log INFO "Skipped comment line"
    continue
  fi

  # Parse "username; groups..."
  if [[ "$line" != *";"* ]]; then
    username_raw="$line"
    groups_raw=""
  else
    username_raw="$(echo "$line" | cut -d';' -f1)"
    groups_raw="$(echo "$line" | cut -d';' -f2-)"
  fi

  # Normalize
  username="$(echo "$username_raw" | tr -d '[:space:]')"
  groups_raw="$(echo "$groups_raw" | sed 's/,\s*/,/g' | sed 's/^\s*//;s/\s*$//')"
  groups_csv="$(echo "$groups_raw" | tr -d '[:space:]' | sed 's/^,//;s/,$//')"

  if [[ -z "$username" ]]; then
    log ERROR "Empty username parsed from line: '$rawline' — skipping"
    continue
  fi

  primary_group="$username"
  log INFO "Processing user '$username' (supplementary groups: ${groups_csv:-<none>})"

  if ! ensure_user "$username" "$primary_group" "$groups_csv"; then
    log ERROR "Skipping user '$username' due to earlier errors"
    continue
  fi

  password="$(generate_password)"
  if ! set_user_password "$username" "$password"; then
    log ERROR "Skipping saving credentials for '$username' due to password error"
    continue
  fi

  # Save credentials atomically
  tmpfile=$(mktemp)
  echo "${username}:${password}" > "$tmpfile"
  if cat "$tmpfile" >> "$CREDENTIALS_FILE" && rm -f "$tmpfile"; then
    chmod 600 "$CREDENTIALS_FILE"
    log INFO "Saved credentials for '$username' to $CREDENTIALS_FILE"
  else
    log ERROR "Failed to save credentials for '$username'"
    rm -f "$tmpfile" 2>/dev/null || true
  fi

  # Optionally force password change at next login (recommended in production)
  # chage -d 0 "$username" && log INFO "Forced password change at next login for $username"

  echo "User '$username' provisioned."

done < "$INPUT_FILE"

log INFO "Processing of $INPUT_FILE complete"
exit 0
