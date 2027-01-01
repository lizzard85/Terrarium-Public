# Changelog

What changed in each release of Terrarium, newest first. Terrarium shows the part that is new under System → Updates before
an update, and all of it under System → Changelog.

For agents that write projects: look here for what a project can now use, and for workarounds it no longer needs.

## Next release

## v1.7.0 (2027-01-01)

- Terrarium checks the packages of every running version for new known vulnerabilities each night, without a deploy. You get a message about new high
  and critical ones, and they are shown under **Needs attention**, on the **Deploys** tab and through MCP. The message follows the choice for failed deploys.
- npm packages with known vulnerabilities are shown by name after the first nightly check, and not only counted. For .NET, the runtime that is published with the project is checked too.
- Terrarium Doctor also checks Terrarium's own packages and the Node.js versions on the server for known vulnerabilities, and tells admins about new high and critical ones.
- An update of Terrarium no longer fails when a vulnerability has become known in one of its own packages.
- The names and versions of the packages are sent to osv.dev, and nothing else about the project.

## v1.6.1 (2027-01-01)

- A job with a schedule whose timer is stopped says so on its page and through MCP, and no longer "No schedule".
- Saving a job's schedule no longer starts the job at once. It waits for its next time.

## v1.6.0 (2027-01-01)

- Terrarium tells when a job should have run but never started: in a message, on the project list, and through MCP. Until now only a run that failed was noticed.
- The menu shows how many things need attention: under Projects what its list says, under Issues those that are due, and under System what is wrong with the server or its backups. Red is an error, yellow a warning.
- The tabs under System show the same numbers, so you can see where to look.

## v1.5.1 (2027-01-01)

- All pages that refresh by themselves wait while their tab is hidden, and never ask again before the last answer has come.
- Terrarium Doctor writes sizes as the rest of Terrarium does: MB and GB of 1000.
- The browser asks before you close the tab while a backup is being uploaded.
- A log that is being written no longer jumps to the end when you have scrolled up in it, also for updates of Terrarium and Ubuntu.

## v1.5.0 (2027-01-01)

- Terrarium Doctor shows projects that should be deployed again to get all of Terrarium's protection as one note, and not one for each.
- `get_monitoring` tells an admin's token when nobody has approved the server logins yet.
- `get_project_diagnostics` tells about critical and high known vulnerabilities in the packages of the version that runs, as **Needs attention** does.
- Choose how dates and numbers are written under **Your account**, **Formats**: 1 Jan 2027, 22:00, 01.01.2027 22:00 or 2027-01-01 22:00, and 1.234,5 or
  1,234.5. Until now they followed the language of the browser. The clock always has 24 hours, also where you type a time.

## v1.4.0 (2026-12-31)

- **Terrarium Doctor** under **System → Server** compares the server with what Terrarium expects: projects, Linux users and folders, services and
  timers, memory limits that are really used, firewall, nginx, certificates, MySQL, last night's backups and what was left behind. It says what was expected, what
  is there and what to do. It repairs nothing. It runs every night, after an update and with **Run now**.
- **Server logins** in the same place lists who can log in to the server or become root: users with a shell, others with UID 0, sudo and SSH keys.
  Approve those you know once. It is looked at every hour, and a new one sends a message. **Do this after the update:** until someone has approved
  the list, nothing is told.
- New warnings from both send a message to admins who chose messages about the server. An admin's MCP token for all projects sees Terrarium Doctor's report in `get_monitoring`.

## v1.3.2 (2026-12-31)

- Long log lines are shown: until now a line over 4 KB, such as an exception with its stack trace on one line, was only shown as "A line too
  long to show". The first 4,000 characters are shown, also of lines written before this update.
- MCP shows more of each log line when there are few of them, and `get_project_diagnostics` shows the innermost exception of an error.

## v1.3.1 (2026-12-31)

- `get_project_diagnostics` shows more of each error, tells about lines that were too long for the log instead of listing them as an error,
  counts a MySQL database once, and says that a job's use is not measured.

## v1.3.0 (2026-12-31)

- MCP has a new tool, `get_project_diagnostics`: one short answer to begin with when something is wrong with a project. It has what is wrong now,
  the errors of the last day, which versions to compare, what was changed since the last one that worked, and what the project uses compared
  with the week before.

