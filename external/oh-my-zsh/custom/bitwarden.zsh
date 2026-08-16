# Bitwarden CLI helpers

# Unlock the vault and export the session key into the current shell.
bwu() {
  rbw unlock || return 1
  local session
  session=$(bw unlock --raw) || return 1
  export BW_SESSION=$session
  echo "vault unlocked"
}

# Get a password by item name: bwp github
alias bwp='bw get password'

# Lock and drop the session
bwl() {
  bw lock
  unset BW_SESSION
}
