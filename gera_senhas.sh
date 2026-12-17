printf "POSTGRES_PASSWORD=%s\nPGADMIN_PASSWORD=%s\n" \
  "$(openssl rand -base64 32)" \
  "$(openssl rand -base64 32)"