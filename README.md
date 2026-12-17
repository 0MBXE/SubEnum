# SubEnum

A Bash-based subdomain enumeration tool that combines multiple passive reconnaissance sources to discover subdomains, verify DNS resolution, and identify live HTTP services.

## Requirements

The following tools must be installed:

| Tool | Purpose |
|---|---|
| `subfinder` | Passive subdomain discovery |
| `assetfinder` | Subdomain discovery |
| `jq` | JSON parsing |
| `curl` | HTTP requests to APIs |
| `dnsx` | DNS resolution |
| `httpx` | HTTP probing |
| `gau` | URL discovery |

Additional requirements:
- Bash
- `grep`, `sed`, `sort`, `tee`, `tr`, `cat`, `wc`, `rm`

## Installation

Install the required tools and make sure they are available in your system's PATH.

Clone the repository:

```bash
git clone <repository-url>
cd <repository-name>
```

Make the script executable:

```bash
chmod +x subdomain.sh
```

## Usage

```bash
./subdomain.sh <domain>
```

Example:

```bash
./subdomain.sh example.com
```

## How It Works

The tool follows these steps:

1. **Subdomain Discovery:** Collects subdomains from Subfinder, Assetfinder, AlienVault OTX, Wayback Machine, crt.sh, GAU, and URLScan.
2. **Merging:** Combines all discovered subdomains, removes duplicates, and saves them into `subdomain.txt`.
3. **DNS Resolution:** Uses `dnsx` to identify subdomains with valid DNS records.
4. **Live Detection:** Uses `httpx` to identify accessible HTTP services and collect their titles, status codes, and IP addresses.
5. **Cleanup:** Removes temporary files generated during enumeration.

## Output Files

| File | Description |
|---|---|
| `subdomain.txt` | All discovered subdomains |
| `resolved_subs.txt` | Subdomains with successful DNS resolution |
| `live-subs.txt` | Live HTTP services |
| `httpx_results.txt` | HTTP information, including titles, status codes, and IP addresses |

## Notes

- Some sources may return no results or become temporarily unavailable.
- Results depend on the availability of external APIs and services.
- Only scan domains you own or have explicit permission to assess.