#!/usr/bin/bash

RED='\033[31m'
GREEN='\033[32m'
YELLOW='\033[33m'
MAGENTA='\033[35m'
CYAN='\033[36m'
BOLD='\033[1m'
DIM='\033[2m'
RESET='\033[0m'

if [ -z "$1" ]; then
  echo -e "\n${RED}${BOLD}✗ Usage: $0 <IP_ADDRESS>${RESET}"
  exit 1
elif ! [[ "$1" =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
  echo -e "\n${RED}${BOLD}✗ \"$1\" isn't a valid IP address!${RESET}"
  exit 1
fi

URL="https://www.shodan.io/host/$1"

RESPONSE=$(curl -s -L -H "User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36" $URL 2>/dev/null)
HTML=$(echo "$RESPONSE" | sed -E 's/<[/]?b>//g; s/&nbsp;//g; s/%2C/,/g; s/\+/ /g')

if [ -z "$HTML" ]; then
  echo -e "\n${RED}${BOLD}✗ Failed to fetch data from Shodan!${RESET}"
  echo -e "${YELLOW}⚠ Shodan might be blocking the request${RESET}"
  exit 1
fi

if echo "$HTML" | grep -q "404: Not Found"; then
  echo -e "\n${RED}${BOLD}✗ No information available for $1${RESET}"
  exit 1
fi

# ========== EXTRACT ==========
PORTS=$(echo "$HTML" | grep -oE "\"#[0-9]*\"" | sed -E 's/"//g; s/#//g')
COUNTRY=$(echo "$HTML" | grep -oE "country%3A%22[^\"]*" | sed "s/%22/\"/g" | cut -d"\"" -f2)
CITY=$(echo "$HTML" | grep -oE "city%3A%22[^\"]*" | sed "s/%22/\"/g" | cut -d"\"" -f2)
ISP=$(echo "$HTML" | grep -oE "isp%3A%22[^\"]*" | sed "s/%22/\"/g" | cut -d"\"" -f2)
ORG=$(echo "$HTML" | grep -oE "org%3A%22[^\"]*" | sed "s/%22/\"/g" | cut -d"\"" -f2)
ASN=$(echo "$HTML" | grep -oE "asn%3A%22[^\"]*" | sed "s/%22/\"/g" | cut -d"\"" -f2)
OS=$(echo "$HTML" | grep -oE "os%3A%22[^\"]*" | sed "s/%22/\"/g" | cut -d"\"" -f2)
TECH=$(echo "$HTML" | grep -oE http\.component%3A%22[^\"]* | sed -E 's/http\.component//g; s/%[0-9a-fA-F][0-9a-fA-F]//g')
VULN=$(echo "$HTML" | grep -oE "CVE-[0-9]{4}-[0-9]{4,}")
DOMAINS=$(echo "$HTML" | grep -oE "\/domain\/[^\"]*" | sed "s/\/domain\///g")
HOSTNAMES=$(echo "$HTML" | sed -n '/<label>Hostnames<\/label>/,/<\/div>/p' | sed '1d;$d' | sed 's/<[^>]*>//g' | xargs)

# =========== RESULT ===========
clear
echo -e "\n${CYAN}${BOLD}═══════════════════════════════════════════${RESET}"
echo -e "${CYAN}${BOLD}  SHODAN SCAN: ${GREEN}$1${RESET}"
echo -e "${CYAN}${BOLD}═══════════════════════════════════════════${RESET}"

if [[ -n "$ASN" || -n "$ISP" || -n "$ORG" ]]; then
  echo -e "\n${MAGENTA}${BOLD}▶ Network${RESET}"
  [ -n "$ORG" ] && echo -e "  ${GREEN}•${RESET} Org:\t$ORG"
  [ -n "$ISP" ] && echo -e "  ${GREEN}•${RESET} ISP:\t$ISP"
  [ -n "$ASN" ] && echo -e "  ${GREEN}•${RESET} ASN:\t$ASN"
fi

if [[ -n "$CITY" || -n "$COUNTRY" ]]; then
  echo -e "\n${MAGENTA}${BOLD}▶ Location${RESET}"
  [ -n "$COUNTRY" ] && echo -e "  ${GREEN}•${RESET} Country:\t$COUNTRY"
  [ -n "$CITY" ] && echo -e "  ${GREEN}•${RESET} City:\t$CITY"
fi

[ -n "$OS" ] && echo -e "\n${MAGENTA}${BOLD}▶ SYSTEM${RESET}\n  ${GREEN}•${RESET} OS:\t$OS"

if [ -n "$PORTS" ]; then
  echo -e "\n${MAGENTA}${BOLD}▶ Ports ${RESET}${MAGENTA}(${YELLOW}$(echo "$PORTS" | wc -w)${MAGENTA})${RESET}"
  
  PORT_ARRAY=($PORTS)
  TOTAL=${#PORT_ARRAY[@]}
  COLS=5
  
  for ((i=0; i<TOTAL; i+=COLS)); do
    echo -n "  "
    for ((j=0; j<COLS; j++)); do
      INDEX=$((i + j))
      if [ $INDEX -lt $TOTAL ]; then
        printf "${YELLOW}%-8s" "${PORT_ARRAY[$INDEX]}"
      fi
    done
    echo
  done
fi

if [ -n "$HOSTNAMES" ]; then
  echo -e "\n${MAGENTA}${BOLD}▶ Hostnames${RESET}"
  for host in $HOSTNAMES; do
    echo -e "  ${GREEN}•${RESET} $host"
  done
fi

if [ -n "$DOMAINS" ]; then
  echo -e "\n${MAGENTA}${BOLD}▶ Domains${RESET}"
  for domain in $DOMAINS; do
    echo -e "  ${GREEN}•${RESET} $domain"
  done
fi

if [ -n "$TECH" ]; then
  echo -e "\n${MAGENTA}${BOLD}▶ Technologies${RESET}"
  for tech in $TECH; do
    echo -e "  ${GREEN}•${RESET} $tech"
  done
fi

if [ -n "$VULN" ]; then
  echo -e "\n${RED}${BOLD}▶ Vulnerabilities${RESET}"
  CVE_ARRAY=($VULN)
  TOTAL=${#CVE_ARRAY[@]}
  COLS=3
  ROWS=$(( (TOTAL + COLS - 1) / COLS ))
  for ((i=0; i<ROWS; i++)); do
    LINE="  "
    for ((j=0; j<COLS; j++)); do
      INDEX=$((i + j * ROWS))
      if [ $INDEX -lt $TOTAL ]; then
        CVE="${CVE_ARRAY[$INDEX]}"
        printf "  ${RED}•${RESET} %-18s" "$CVE"
      else
        printf "%-20s" ""
      fi
    done
    echo
  done
fi

echo -e "\n${GREEN}${BOLD}✓ Scan completed${RESET}\n"