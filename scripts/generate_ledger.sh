#!/bin/bash

set -euo pipefail

INPUT_DIR="batches"
OUTPUT_FILE="ledger.txt"
HIGH_VALUE_LIMIT=700

echo "PAYMENT TRANSACTION LEDGER"
echo "=========================="

for file in "$INPUT_DIR"/*.csv; do
    [ -f "$file" ] || continue

    tail -n +2 "$file" | while IFS=, read -r tx_id category status amount
    do
        if [[ "$amount" =~ ^[0-9]+$ ]]; then
            if [ "$amount" -ge "$HIGH_VALUE_LIMIT" ]; then
                echo "$tx_id | $category | $status | $amount | HIGH VALUE"
            else
                echo "$tx_id | $category | $status | $amount | REGULAR"
            fi
        fi
    done
done
