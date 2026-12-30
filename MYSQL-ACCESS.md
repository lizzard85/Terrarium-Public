# Reach a project's MySQL database from your computer

You can open a project's MySQL database in MySQL Workbench, DBeaver or another program on your own computer. Someone else can get access
too, also without a login to Terrarium or to the server.

Is the browser enough? Someone with a user in Terrarium can get the SQL manager for one project instead, with nothing to install: the owner
invites them under **Settings → Users**, as *Only the database*. The two are separate, and each is taken away where it was given.

- [How it works](#how-it-works)
- [1. Make an SSH key](#1-make-an-ssh-key) (the person who wants access)
- [2. Give access in Terrarium](#2-give-access-in-terrarium) (whoever manages the project)
- [3. Connect](#3-connect): [MySQL Workbench](#mysql-workbench), [DBeaver](#dbeaver), [any other program](#any-other-program)
- [What you may do](#what-you-may-do)
- [Remove access](#remove-access)
- [When it does not work](#when-it-does-not-work)
- [For whoever runs the server](#for-whoever-runs-the-server)

## How it works

MySQL is not open to the internet. Your program first connects to the server with SSH, and reaches MySQL through that connection: an SSH
tunnel. You need two things, and both are only yours:

| | What it opens | Who makes it |
|---|---|---|
| An SSH key | The tunnel to MySQL. Nothing else: no commands, no files, no other address | You, on your own computer |
| A MySQL user and password | This one project's database | Terrarium |

Nobody has to share the server's own login, and one person can be removed without the others having to change anything.

The tunnel only leads to MySQL, but to all of MySQL on the server: what stops someone there is the MySQL password. So the project's own
password (`MYSQL_PASSWORD`, which the project's code and those it is shared with as a whole project can see) works through anyone's tunnel
too. It is never changed by itself. Keep it as secret as the other variables, and if someone who knows it should no longer get in, make the
project a new MySQL database or ask whoever runs the server.

## 1. Make an SSH key

A key has two halves, in two files. The **private** half stays on your computer, always. The **public** half, in the file that ends with
`.pub`, is not a secret, and is what you send.

**Windows**, in PowerShell or Terminal:

```
ssh-keygen -t ed25519 -f "$HOME\.ssh\terrarium"
Get-Content "$HOME\.ssh\terrarium.pub"
```

**macOS and Linux**, in a terminal:

```
ssh-keygen -t ed25519 -f ~/.ssh/terrarium
cat ~/.ssh/terrarium.pub
```

If it says that the folder `.ssh` does not exist, make it first with `mkdir`. Choose a passphrase when it asks: then a stolen file is
not enough. Your database program asks for it when you connect.

The last command shows one line, which looks like this. Copy all of it, and send it to whoever manages the project:

```
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI…… ann@laptop
```

Have you got a key already? Then you can use that one. Use one key for each computer, and do not copy a private key from one to another.

> Never send the file without `.pub`. If you did, make a new key, and have the old one removed.

## 2. Give access in Terrarium

1. Open the project, and then its **Database** tab. If it has no MySQL database yet, choose **Create a MySQL database** first.
2. Under **SSH tunnel access**, choose **Add access**.
3. Give it a **Label**, such as `ann-laptop`, and paste the public key.
4. Choose **Read-only**, or **Read-write (DML and DDL)**. Choose only reading if that is enough: a wrong `DELETE` is quickly made.
5. Choose **Give access**.

The list shows who added each one. What a guest added goes when the project is no longer shared with them, or only its database is, and
when their Terrarium user is deleted. What the owner added goes when they give the project away. If the project is busy or MySQL is not
answering at that moment, Terrarium tries again every ten minutes until it is gone. Only those with the whole project can give access.

Terrarium shows all the fields for the program, and a password. **The password is only shown this once.** If it is for someone else, send it
in a safe way, such as a password manager, and not in the same message as the rest.

The other fields can be seen again under **How to connect**. A lost password cannot: Terrarium keeps only MySQL's hash of it,
not the password itself. Remove the person, and add them once more.

## 3. Connect

The values are the ones Terrarium showed. `203.0.113.10` and `person_1a2b3c4d` are only examples.

The first time, the program shows the server's **fingerprint** and asks if you trust it. Compare it with **The server's fingerprints** in
Terrarium, under **How to connect**, and only say yes if it is there. If it ever changes later, ask whoever runs the server before you go on.

### MySQL Workbench

1. Choose **+** beside **MySQL Connections**, and write a name for it.
2. Set **Connection Method** to **Standard TCP/IP over SSH**.
3. Fill in:

   | Field | Value |
   |---|---|
   | SSH Hostname | `203.0.113.10`. If the server uses another SSH port than 22, with the port: `203.0.113.10:2222` |
   | SSH Username | `terrarium-tunnel` |
   | SSH Password | Empty |
   | SSH Key File | The private key: the file *without* `.pub`, such as `C:\Users\ann\.ssh\terrarium` |
   | MySQL Hostname | `127.0.0.1` |
   | MySQL Server Port | `3306` |
   | Username | `person_1a2b3c4d` |
   | Password | **Store in Vault**, and paste the password from Terrarium |
   | Default Schema | `terra_myproject` |

4. Choose **Test Connection**.

MySQL Hostname is `127.0.0.1` because it is seen from the server, at the other end of the tunnel. Pages about the server itself, such as
*Server Status* and *Users and Privileges*, do not work: your user only knows its own database.

### DBeaver

1. Make a new connection of the type **MySQL**.
2. On the **Main** tab: Server Host `127.0.0.1`, Port `3306`, Database `terra_myproject`, and the user name and password from Terrarium.
3. On the **SSH** tab, switch the tunnel on: Host/IP `203.0.113.10`, Port `22`, User Name `terrarium-tunnel`, Authentication Method **Public Key**,
   and the private key file. Write the passphrase if the key has one.
4. Choose **Test Connection**. If it says *Public Key Retrieval is not allowed*, set `allowPublicKeyRetrieval` to `true` under **Driver
   properties**. That is safe here, as the connection is inside the tunnel.

### Any other program

If it has SSH tunnels itself, use the same values. If not, open the tunnel yourself and leave the window open:

```
ssh -N -L 3307:127.0.0.1:3306 -i ~/.ssh/terrarium terrarium-tunnel@203.0.113.10
```

It writes nothing when it works. On Windows, the key is `"$HOME\.ssh\terrarium"`. Then connect the program to host `127.0.0.1` and port `3307` on your own
computer, with the user name and password from Terrarium. `Ctrl+C` closes the tunnel.

`-N` is needed: without it, ssh asks for a shell, gets none, and closes again.

## What you may do

| | Only read | Read and change |
|---|---|---|
| See tables and rows, run `SELECT`, see how tables and views are made | Yes | Yes |
| Change rows | No | Yes |
| Make, change and delete tables and indexes | No | Yes |
| Make views, triggers, procedures, functions and events | No | No |
| Other databases, users, files on the server | No | No |

Views, triggers, procedures and events belong to the user who makes them. They would stop working when you are removed, so the project makes
them itself, or someone does it in the **SQL manager** in Terrarium, opened from the **Database** tab, where SQL runs as the project's own
user.

Remember:

- **It is the real database,** the one the project uses right now. There is no undo. Choose **Back up now** on the project's **Backups** tab
  before you change much.
- **The project makes its own tables.** A change you make by hand is not in its code, and the next version may not expect it.
- **At most 10 connections at a time** for each person. An open transaction can make the project wait, so finish with `COMMIT` or `ROLLBACK`.

## Remove access

Choose **Remove** beside the person on the **Database** tab. The MySQL user and the key are gone at once, and connections they have open to the
database are closed. So are all open tunnels to the server, as which one is theirs cannot be told: the others' programs connect again by
themselves. What they made in the database stays.

Deleting the database or the project removes everyone's access to it.

Restoring a backup of the project changes the data, and not who has access. When the whole server is restored on a new one, people keep their
keys and passwords, but the new server has another address and other fingerprints: send them the new values. Who has access is as it was
in the backup of the server that is restored: someone removed by hand after that backup was made has access again, and must be removed
once more. What was added by someone who no longer has the whole project is removed again by itself.

## When it does not work

| What you see | What it is |
|---|---|
| The connection times out | Wrong address or port, or a firewall. Use the server's IP address: its domains may lead to Cloudflare, which does not let SSH through. A company network may block SSH |
| `Permission denied (publickey)` | The server does not know the key. Is it the private half of the key that was pasted in Terrarium? Is the SSH user name `terrarium-tunnel`? |
| The program cannot read the key | Some programs only read some kinds of keys. Workbench cannot read PuTTY's `.ppk` files: export it as an OpenSSH key in PuTTYgen. If it does not take an ed25519 key, make one with `ssh-keygen -t rsa -b 4096` |
| `UNPROTECTED PRIVATE KEY FILE` | Others on your computer can read the file. On macOS and Linux: `chmod 600 ~/.ssh/terrarium` |
| `This account is currently not available` | You asked for a shell, and there is none. Use `-N`, or choose SSH *tunnel* in the program |
| `administratively prohibited` | The tunnel only leads to `127.0.0.1`, port `3306`. Use exactly that as MySQL's address, and not `localhost` or the server's IP address |
| `Access denied for user 'person_…'` | Wrong MySQL password, or the access was removed |
| `… command denied to user` | Your access does not include that. See [What you may do](#what-you-may-do) |
| `max_user_connections` | You have 10 connections open. Close some windows |

## For whoever runs the server

You need nothing from the company that hosts the server, as long as its firewall lets SSH in from more than your own address.

The first time someone gets access, Terrarium:

- makes the user `terrarium-tunnel`, with no password, no home folder and no shell. It is shared by everyone with access; their keys and MySQL
  users are their own
- writes `/etc/ssh/sshd_config.d/60-terrarium-tunnel.conf`. All of it is for that user only: no commands, no terminal, no files, and forwarding
  only to `127.0.0.1:3306`
- writes the public keys to `/etc/ssh/terrarium-tunnel-keys`

Before the new settings are used, Terrarium checks that the SSH server accepts them, that they do what they should, and that they change nothing
for other users. If not, they are removed again, and Terrarium says why. Your own login is never changed. Connections that are open stay open.

- **Only some users may log in?** If your SSH settings have `AllowUsers` or `AllowGroups`, add `terrarium-tunnel` there, run
  `sudo systemctl reload ssh`, and try again.
- **Who connects?** `sudo journalctl -u ssh | grep terrarium-tunnel` shows when, from where, and with which key. The key's fingerprint is under **How
  to connect**. Who was given access, and who was removed, is under **System → Activity**.
- **MySQL's port stays closed.** Do not open 3306 in the firewall: the tunnel does not need it.