## v1.2.0 (2026-12-31)

- Heartbeat: Terrarium can call a URL outside the server every minute, so a service such as Healthchecks.io alerts you when the whole server
  is down. Set it up under Monitoring → Notifications (admins only). MCP's `get_monitoring` without a project says how it goes, for an admin's
  token for all projects.

## v1.1.5 (2026-12-31)

- The documentation for agents says all of how issues work: types, priorities and statuses, how to write things to try as check boxes, what to
  do when a test fails, lists for things that are not projects here, and how to move tasks from a file such as `TODO.md` to issues.

## v1.1.4 (2026-12-31)

- The message about an issue that is due has a link to it. It needs that the panel has an address of its own.

## v1.1.3 (2026-12-31)

- The search for issues finds them by number while you type it: `T-` shows all, and `T-1` those that begin with it.

## v1.1.2 (2026-12-31)

- A message in your notification channel at 08:00 on the day an issue is due, or when your quiet hours end if that is later. It is on for
  everyone with a channel, and can be turned off under Monitoring → Notifications, or for one project.

## v1.1.1 (2026-12-31)

- Write `Fixes T-12` in a commit, and the issue shows which version it was released in once that version is deployed. The deploy shows the
  issues it fixed. The issue's status stays as it is.
- Issues can have a due date, for work that has to wait until something has run for a while. Filter by *Due now*, or ask an agent to look at
  what is due.
- Check boxes in an issue's description and comments can be ticked without editing the text. Write them as `- [ ] something`.

## v1.1.0 (2026-12-31)

- Issues: bugs, features and todos for all your projects in one place, and on each project's Issues tab, with type, priority, status, comments
  and history. *To test* is for what is made and waits for you to try it.
- An issue list can also be for something that is not a project here, such as a desktop program or an idea. A new project with the same short
  name takes over the list, and a list can be linked to a project by hand. When a project is deleted its issues stay.
- Agents can read issues over MCP. A new token with **Manage issues** can also create, change and comment on them. Tokens made before still
  only read. They are now called access tokens.

## v1.0.1 (2026-12-30)

- The charts on a project's Overview and on Monitoring are at most two to a row, and no longer move when the pointer is over Memory.

## v1.0.0 (2026-12-30)

- An import into `app.db` no longer takes a file of that name that is not a SQLite database for a new one, so a failed import cannot
  delete it.
- The SQL manager's open tabs and its history of statements are removed from the browser when you log out, when the login ends,
  and when someone else logs in there.
- Access to a MySQL database from another computer goes when the Terrarium user who added it is deleted. If removing it fails, as when
  the project is busy or MySQL is not answering, Terrarium tries again every ten minutes, also for access that was left behind before.
- A project's logs, its out-of-memory notice and the admins' activity log leave out what an earlier project with the same short
  name wrote or did.
- One person can have at most 10 query tabs open in the SQL manager at once, of the server's 20, so a guest cannot take them all.
- MCP answers give why a deploy, run or incident failed, and the names of steps, on their own `| ` lines, as all text a project wrote.
- git fetches and unpacks a project's code without root's powers: it can only write in the project's copy of the repository.
- Builds of all projects share three quarters of the server's memory together, not each, so two at once cannot take it all.
- While the panel can be reached on the server's IP address, http:// is sent on to https:// on that address, whatever name was asked for.
- A folder takes at most 2,000 files that were started but not yet uploaded.
- An upload to the data folder is checked against the disk limit as the folder is at that moment, not as it was last measured.
- Changing the address or the key id of an S3 off-site copy asks for the secret access key again.
- Tokens that have expired no longer count towards the 20 each person may have.
- A value made secret after a deploy is hidden in that deploy's log too.
- MySQL takes up to 150 connections instead of 60, so two busy projects cannot use them all. Also on servers where MySQL was
  installed before.
- Terrarium refuses stored MySQL settings that were changed by hand, such as in a backup, before anything in them is run.
- The faintest text in the UI, such as hints and the version in the menu, has more contrast and is easier to read.
- Known vulnerabilities in the packages a build installed, as NuGet and npm report them, are shown with the deploy on the
  Deploys tab and in `get_deploy`. High and critical ones in the version that runs are under Needs attention. `npm ci` now audits.
