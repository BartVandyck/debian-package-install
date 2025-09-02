#!/bin/bash

# Brave Browser Installation/Update Script for Debian 13
# This script checks if Brave is installed, updates if needed, or installs if not present

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if running as root
check_root() {
    if [[ $EUID -eq 0 ]]; then
        print_error "This script should not be run as root. Please run as a regular user."
        print_status "The script will use sudo when needed for system operations."
        exit 1
    fi
}

# Check if sudo is available
check_sudo() {
    if ! command -v sudo &> /dev/null; then
        print_error "sudo is required but not installed. Please install sudo first."
        exit 1
    fi
}

# Add Brave repository
add_brave_repo() {
    print_status "Adding Brave Browser repository..."
    
    # Install required packages
    if ! dpkg -l | grep -q "apt-transport-https"; then
        print_status "Installing required packages..."
        sudo apt update
        sudo apt install -y apt-transport-https curl
    fi
    
    # Add Brave repository key
    if [ ! -f /usr/share/keyrings/brave-browser-archive-keyring.gpg ]; then
        print_status "Adding Brave repository key..."
        sudo curl -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
    fi
    
    # Add Brave repository
    if [ ! -f /etc/apt/sources.list.d/brave-browser-release.list ]; then
        print_status "Adding Brave repository to sources list..."
        echo "deb [signed-by=/usr/share/keyrings/brave-browser-archive-keyring.gpg] https://brave-browser-apt-release.s3.brave.com/ stable main" | sudo tee /etc/apt/sources.list.d/brave-browser-release.list
        sudo apt update
    fi
}

# Check if Brave is installed
check_brave_installed() {
    if command -v brave-browser &> /dev/null; then
        return 0  # Brave is installed
    else
        return 1  # Brave is not installed
    fi
}

# Get current Brave version
get_brave_version() {
    if check_brave_installed; then
        brave-browser --version 2>/dev/null | grep -oP 'Brave \K[0-9.]+'
    else
        echo "Not installed"
    fi
}

# Install Brave
install_brave() {
    print_status "Installing Brave Browser..."
    sudo apt update
    sudo apt install -y brave-browser
    
    if check_brave_installed; then
        print_success "Brave Browser installed successfully!"
        print_status "Installed version: $(get_brave_version)"
    else
        print_error "Failed to install Brave Browser"
        exit 1
    fi
}

# Update Brave
update_brave() {
    print_status "Updating Brave Browser..."
    sudo apt update
    sudo apt upgrade -y brave-browser
    print_success "Brave Browser updated successfully!"
    print_status "Current version: $(get_brave_version)"
}

# Check for updates
check_for_updates() {
    print_status "Checking for Brave Browser updates..."
    sudo apt update
    
    local available_version
    available_version=$(apt list --upgradable 2>/dev/null | grep brave-browser | awk -F' ' '{print $2}' | cut -d'-' -f1)
    
    if [ -n "$available_version" ]; then
        print_status "Update available: $available_version"
        return 0
    else
        print_status "Brave Browser is up to date"
        return 1
    fi
}

# Main installation/update logic
main() {
    print_status "=== Brave Browser Installation/Update Script ==="
    print_status "Checking system requirements..."
    
    # Check prerequisites
    check_root
    check_sudo
    
    # Add repository
    add_brave_repo
    
    if check_brave_installed; then
        local current_version
        current_version=$(get_brave_version)
        print_status "Brave Browser is already installed (version: $current_version)"
        
        if check_for_updates; then
            read -p "Would you like to update Brave Browser? [y/N]: " -r
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                update_brave
            else
                print_status "Skipping update."
            fi
        fi
    else
        print_status "Brave Browser is not installed"
        read -p "Would you like to install Brave Browser? [Y/n]: " -r
        if [[ $REPLY =~ ^[Nn]$ ]]; then
            print_status "Installation cancelled by user."
            exit 0
        else
            install_brave
        fi
    fi
    
    print_success "Script completed successfully!"
    
    if check_brave_installed; then
        print_status "You can start Brave Browser by running: brave-browser"
        print_status "Or find it in your applications menu"
    fi
}

# Run main function
main "$@"