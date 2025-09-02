#!/bin/bash

# Bitwarden Desktop Installation/Update Script for Debian 13
# This script checks if Bitwarden is installed, updates if needed, or installs if not present

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Variables
BITWARDEN_PACKAGE="bitwarden"
TEMP_DIR="/tmp/bitwarden_install"
INSTALL_DIR="/opt/Bitwarden"
DESKTOP_FILE="/usr/share/applications/bitwarden.desktop"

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

# Check required dependencies
check_dependencies() {
    local deps=("wget" "curl" "jq")
    local missing=()
    
    for dep in "${deps[@]}"; do
        if ! command -v "$dep" &> /dev/null; then
            missing+=("$dep")
        fi
    done
    
    if [ ${#missing[@]} -ne 0 ]; then
        print_status "Installing missing dependencies: ${missing[*]}"
        sudo apt update
        sudo apt install -y "${missing[@]}"
    fi
}

# Check if Bitwarden is installed
is_bitwarden_installed() {
    # Check if installed via dpkg
    if dpkg -l bitwarden 2>/dev/null | grep -q "^ii"; then
        return 0  # Installed via package
    fi
    
    # Check if executable exists
    if [ -f "$INSTALL_DIR/bitwarden" ] || command -v bitwarden &> /dev/null; then
        return 0  # Installed
    else
        return 1  # Not installed
    fi
}

# Get installed Bitwarden version
get_installed_version() {
    if is_bitwarden_installed; then
        # Try multiple possible locations for version info
        local version="Unknown"
        
        # Method 1: Check dpkg if installed as package
        if dpkg -l bitwarden 2>/dev/null | grep -q "^ii"; then
            version=$(dpkg -l bitwarden | grep "^ii" | awk '{print $3}' | sed 's/-.*$//')
        fi
        
        # Method 2: Check the executable version
        if [ "$version" = "Unknown" ] && [ -f "$INSTALL_DIR/bitwarden" ]; then
            version=$("$INSTALL_DIR/bitwarden" --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1 || echo "Unknown")
        fi
        
        # Method 3: Check package.json in resources
        if [ "$version" = "Unknown" ] && [ -f "$INSTALL_DIR/resources/app.asar.unpacked/package.json" ]; then
            version=$(jq -r '.version' "$INSTALL_DIR/resources/app.asar.unpacked/package.json" 2>/dev/null || echo "Unknown")
        fi
        
        # Method 4: Check alternative package.json location
        if [ "$version" = "Unknown" ] && [ -f "$INSTALL_DIR/resources/app/package.json" ]; then
            version=$(jq -r '.version' "$INSTALL_DIR/resources/app/package.json" 2>/dev/null || echo "Unknown")
        fi
        
        echo "$version"
    else
        echo "Not installed"
    fi
}

# Get latest available Bitwarden version from GitHub
get_latest_version() {
    local api_url="https://api.github.com/repos/bitwarden/clients/releases/latest"
    curl -s "$api_url" | jq -r '.tag_name' | sed 's/^desktop-v//' 2>/dev/null || echo "Unknown"
}

# Download and install Bitwarden
install_bitwarden() {
    local version="$1"
    local arch
    
    print_status "Installing Bitwarden desktop client version $version..."
    
    # Determine architecture
    case "$(uname -m)" in
        x86_64) arch="amd64" ;;
        aarch64) arch="arm64" ;;
        *) 
            print_error "Unsupported architecture: $(uname -m)"
            exit 1
            ;;
    esac
    
    # Create temp directory
    mkdir -p "$TEMP_DIR"
    cd "$TEMP_DIR"
    
    # Download URL
    local download_url="https://github.com/bitwarden/clients/releases/download/desktop-v${version}/Bitwarden-${version}-${arch}.deb"
    local deb_file="Bitwarden-${version}-${arch}.deb"
    
    print_status "Downloading Bitwarden from: $download_url"
    
    if ! wget -O "$deb_file" "$download_url"; then
        print_error "Failed to download Bitwarden"
        cleanup_temp
        exit 1
    fi
    
    # Install the package
    print_status "Installing Bitwarden package..."
    if ! sudo dpkg -i "$deb_file"; then
        print_warning "Package installation failed, attempting to fix dependencies..."
        sudo apt-get install -f -y
        if ! sudo dpkg -i "$deb_file"; then
            print_error "Failed to install Bitwarden package"
            cleanup_temp
            exit 1
        fi
    fi
    
    cleanup_temp
    print_success "Bitwarden desktop client installed successfully"
}