- After a change of addresses or who may visit, nginx's old workers stop within an hour, also when a connection to them is still open.
  A request that takes longer than an hour across such a change is cut off.
- An import refuses a MySQL dump in `big5`, `cp932`, `gbk`, `sjis` or `gb18030`, with the SQL mode `NO_BACKSLASH_ESCAPES` or
  `ANSI_QUOTES`, or with a mysql command such as `\C` outside a string. A file to import may be at most the project's disk quota.
- Off-site backups over SFTP only go to public addresses, as S3 does: a server on a private or local address is refused.
- A person's MySQL password is no longer kept on the server, only MySQL's hash of it. Passwords kept by an earlier version
  are replaced by their hashes when the agent starts. They still work, also after a restore on another server.
- Use of a read-only token is in the activity log, with the token's name and address: at once from a new address,
  otherwise once an hour.
- A reset of a login, by a reset link or `sudo terrarium reset-login`, also revokes the user's read-only tokens.
- A version whose code is more than 4 GB unpacked is not deployed, so a repository cannot fill the disk.
- Builds and the other steps of a deploy can no longer listen on another project's port, as the project itself could not.
- Projects and builds may only make the system calls an ordinary service makes (`@system-service` and `@sandbox`);
  others fail with `EPERM`. .NET, Node.js, npm, git and sqlite3 are tried with it. Used from each project's next deploy.
- A build no longer gets the secret variables, nor the MySQL database's: package install scripts cannot read them. The
  program still gets all of them when it runs. A build that needed a secret must read it at run time instead.
## v0.38.3 (2026-12-27)

- Zooming in on a chart more than once no longer adds an extra uptime strip on the project's Overview.

## v0.38.2 (2026-12-27)

- System → Server → Ubuntu says which updates are installed already and only wait for a restart, and which are not installed yet:
  install those first, so one restart is enough.
- `get_project` says when a project last started, so an agent can see whether a setting that counts from the next start is used.
- The texts in the UI and in Terrarium's own messages use the usual technical terms, and explain less: *Active sessions*, *Revoke*,
  *Reboot required*, *Health check path*, *Root directory*, *Memory limit*, *Disk quota*, *Basic auth*, *Bearer token*, *Public paths*,
  *Schedule*, *Manual*, *Off-site backup*, *Retention*, *I/O wait* and so on. Nothing moved, but some labels have new names.
- Health incidents say *Health check /health returned 503.* instead of *It answers 503 at /health.*

## v0.38.1 (2026-12-27)

- System → Server → MySQL: on a server that had MySQL before, the buffer pool list shows the size MySQL uses now, *As it is
  now: 128 MB*, so choosing *Suits the server* can be saved. Before, it looked chosen already and could not be saved.
- `get_project` and `CONNECT-CLAUDE.md` list everything the MCP tools can read now: settings, disk use, MySQL, backups, health
  checks, measurements and activity.

## v0.38.0 (2026-12-27)

- A project's settings have a new part, **Settings → Performance**: *Memory* and *Disk* moved there from General, and a .NET
  project can choose its **garbage collection** there: Workstation (less memory, as before) or Server (faster when busy). A
  project that set the variable `DOTNET_gcServer` itself can delete it and use the choice instead.
- A lower memory limit is refused only when the program's own memory does not fit; its file cache is given back.
- **MySQL's buffer pool** fits the server: a new installation gets an eighth of its memory, down to a power of two (128 MB to 4 GB) instead of 128 MB. An
  existing server keeps 128 MB until an admin chooses under **System → Server → MySQL**, which restarts MySQL at once. The panel
  shows how full the pool is and how many reads it finds in memory, and `get_project` says the same for a project with MySQL.
- `get_project` shows a project's MySQL database and its size.
- **System → Server warns about what slows the projects down**, often put there by the provider: a job that empties the
  kernel's file cache (`drop_caches`), or one that trims the disk (`fstrim`) more often than once a week. It shows the
  command that turns it off; Terrarium only reads these files and never changes them.
- Numbers with decimals in the MCP tools always use a point.
- A project's memory is shown in two parts, on its Overview and in MCP: the program's own, and its **file cache** (parts of its
  files kept in memory, which the server gives back first). The memory chart shows the limit too.
