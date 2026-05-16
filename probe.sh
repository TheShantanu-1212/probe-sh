#!/bin/bash

# You can modify these variables according to your use case
FILE="endpoints.conf"
MAX_JOBS=20
CONNECTION_TIMEOUT=3
MAX_TIMEOUT=7

# Don't modify these!
JOB_COUNT=0
CHILD_PIDS=()

if tput setaf 1 &>/dev/null; then
    RED=$(tput setaf 1)
    GREEN=$(tput setaf 2)
    BOLD=$(tput bold)
    RESET=$(tput sgr0)
else
    RED="" GREEN="" BOLD="" RESET=""
fi

cleanup() {
    echo -e "\n\n${BOLD}[!] Script interrupted. Terminating...${RESET}"
    local SIGNAL=$1 
    local EXIT_CODE
    case "$SIGNAL" in
        SIGINT)  EXIT_CODE=130 ;;
        SIGTERM) EXIT_CODE=143 ;;
        *)       EXIT_CODE=1   ;;
    esac

    for PID in "${CHILD_PIDS[@]}"; do
        kill "$PID" 2>/dev/null;
    done

    trap "" SIGTERM
    kill -- -$$ 2>/dev/null
    trap - SIGTERM

    rm -f "$LOCKFILE"

    echo -e "\n${BOLD}Terminated.\n${RESET}"
    exit "$EXIT_CODE"
}

trap 'cleanup SIGINT' SIGINT
trap 'cleanup SIGTERM' SIGTERM

if [[ ! -f "$FILE" ]]; then
    echo -e "\n${RED}${BOLD}ERROR${RESET} '$FILE' not found.\nExiting...\n"
    exit 1
fi

ENDPOINT_COUNT=$(grep -cv '^\s*#\|^\s*$' "$FILE")
echo -e "\n========== [probe] ${BOLD}${ENDPOINT_COUNT} endpoints${RESET} | ${BOLD}${MAX_JOBS} workers${RESET} | $(date +%H:%M:%S) ==========\n"

check_endpoint() {
    local endpoint
    local http_status_code
    endpoint=$1
    http_status_code=$(curl -s -L -o /dev/null -w "%{http_code}" \
            --connect-timeout "$CONNECTION_TIMEOUT" --max-time "$MAX_TIMEOUT" "$endpoint" 2>/dev/null)

    if [[ "$http_status_code" -ge 200 && "$http_status_code" -lt 400 ]]; then
        return 0
    else
        return 1
    fi
}

LOCKFILE=$(mktemp)

while IFS= read -r ENDPOINT || [[ -n "$ENDPOINT" ]]; do
    [[ -z "$ENDPOINT" || "$ENDPOINT" == \#* ]] && continue
    (
        if check_endpoint "$ENDPOINT"; then
            flock "$LOCKFILE" echo -e "- ${GREEN}${BOLD}[UP]${RESET} $ENDPOINT"
        else
            flock "$LOCKFILE" echo -e "- ${RED}${BOLD}[DOWN]${RESET} $ENDPOINT"
        fi
    ) &
    CHILD_PIDS+=($!)
    (( JOB_COUNT++ ))
    
    if (( JOB_COUNT >= MAX_JOBS )); then
        wait -n 2>/dev/null
        (( JOB_COUNT-- ))
    fi
done < "$FILE"

wait
rm -f "$LOCKFILE"
printf "\n\n"