# Remove temporary files
cleanup_temp() {
    if [ -d "$TEMP_DIR" ]; then
        rm -rf "$TEMP_DIR"
    fi
}

# Update Bitwarden
update_bitwarden() {
    local new_version="$1"
    print_status "Updating Bitwarden to version $new_version..."
    install_bitwarden "$new_version"
    print_success "Bitwarden updated successfully"
}

# Uninstall existing version
uninstall_bitwarden() {
    print_status "Removing existing Bitwarden installation..."
    
    # Remove via apt if installed as package
    if dpkg -l | grep -q bitwarden; then
        sudo apt remove -y bitwarden || true
    fi
    
    # Clean up any remaining files
    if [ -d "$INSTALL_DIR" ]; then
        sudo rm -rf "$INSTALL_DIR"
    fi
    
    if [ -f "$DESKTOP_FILE" ]; then
        sudo rm -f "$DESKTOP_FILE"
    fi
}

# Create desktop entry if missing
create_desktop_entry() {
    if [ ! -f "$DESKTOP_FILE" ] && [ -f "$INSTALL_DIR/bitwarden" ]; then
        print_status "Creating desktop entry..."
        
        sudo tee "$DESKTOP_FILE" > /dev/null << EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=Bitwarden
Comment=A secure and free password manager for all of your devices.
Exec=/opt/Bitwarden/bitwarden %U
StartupNotify=true
Terminal=false
Icon=/opt/Bitwarden/resources/app/resources/icons/icon.png
Categories=Utility;Security;
MimeType=x-scheme-handler/bitwarden;
EOF
        
        sudo chmod 644 "$DESKTOP_FILE"
        print_success "Desktop entry created"
    fi
}

# Compare versions
version_greater_than() {
    [ "$(printf '%s\n' "$@" | sort -V | head -n1)" != "$1" ]
}

# Main function
main() {
    print_status "Bitwarden Desktop Installation/Update Script"
    print_status "============================================"
    
    # Perform checks
    check_root
    check_sudo
    check_dependencies
    
    # Get version information
    latest_version=$(get_latest_version)
    
    if [ "$latest_version" = "Unknown" ]; then
        print_error "Failed to fetch latest version information"
        exit 1
    fi
    
    print_status "Latest available version: $latest_version"
    
    # Check installation status
    if is_bitwarden_installed; then
        installed_version=$(get_installed_version)
        print_status "Bitwarden is currently installed (version: $installed_version)"
        
        if [ "$installed_version" = "Unknown" ]; then
            print_warning "Cannot determine installed version. Checking if Bitwarden is working..."
            
            # Try to get version by running the application
            if command -v bitwarden &> /dev/null; then
                test_version=$(timeout 10s bitwarden --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1 || echo "Unknown")
                if [ "$test_version" != "Unknown" ]; then
                    installed_version="$test_version"
                    print_status "Detected version through executable: $installed_version"
                fi
            fi
            
            # If still unknown, offer to reinstall
            if [ "$installed_version" = "Unknown" ]; then
                print_warning "Cannot determine version, but Bitwarden appears to be installed."
                print_status "Assuming current installation and checking for updates..."
                # Don't reinstall automatically, just check if update is available
                if version_greater_than "$latest_version" "0.0.0"; then
                    print_status "Installing/updating to latest version: $latest_version"
                    install_bitwarden "$latest_version"
                fi
            fi
        elif [ "$installed_version" = "$latest_version" ]; then
            print_success "Bitwarden is already up to date"
            create_desktop_entry
            exit 0
        elif version_greater_than "$latest_version" "$installed_version"; then
            print_status "Update available: $installed_version -> $latest_version"
            update_bitwarden "$latest_version"
        else
            print_success "Installed version ($installed_version) is newer than or equal to latest release"
            create_desktop_entry
            exit 0
        fi
    else
        print_status "Bitwarden is not installed"
        install_bitwarden "$latest_version"
    fi
    
    # Create desktop entry
    create_desktop_entry
    
    # Verify installation
    if is_bitwarden_installed; then
        final_version=$(get_installed_version)
        print_success "Operation completed successfully"
        print_status "Bitwarden version $final_version is now installed"
        print_status "You can launch Bitwarden from the applications menu or by running 'bitwarden' in terminal"
    else
        print_error "Installation verification failed"
        exit 1
    fi
    
    # Cleanup
    cleanup_temp
}

# Cleanup on script exit
trap cleanup_temp EXIT

# Run main function
main "$@"