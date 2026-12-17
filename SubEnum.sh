#!/usr/bin/env bash

DOMAIN="${1:-}"
if [[ -z "$DOMAIN" ]]; then
  echo "Usage: $0 domain.com"
  exit 1
fi

DOMAIN="$(printf '%s' "$DOMAIN" | tr '[:upper:]' '[:lower:]')"
DOMAIN_ESCAPED="$(printf '%s' "$DOMAIN" | sed 's/\./\\./g')"
DOMAIN_REGEX="(^|\\.)${DOMAIN_ESCAPED}$"
GREEN=$'\033[0;32m'
NC=$'\033[0m'

need() { command -v "$1" >/dev/null 2>&1 || { printf '%b\n' "${GREEN}[-]${NC} Missing tool: $1"; exit 1; }; }

need subfinder
need assetfinder
need jq
need curl
need dnsx
need httpx
need gau



printf '%b\n' "${GREEN}[-]${NC} Target: $DOMAIN"
printf '%b\n' "${GREEN}[-]${NC} Starting enumeration..."


printf '%b\n' "${GREEN}[-]${NC} Starting: subfinder"
subfinder -d "$DOMAIN" -all -recursive -silent -o subfinder.txt;
printf '%b\n' "${GREEN}[+]${NC} Finished: subfinder -> subfinder.txt"


printf '%b\n' "${GREEN}[-]${NC} Starting: assetfinder"
assetfinder --subs-only "$DOMAIN" | tee assetfinder_subs.txt;
printf '%b\n' "${GREEN}[+]${NC} Finished: assetfinder -> assetfinder_subs.txt"




printf '%b\n' "${GREEN}[-]${NC} Starting: AlienVault OTX passive_dns"
curl -s "https://otx.alienvault.com/api/v1/indicators/hostname/${DOMAIN}/passive_dns" \
  | jq -r '.passive_dns[]?.hostname // empty' \
  | tr '[:upper:]' '[:lower:]' \
  | grep -E "$DOMAIN_REGEX" \
  | sort -u \
  | tee alienvault_subs.txt;
printf '%b\n' "${GREEN}[+]${NC} Finished: AlienVault -> alienvault_subs.txt"





printf '%b\n' "${GREEN}[-]${NC} Starting: Wayback CDX"
curl -sG "https://web.archive.org/cdx/search/cdx" \
  --data-urlencode "url=*.${DOMAIN}/*" \
  --data-urlencode "output=json" \
  --data-urlencode "fl=original" \
  --data-urlencode "collapse=urlkey" \
  | jq -r '.[1:][] | .[0]' \
  | sed -E 's#^[a-zA-Z]+://##; s#/.*##; s#:.*##' \
  | tr '[:upper:]' '[:lower:]' \
  | grep -E "$DOMAIN_REGEX" \
  | sort -u \
  | tee webarchive_subs.txt;
printf '%b\n' "${GREEN}[+]${NC} Finished: Wayback -> webarchive_subs.txt"





printf '%b\n' "${GREEN}[-]${NC} Starting: crt.sh"
curl -s "https://crt.sh/?q=%25.${DOMAIN}&output=json" \
  | jq -r '.[].name_value' \
  | tr '\r' '\n' \
  | sed 's/\*\.\?//g' \
  | tr '[:upper:]' '[:lower:]' \
  | grep -E "$DOMAIN_REGEX" \
  | sort -u > crtsh.txt
printf '%b\n' "${GREEN}[+]${NC} Finished: crt.sh -> crtsh.txt"





printf '%b\n' "${GREEN}[-]${NC} Starting: gau"
gau --subs "$DOMAIN" \
  | sed -E 's#^[a-zA-Z]+://##; s#/.*##; s#:.*##' \
  | tr '[:upper:]' '[:lower:]' \
  | grep -E "$DOMAIN_REGEX" \
  | sort -u | tee gau_subs.txt;
printf '%b\n' "${GREEN}[+]${NC} Finished: gau -> gau_subs.txt"




printf '%b\n' "${GREEN}[-]${NC} Starting: urlscan.io"
curl -sG "https://urlscan.io/api/v1/search/" \
  --data-urlencode "q=domain:${DOMAIN}" \
  --data-urlencode "size=10000" \
  | jq -r '.results[]?.page?.domain // empty' \
  | tr '[:upper:]' '[:lower:]' \
  | grep -E "^[a-z0-9.-]+\.${DOMAIN_ESCAPED}$" \
  | sort -u \
  | tee urlscan_subs.txt
printf '%b\n' "${GREEN}[+]${NC} Finished: urlscan.io -> urlscan_subs.txt"





printf '%b\n' "${GREEN}[-]${NC} Merging results -> subdomain.txt"
cat subfinder.txt assetfinder_subs.txt alienvault_subs.txt urlscan_subs.txt webarchive_subs.txt gau_subs.txt crtsh.txt 2>/dev/null \
  | sed '/^[[:space:]]*$/d' \
  | tr '[:upper:]' '[:lower:]' \
  | sort -u \
  > subdomain.txt;
printf '%b\n' "${GREEN}[+]${NC} Finished merge -> subdomain.txt"





printf '%b\n' "${GREEN}[-]${NC} Cleaning temp files"
rm -f subfinder.txt assetfinder_subs.txt alienvault_subs.txt urlscan_subs.txt webarchive_subs.txt crtsh.txt gau_subs.txt;
printf '%b\n' "${GREEN}[+]${NC} Finished cleanup"


printf '%b\n' "${GREEN}[-]${NC} Starting: dnsx (DNS resolve filter) -> resolved_subs.txt"
dnsx -l subdomain.txt -silent -o resolved_subs.txt;
printf '%b\n' "${GREEN}[+]${NC} Finished: dnsx -> resolved_subs.txt"


printf '%b\n' "${GREEN}[-]${NC} Starting: httpx (live check) -> live-subs.txt"
httpx -l resolved_subs.txt -o live-subs.txt;
httpx -l resolved_subs.txt -title -status-code -ip -o httpx_results.txt;

printf '%b\n' "${GREEN}[+]${NC} Finished: httpx -> live-subs.txt"


echo "[✓] Done."
echo "    - subdomain.txt      ($(wc -l < subdomain.txt 2>/dev/null || echo 0) lines)"
echo "    - resolved_subs.txt  ($(wc -l < resolved_subs.txt 2>/dev/null || echo 0) lines)"
echo "    - live-subs.txt      ($(wc -l < live-subs.txt 2>/dev/null || echo 0) lines)"
echo "    - httpx_results.txt  ($(wc -l < httpx_results.txt 2>/dev/null || echo 0) lines)"
