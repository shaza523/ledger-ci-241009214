#!/bin/bash

set -euo pipefail

INPUT_DIR="batches"

for file in "$INPUT_DIR"/*.csv; do
    [ -f "$file" ] || continue

    echo "Checking $file"

    line_number=1

    while IFS=, read -r tx_id category status amount
    do
        if [ "$line_number" -eq 1 ]; then
            if [[ "$tx_id,$category,$status,$amount" != "tx_id,category,status,amount" ]]; then
                echo "ERROR: Invalid header in $file"
                exit 1
            fi
        else
            if [[ -z "$tx_id" || -z "$category" ]]; then
                echo "ERROR: Missing transaction data in $file"
                exit 1
            fi

            if ! [[ "$amount" =~ ^[0-9]+$ ]]; then
                echo "ERROR: Invalid amount in $file"
                exit 1
            fi

            if [[ "$status" != "APPROVED" && "$status" != "DECLINED" && "$status" != "FLAGGED" ]]; then
                echo "ERROR: Invalid status in $file"
                exit 1
            fi
        fi

        ((line_number+=1))
    done < "$file"
done

echo "All CSV batches are valid."