- Monitoring has a **1 hour** range, and every chart can be zoomed: drag across it to look closer, **Reset zoom** to go back. All
  the charts on the page follow.
- MCP `get_project` also tells a project's settings, what it keeps on the disk by part, its backups, what its health address said
  last, a job's schedule and arguments, how often a service was started again after it stopped by itself, and who may visit its
  addresses and its redirects. The new tool `get_activity` gives the project's activity log, and the API has it under
  `/api/v1/projects/{name}/activity`.

## v0.37.0 (2026-12-27)

- **Monitoring** shows what the server and each project read from and write to the disk, beside the time spent waiting for
  it. A project that was running when the server was updated counts all its writes after its next start or deploy.
- MCP has a new tool, `get_monitoring`: a project's measurements by the minute or the hour, with its highest minutes, or one
  line for each project to find which one was busy. The API has the same under `/api/v1/projects/{name}/metrics`.

## v0.36.2 (2026-12-27)

- A project's addresses have their own tab, **DNS** (*DNS records*), and their lock, headers and redirects another, **Headers**
  (*Response headers*, *Access control*, *Redirects*). *Request logging* (was *Log of visits*) is under Settings → General.
  Old links to Settings → Addresses go to DNS.
- Settings → Deployment: *New tags* is now *Auto deploy*, and *Folder* is *Installation directory*.
- Settings → Sharing is now **Settings → Users**. It shows the *Activity log* first, with *Invite user* and *Transfer ownership* beside it, and speaks of
  invitations: Invite, Accept, Decline and Withdraw.
- A static site's *Large files* moved from Settings → Deployment to **Files**, beside Disk.

## v0.36.1 (2026-12-26)

- Add an app: the app's short name no longer has to start with the project's. A long project name is shortened to its first letters in the suggestion (`pwt-site`), and the whole short name can be changed.

## v0.36.0 (2026-12-26)

- nginx keeps the connections to a project open for the next request, instead of making a new one for each.
- **Monitoring** shows how much of the time the server and each project wait for the disk, beside CPU and memory.

## v0.35.2 (2026-12-26)

- **Files → Disk** counts again at once after a deploy or a backup, instead of showing what it counted up to 5 minutes before.

## v0.35.1 (2026-12-26)

- The copies of the database made before each deploy are kept for the last 3 deploys instead of 10, and **Files → Disk** shows
  them as their own part, "Copies before deploys". They were counted under Backups before, but not listed there.

## v0.35.0 (2026-12-26)

- **Files → Disk** shows what a project and its apps keep on the disk: databases, other data, cache, temporary files, site
  files, backups and kept versions, and how much of it counts towards the disk limit. **Clear cache** moved there from Settings.
- Builds, jobs and backups read and write the disk at idle priority, so a running site goes first. (The weight they had did
  nothing with the disk schedulers most servers use.)

## v0.34.0 (2026-12-26)

- Giving a project away asks for your password and a code from the authenticator app, as making a token does.
- The SQL manager opens SQLite databases in SQLite's defensive mode: `PRAGMA writable_schema` and `fts3_tokenizer()` with two
  arguments are refused there. A project's own code is not changed by this.
- A MySQL export from the SQL manager is read into a file on the server first, as SQLite is. A slow or stopped download no longer
  keeps the tables locked, so a deploy that changes them does not wait for it.
- The activity log notes changes made with `WITH … DELETE` and MySQL's `EXPLAIN ANALYZE` in the SQL manager too. Explain
  shows plans for SELECT, INSERT, UPDATE and DELETE only.
- Saved SQL can be at most 1 MB a file and 10 MB for a project.
- A look at an import file, or a download from Files, that is given up stops on the server at once. Before, it could go on
  for hours.
- Deleting a database file that was uploaded for import is in the activity log. A new file cannot be uploaded while an
  import runs.
- A project, and its build, can no longer listen on MySQL's ports (3306, 33060) or Terrarium's health port (5100), also
  not while they restart. Before, it could answer in MySQL's place and see the passwords people send through the tunnel.
