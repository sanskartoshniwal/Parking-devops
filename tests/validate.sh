#!/usr/bin/env bash
set -euo pipefail

required_files=(index.html styles.css app.js health.json Dockerfile)
for file in "${required_files[@]}"; do
  test -s "$file" || { echo "FAIL: missing or empty $file"; exit 1; }
  echo "PASS: $file exists and is not empty"
done

python3 -m json.tool health.json >/dev/null
grep -q 'href="styles.css"' index.html
grep -q 'src="app.js"' index.html
node --check app.js

echo "PASS: JSON, HTML references and JavaScript syntax validated"
