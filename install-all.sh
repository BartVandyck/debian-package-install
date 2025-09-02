#!/bin/bash

set -e

echo "=== Master Installation Script ==="
echo "Finding and executing all *-install.sh scripts..."
echo

install_scripts=($(ls *-install.sh 2>/dev/null | sort))

if [ ${#install_scripts[@]} -eq 0 ]; then
    echo "No *-install.sh scripts found in current directory."
    exit 1
fi

echo "Found ${#install_scripts[@]} installation script(s):"
for script in "${install_scripts[@]}"; do
    echo "  - $script"
done
echo

for script in "${install_scripts[@]}"; do
    if [ -f "$script" ] && [ -x "$script" ]; then
        echo "=== Executing $script ==="
        ./"$script"
        echo "=== Completed $script ==="
        echo
    else
        echo "Warning: $script is not executable or doesn't exist, skipping..."
        echo
    fi
done

echo "=== All installation scripts completed ==="