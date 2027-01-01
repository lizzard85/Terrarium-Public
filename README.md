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

## Notice when the server is down

Terrarium tells when something on the server goes wrong, but not when the whole server is down. Let a service outside do that:

1. Make a check at a service for heartbeats, such as [Healthchecks.io](https://healthchecks.io), with a period of 1 minute and a grace time of
   5 minutes. An update or a reboot is then normally over before there is an alert.
2. Choose there where the alert is sent. Not in a program that runs on the same server.
3. Paste the check's URL under **Monitoring → Notifications → Heartbeat** in Terrarium. Any `https` address that is called with GET works.

Terrarium calls it every minute, and only while its agent on the server answers too. It does not find that visitors are kept out by the
firewall, nginx or DNS while the server itself can reach the internet: for that, let an uptime service ask `/api/health` on Terrarium's address.

## Check the server

**System → Server → Terrarium Doctor** compares the server with what Terrarium expects, every night and when you press **Run now**. It only reports:
each finding says what was expected, what is there, and what you can do. What could not be checked is said, and does not count as fine.

It also looks up Terrarium's own packages and the Node.js versions on the server at [OSV](https://osv.dev), and tells about known vulnerabilities in them.
The packages of each project are checked every night too, and shown with the project.

**Server logins** in the same place lists the users, sudo rules and SSH keys that give access to the server. Approve those you know after the
installation. A new one then sends a message within about an hour. Someone who already is root can hide from it, so it is an alarm and not a proof.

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
