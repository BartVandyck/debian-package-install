# debian-package-install

Automated installation scripts for popular applications on Debian systems.

## Getting Started

### Initial Setup on a New Machine

To clone this repository and get started on a new machine:

```bash
# Clone the repository
git clone https://github.com/yourusername/debian-package-install.git

# Navigate to the project directory
cd debian-package-install

# Make all scripts executable
chmod +x *.sh

# Run all installation scripts
./install-all.sh
```

### Available Scripts

- `bitwarden_install.sh` - Install/update Bitwarden desktop application
- `brave-install.sh` - Install/update Brave browser
- `vivaldi-install.sh` - Install/update Vivaldi browser
- `install-all.sh` - Master script that runs all *-install.sh scripts

### Usage

Run individual scripts:
```bash
./bitwarden_install.sh
./brave-install.sh
./vivaldi-install.sh
```

Or run all scripts at once:
```bash
./install-all.sh
```