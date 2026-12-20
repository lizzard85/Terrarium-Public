# Terrarium

A self-hosted control panel for an Ubuntu server: websites, services, jobs, databases and logs from a web interface.

Terrarium is in early development, and its source code is private. This repository holds what a server needs to
install it, and how to make projects for it. Without access to the source repository the script stops before it installs Terrarium.

## Install

You need:

- a fresh Ubuntu 24.04 LTS server (x86_64) with no other sites on it, and SSH access with sudo
- admin access to the source repository, to add the read-only deploy key the script shows you
- a domain on Cloudflare (added in the browser afterwards)

```bash
curl -fsSL https://raw.githubusercontent.com/lizzard85/Terrarium-Public/main/install.sh -o install.sh
sudo bash install.sh
```

The script updates the system, sets up the firewall (SSH, 80 and 443), builds the newest release on the server, and
ends with an address, a certificate fingerprint and a one-time setup code. `bash install.sh --help` lists the options.

## Projects for Terrarium

- [AGENTS.md](AGENTS.md): where a coding agent starts, for a new project or one that has to be moved.
- [PROJECTS.md](PROJECTS.md): what a project needs, what Terrarium gives it, and examples.
- [CONNECT-CLAUDE.md](CONNECT-CLAUDE.md): let Claude Code read deploys, logs and errors by itself, and what you can then ask it for.
- [MYSQL-ACCESS.md](MYSQL-ACCESS.md): reach a project's MySQL database from your own computer, with MySQL Workbench or another program.

They are updated with each release. Keep a clone beside your projects, and pull before you start on one.

## Signed releases

Only releases signed with this key are installed. The script contains it as `RELEASE_KEY`:

```
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBG9lFDkw+9QQZlZriw4c+3myTSGPcUK2PIVhGkcrcSX
SHA256:il6Aku3aii16rnjQQbJpPVI5nQRG6DlHn4IpXAKyBVU
```
