#!/bin/bash

# Vivaldi Browser Installation/Update Script for Debian 13
# This script checks if Vivaldi is installed, updates if needed, or installs if not present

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

# Add Vivaldi repository
add_vivaldi_repo() {
    print_status "Adding Vivaldi repository..."
    
    # Download and add GPG key
    if ! wget -qO- https://repo.vivaldi.com/archive/linux_signing_key.pub | sudo gpg --dearmor -o /usr/share/keyrings/vivaldi-browser.gpg; then
        print_error "Failed to add Vivaldi GPG key"
        exit 1
    fi
    
    # Add repository
    echo "deb [signed-by=/usr/share/keyrings/vivaldi-browser.gpg arch=$(dpkg --print-architecture)] https://repo.vivaldi.com/archive/deb/ stable main" | sudo tee /etc/apt/sources.list.d/vivaldi-archive.list > /dev/null
    
    # Update package list
    if ! sudo apt update; then
        print_error "Failed to update package list"
        exit 1
    fi
    
    print_success "Vivaldi repository added successfully"
}

# Check if Vivaldi is installed
is_vivaldi_installed() {
    if dpkg -l | grep -q "^ii.*vivaldi-stable"; then
        return 0  # Installed
    else
        return 1  # Not installed
    fi
}

# Get installed Vivaldi version
get_installed_version() {
    if is_vivaldi_installed; then
        dpkg -l | grep "vivaldi-stable" | awk '{print $3}'
    else
        echo "Not installed"
    fi
}

# Get available Vivaldi version
get_available_version() {
    apt-cache policy vivaldi-stable | grep "Candidate:" | awk '{print $2}'
}

# Install Vivaldi
install_vivaldi() {
    print_status "Installing Vivaldi browser..."
    
    if ! sudo apt install -y vivaldi-stable; then
        print_error "Failed to install Vivaldi"
        exit 1
    fi
    
    print_success "Vivaldi browser installed successfully"
}

# Update Vivaldi
update_vivaldi() {
    print_status "Updating Vivaldi browser..."
    
    if ! sudo apt upgrade -y vivaldi-stable; then
        print_error "Failed to update Vivaldi"
        exit 1
    fi
    
    print_success "Vivaldi browser updated successfully"
}

# Main function
main() {
    print_status "Vivaldi Browser Installation/Update Script"
    print_status "=========================================="
    
    # Perform checks
    check_root
    check_sudo
    
    # Check if Vivaldi repository exists
    if [ ! -f /etc/apt/sources.list.d/vivaldi-archive.list ]; then
        print_status "Vivaldi repository not found. Adding repository..."
        add_vivaldi_repo
    else
        print_status "Vivaldi repository already exists. Updating package list..."
        sudo apt update
    fi
    
    # Check installation status
    if is_vivaldi_installed; then
        installed_version=$(get_installed_version)
        available_version=$(get_available_version)
        
        print_status "Vivaldi is currently installed (version: $installed_version)"
        print_status "Available version: $available_version"
        
        if [ "$installed_version" = "$available_version" ]; then
            print_success "Vivaldi is already up to date"
            exit 0
        else
            print_status "Update available: $installed_version -> $available_version"
            update_vivaldi
        fi
    else
        print_status "Vivaldi is not installed"
        available_version=$(get_available_version)
        
        if [ -z "$available_version" ] || [ "$available_version" = "(none)" ]; then
            print_error "Vivaldi package not available in repositories"
            exit 1
        fi
        
        print_status "Available version: $available_version"
        install_vivaldi
    fi
    
    # Verify installation
    if is_vivaldi_installed; then
        final_version=$(get_installed_version)
        print_success "Operation completed successfully"
        print_status "Vivaldi version $final_version is now installed"
        print_status "You can launch Vivaldi from the applications menu or by running 'vivaldi' in terminal"
    else
        print_error "Installation verification failed"
        exit 1
    fi
}

# Run main function
main "$@"