- Removing a person's access to MySQL also ends the open tunnels to the server, so theirs does not stay open. Others' programs
  connect again by themselves. A tunnel key can no longer forward the other way (`ssh -R`), also if the server's own SSH settings
  would allow it, and tunnels stop working if those settings change so they come before Terrarium's.
- Access to MySQL from another computer that a guest gave themselves goes when the project is no longer shared with them, or
  only its database is. The owner's goes when they give the project away. The Database tab shows who added each one; those
  added before this release show no name and stay.
- Read tokens: all of a user's tokens together can make 120 requests a minute (it was each token). Wrong passwords no longer
  stop a user's tokens for 15 minutes; only an admin's lock does. "All projects" for a token is called "All you can see", as it
  also covers projects shared with you.
- MCP: text a project wrote can no longer start a line of its own with Unicode line separators, and `since` far back means a
  year back instead of an error.
- Server restore: a copy is only opened if it was really locked with the key; one that is not locked, from outside
  `/var/backups/terrarium`, needs a yes first. The key is no longer shown while it is typed.
- Backups: only the project's owner can delete them; guests can still make, download and restore them. Backups made or
  uploaded by hand count towards the project's disk limit (without a limit, at most 10 are kept). A restore that unpacks to
  more than the server's disk has room for is stopped before anything is changed.
- Address headers: `Content-Security-Policy` (and `-Report-Only`) can be set, and values can hold single quotes.
- **Clear cache** under Settings → General → Disk shows what a project keeps in its cache, and empties it. The cache now counts
  towards the project's disk limit. Everything in `CACHE_DIR` (and `HOME`) must be safe to delete at any time, also while it runs.
- A deploy is stopped when the server's disk gets almost full while it builds or unpacks the repository.
- Projects and builds get a `/dev/shm` of their own (at most a quarter of the memory), and no longer share it with other
  projects. Builds and jobs give way first when the server runs out of memory.
- A static site built with Node.js: the folder it is served from (and Settings → Folder) must be a folder of the build, not a
  link; a deploy where it is a link fails.
- The panel's login cookie can no longer be set by a project on another name under the same domain. Everyone is signed out
  once after this update.
- Off-site copies: what is read back from the storage has a size limit.
- Removing a guest says that users and tokens they made on the addresses stay.

## v0.33.1 (2026-12-26)

- Add an app makes the short name from the name, as New project does, and says how many characters there is room for.
- The "Only data, for apps" checkbox stands beside its text.

## v0.33.0 (2026-12-26)

- A changelog: System → Updates shows what is new before you update, and System → Changelog shows every release.

## v0.32.0 (2026-12-26)

- Each project has a Logs tab: the Logs page, but only for the project and its apps. "Search and follow" on the overview goes there.
- The project list no longer has a "Needs attention" box. A status by the heading says "All good", "Needs attention" or
  "Something is wrong", and what needs attention is shown in a bar above the list.

## v0.31.0 (2026-12-26)

- A project can have more apps: a website, a service and a job, each from its own repository, that share the project's data,
  database, backups, sharing and variables. A new project can hold only data, for apps. See "A project with more apps" in
  PROJECTS.md.
- An app gets its project's variables, and its own win.
- A failed deploy of one app only puts the database back if its structure changed, and then stops the other apps while it does.
- Backups, restores and imports stop and start all the apps of a project.
- The read-only API and MCP say which project an app belongs to, and a token for a project also sees its apps.

## v0.30.0 (2026-12-26)

- Services: .NET programs that run all the time without an address, such as a bot. They are known by
  `Sdk="Microsoft.NET.Sdk.Worker"`.
- Edit as SQL on a MySQL view puts each clause and column on a line of its own.

## v0.29.0 (2026-12-23)

- Several users. A project can be shared with another user, for the whole project or only its database.
- .NET projects log one line per message, with its level (`Logging__Console__FormatterName=systemd` is set by Terrarium, so a
  project no longer needs it as a variable).

## v0.28.0 (2026-12-20)

- SQL manager: selected text can be seen, and a view is changed in one go.

## v0.27.4 (2026-12-20)

- A database can be imported from SQL Server (a `.bacpac` file) or from a MySQL dump.

## v0.27.3 (2026-12-20)

- Small fixes.

## v0.27.2 (2026-12-20)

