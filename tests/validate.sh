
#!/usr/bin/env bash
set -euo pipefail

echo "Starting application validation..."

required_files=(
  "index.html"
  "styles.css"
  "app.js"
  "health.json"
  "Dockerfile"
)

for file in "${required_files[@]}"; do
    if [[ ! -s "$file" ]]; then
        echo "ERROR: $file is missing or empty"
        exit 1
    fi
    echo "PASS: $file exists"
done

python3 -m json.tool health.json > /dev/null

grep -q 'href="styles.css"' index.html
grep -q 'src="app.js"' index.html

echo "PASS: HTML references validated"
echo "PASS: Health JSON validated"
echo "Application validation successful."

