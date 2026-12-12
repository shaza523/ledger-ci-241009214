#!/usr/bin/env bash

failures=0

pass() {
    echo "PASS: $1"
}

fail() {
    echo "FAIL: $1"
    failures=$((failures + 1))
}

# Phase 1: Project Structure
echo "===== Phase 1: Project Structure ====="

for dir in batches scripts tests tests/sample_batches; do
    if [[ -d "$dir" ]]; then
        pass "Directory $dir exists"
    else
        fail "Directory $dir is missing"
    fi
done

if [[ -f tests/expected_output.txt ]]; then
    pass "Expected output file exists"
else
    fail "Expected output file is missing"
fi

# Phase 2: Script Hygiene and Syntax
echo "===== Phase 2: Script Hygiene and Syntax ====="

for script in scripts/*.sh; do
    if [[ ! -f "$script" ]]; then
        fail "No shell scripts found"
        continue
    fi

    if head -n 1 "$script" | grep -Eq '^#!/usr/bin/env bash$|^#!/bin/bash$'; then
        pass "$script has a valid Bash shebang"
    else
        fail "$script has an invalid shebang"
    fi

    if [[ -x "$script" ]]; then
        pass "$script is executable"
    else
        fail "$script is not executable"
    fi

    if bash -n "$script"; then
        pass "$script syntax is valid"
    else
        fail "$script has a syntax error"
    fi
done

# Phase 3: Secret Scan
echo "===== Phase 3: Secret Scan ====="

if grep -rnE --exclude="check_ledger.sh" 'CARD_NUMBER=|CVV=|SECRET_KEY=' batches/ scripts/; then
    fail "Potential sensitive data found"
else
    pass "No sensitive data found"
fi

# Phase 4: CSV Validation
echo "===== Phase 4: CSV Validation ====="

for file in batches/*.csv; do
    if [[ ! -s "$file" ]]; then
        fail "$file is missing or empty"
        continue
    fi

    row_number=0

    while IFS=, read -r tx_id category status amount extra || [[ -n "$tx_id$category$status$amount$extra" ]]; do
        row_number=$((row_number + 1))

        if [[ -z "$tx_id" || -z "$category" || -n "$extra" ]]; then
            fail "$file row $row_number has an invalid number of columns or empty fields"
            continue
        fi

        if [[ ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]]; then
            fail "$file row $row_number has an invalid status"
        fi

        if [[ ! "$amount" =~ ^[0-9]+$ ]] || (( amount <= 0 )); then
            fail "$file row $row_number has an invalid amount"
        fi
    done < "$file"

    pass "$file validation completed"
done

# Phase 5: Functional Test
echo "===== Phase 5: Functional Test ====="

if diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
    pass "Generated report matches expected output"
else
    fail "Generated report does not match expected output"
fi

# Final Result
echo "===== Final Result ====="

if [[ "$failures" -eq 0 ]]; then
    echo "RESULT: ALL CHECKS PASSED!"
    exit 0
else
    echo "RESULT: $failures CHECK(S) FAILED!"
    exit 1
fi