- SQL manager: queries and snippets can be saved, and parameters such as `@id` are asked for.
- SQL manager: rows are fetched again after a change in another tab, and MySQL's types are known.

## v0.27.1 (2026-12-20)

- SQL manager: the structure of tables can be changed, and tables can be exported.

## v0.27.0 (2026-12-20)

- The SQL manager: work in a project's databases in a window of its own.

## v0.26.0 (2026-12-20)

- The project list shows what kind each project is, and projects can be sorted into groups.

## v0.25.0 (2026-12-18)

- Jobs can be given arguments, by hand and by their schedule.
- People can reach a project's MySQL database from their own computer.

## v0.24.0 (2026-12-18)

- External backup: copies outside the server every night, to S3 storage or over SFTP, encrypted.
- System has a Backup page, with the local and the external backup together.
- Uploads: drop files anywhere on the page.

## v0.23.0 (2026-12-18)

- MySQL 8.4 for projects that ask for it, each with a database of its own, in backups, restores and moves to another server.
- A read-only API and MCP, with tokens made under Your account, so an agent can read what goes on.
- Address settings: who may visit (a lock), headers and redirects.
- Files can be uploaded and folders made on the Files tab.

## v0.22.0 (2026-12-14)

- Visitors see a page while a project is not running.
- The documentation for projects and the install script are published with each release.

## v0.21.0 (2026-12-14)

- The files a project keeps can be seen, downloaded and deleted.

## v0.20.0 (2026-12-14)

- Ubuntu's updates can be installed and the server restarted from the System page.
- Long pages are divided into tabs.

## v0.19.0 (2026-12-14)

- Terrarium backs itself up, and a new server can be made from a copy.

## v0.18.0 (2026-12-14)

- Each project has a disk limit.
- `terrarium reset-login` on the server, for when a login is lost.
- Logs can be read on a phone.

## v0.17.0 (2026-12-14)

- The password, the authenticator and the recovery codes can be changed, and logins on other devices ended.

## v0.16.1 (2026-12-14)

- The .NET SDK and Node.js are kept up to date.
- A failed deploy or restore goes all the way back.

## v0.16.0 (2026-12-14)

- Projects cannot reach the panel or each other's ports, and npm builds are shut in.
- Notifications to Slack, Telegram and ntfy as well as Discord.
- Faster builds, and how long each step of a deploy took.

## v0.15.0 (2026-12-13)

- Each project has its own memory limit, and Terrarium says when one runs out of memory.
- A domain can show a default page.

## v0.14.0 (2026-12-13)

- New tags can be deployed by themselves.
- A cache folder for what can be made again.

## v0.13.1 (2026-12-13)

- Databases with other names than `app.db` are backed up and restored as databases.

## v0.13.0 (2026-12-13)

- What goes wrong is kept as incidents, and can be told about in Discord.

## v0.12.0 (2026-12-13)

- A project's SQLite databases can be read and changed from the browser, after a backup.
- Terrarium notices when an address cannot be reached through the internet.

## v0.11.0 (2026-12-13)

- Scheduled jobs: .NET console programs that run at chosen times.

## v0.10.0 (2026-12-13)

- Several variables can be imported at once from the text of a `.env` file.

## v0.9.0 (2026-12-13)

- Visits can be left out of nginx's log, and projects know their version (`APP_VERSION`).

## v0.8.0 (2026-12-13)

- Large files for static sites.

## v0.7.0 (2026-12-13)

- A health address per project.

## v0.6.0 (2026-12-13)

- .NET, Node.js and static projects can be deployed, and jobs cancelled.
- Monitoring: numbers for the server and the projects, uptime and charts.
- A Logs page that reads the projects' logs.

## v0.5.0 (2026-12-13)

- The progress of long jobs: steps, a spinner and timers.

## v0.4.0 (2026-12-12)

- Addresses on domains for projects, and a page for domains.
- Nightly backups and backups by hand, restore, upload and download.

## v0.3.0 (2026-12-12)

- Next.js projects are deployed from a tag, with rollback, variables and logs.

## v0.2.0 (2026-12-12)

- Projects: create one, give Terrarium access to its repository, and delete it.

## v0.1.0 (2026-12-12)

- The first release: install script, setup with two-factor login, and updates from the System page.
