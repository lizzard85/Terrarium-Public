# Making a project ready for Terrarium

What a project needs, and what it can do to work well. Written for developers and for coding agents, who start in
[AGENTS.md](AGENTS.md).

A program that does its work and ends, such as a nightly import, is a **job**. It has no port and no address: skip to
[Jobs](#jobs), which has all its rules in one place.

A program that runs all the time without visitors, such as a Discord bot or a worker that reads a queue, is a **service**. It is
described in [Services](#services).

Programs that work on the same data, such as a website, a bot and a nightly job, are **apps in one project**, each from its own
repository. See [A project with more apps](#a-project-with-more-apps).

## Kinds of project

Recognised from the files, in the repository itself or in a folder of it that is set on the project:

| Kind | Recognised by | Notes |
|---|---|---|
| Next.js | `next` in `package.json` | Prisma migrations are run, with a copy of the database first. |
| Node.js | a `start` script in `package.json` | Must listen on the port in `PORT`. |
| ASP.NET Core | one web project (`Microsoft.NET.Sdk.Web`) | Published with its own runtime, so any .NET version the SDK can build works. |
| .NET service | one project with `<Project Sdk="Microsoft.NET.Sdk.Worker">` and no web project | Runs all the time, without a port or an address. See [Services](#services). |
| .NET console program | one program (`<OutputType>Exe</OutputType>`) and no web project | Runs as a job: at the times you choose, or by hand. |
| Static site, built with Node.js | a `build` script but no server | The site is found in `dist`, `build` or `out`. |
| Static site | `index.html` in the folder, `public`, `site`, `www` or `dist` | Everything there is public, except names that start with a dot. Files too large for git can be uploaded in Terrarium. |

With more than one .NET web project, or more than one .NET program, Terrarium stops and says which it found. Set the folder of the right one
under **Settings → Deployment**.

How they are built and started, in a new folder for every version. The project's own variables are also there while it builds.

| Kind | Commands |
|---|---|
| Next.js | `npm ci --include=dev`, `npm run build`, then `next start`. Not the `standalone` output. |
| Node.js | `npm ci --include=dev`, `npm run build` if there is one, then `npm run start`. |
| ASP.NET Core | `dotnet publish --configuration Release --runtime linux-x64 --self-contained true` |
| .NET service | The same. |
| .NET console program | The same. |
| Static site, built with Node.js | `npm ci --include=dev`, `npm run build`. Without a `404.html`, every unknown address shows the front page, as a single-page app needs. |
| Static site | Nothing. |

With `prisma` and a `prisma/migrations` folder, `prisma migrate deploy` is run while the last version is stopped. Others change the database
themselves when they start. Both get a copy of it first, which is put back if the new version does not start.

## Variables

Set by Terrarium. A variable with the same name under **Variables** on the project wins, except those marked *fixed*.
While a version is built, `APP_VERSION` and `NODE_ENV` are not set, and `CI` is `1`.

| Variable | Is |
|---|---|
| `PORT` | The port to listen on. *Fixed.* |
| `HOST`, `HOSTNAME` | `127.0.0.1`. *Fixed.* |
| `ASPNETCORE_URLS` | The address and port, for ASP.NET Core. *Fixed.* |
| `DATA_DIR` | The folder for everything that must be kept. *Fixed.* |
| `UPLOAD_DIR` | `uploads` in the data folder. Create it if it is not there. |
| `CACHE_DIR` | A folder for what can be made again. Not in the backups, and can be emptied at any time. Create it if it is not there. |
| `DATABASE_URL` | The SQLite database, `app.db` in the data folder, as `file:/…/app.db`. |
| `ConnectionStrings__DefaultConnection`, `ConnectionStrings__Default` | The same database, for .NET: `Data Source=/…/app.db`. |
| `MYSQL_HOST`, `MYSQL_PORT` | Only with a [MySQL database](#mysql): `127.0.0.1` and `3306`. |
| `MYSQL_DATABASE`, `MYSQL_USER`, `MYSQL_PASSWORD` | Only with a MySQL database: its name, the project's user and its password. Secret. |
| `MYSQL_URL` | The same as one address: `mysql://user:password@127.0.0.1:3306/database`. |
| `ConnectionStrings__MySql` | The same for .NET: `Server=127.0.0.1;Port=3306;Database=…;User ID=…;Password=…`. |
| `APP_VERSION` | The tag that is running. |
| `NODE_ENV` | `production` |
| `ASPNETCORE_FORWARDEDHEADERS_ENABLED` | `true`, so ASP.NET Core sees the visitor's address and `https`, and not nginx. |
| `HOME`, `PATH` | A folder of the project's own, and where Node.js and .NET are. *Fixed.* |
| `DOTNET_gcServer`, `DOTNET_NOLOGO`, `DOTNET_CLI_TELEMETRY_OPTOUT`, `NEXT_TELEMETRY_DISABLED`, `npm_config_update_notifier` | Less memory, and no messages or reports from the tools. A busy .NET app can answer faster with server garbage collection, for more memory: choose it under **Settings → Performance** (a variable `DOTNET_gcServer` of its own wins over the choice). |
| `Logging__Console__FormatterName` | `systemd` for .NET: each log message on one line, and warnings and errors marked as such in the log. |

The variables of a MySQL database are secret, like the project's own secret variables: they are never shown, and are hidden in logs.

## Must

For everything that runs all the time:

- **Be tagged.** Terrarium deploys git tags: `git tag v1.0.0 && git push origin v1.0.0`. After the first deploy, new tags are
  deployed by themselves within a few minutes, unless that is turned off under **Settings → Deployment**. The numbers must go
  up, and what is before them must stay the same: after `v1.2.0` comes `v1.2.1`, and after `deploy-2026-05-01-1` comes
  `deploy-2026-05-01-2`. A tag with letters after the numbers, such as `v2.0.0-beta`, is only deployed by hand.
- **Listen on `127.0.0.1` and the port in `PORT`.** Not for static sites, which Terrarium serves itself. ASP.NET Core
  needs nothing: it gets `ASPNETCORE_URLS`. nginx keeps a connection to it open for up to 4 seconds after a request, for
  the next one: keep a quiet connection open longer than that (ASP.NET Core and Node do by themselves), or send
  `Connection: close`.
- **Clean up what is not needed.** A project may keep 10 GB in its data folder and `/tmp`, unless another limit is chosen under
  **Settings → Performance**; the cache counts too. **Files → Disk** shows what it uses, by part. With more, a message is sent. It goes on running, but is stopped if the server's disk gets almost full.
  An upload under **Files** that would take it over its limit, or leave the server's disk almost full, is refused. A deploy is
  stopped when the server's disk gets almost full while it builds; the version that runs goes on running. Backups made
  or uploaded by hand count towards the limit when one is made or uploaded (without a limit, at most 10 are kept); the nightly
  ones do not. Only the owner can delete backups.
- **Fit in the memory it may use:** 1 GB, unless another limit is chosen under **Settings → Performance**. The project's Overview
  shows its memory in two parts: the program's own, and its file cache, the parts of its files the server keeps in memory so
  they are fast to read again. The cache counts towards the limit, but the server gives it back first, so only the program's
  own memory can get the project stopped. A program whose own memory keeps growing leaks; a growing cache is healthy, and a
  database that is read often stays fast when the limit leaves room for it.
- **Other projects are reached on their public address.** The port is closed to them, so `http://127.0.0.1:<port>` only
  works from the project itself. Nor can a project, or its build, listen on another project's port: those are 21000 to 21999. Nor on
  MySQL's (3306, 33060) or Terrarium's own (5100), also not while they restart.
- **Answer at `/` within 60 seconds of starting,** with anything below 500. A new version that does not is taken back.
  While nothing listens on the port, visitors see "Back in a moment" with the status 503, and the page reloads automatically.
- **Make only the system calls an ordinary service makes** (systemd's `@system-service`, and `@sandbox`). Others fail with `EPERM`: no
  mounting, `ptrace`, kernel modules, raw I/O or 32-bit calls. Web servers, workers, child processes, .NET and Node.js work.
- **Keep the repository's code below 4 GB,** unpacked, at the deployed tag. A larger version is not deployed.
- **Keep files only in `DATA_DIR`.** Everything else is read-only or replaced by the next version. The SQLite database is
  `DATABASE_URL`, and for .NET `ConnectionStrings__DefaultConnection`. Only this folder is backed up.
  What is in it can be seen, downloaded and deleted under **Files** on the project. Files for the program to read, such as a list
  to import, can be uploaded there too, and folders made. A file only gets its name when all of it has arrived, so a program
  that looks for it never reads half a file. A database cannot be replaced while the project runs.
  `/tmp` and `/dev/shm` are the program's own, not shared with other projects; `/dev/shm` holds at most a quarter of the memory.
- **Keep what can be downloaded or made again in `CACHE_DIR`,** such as a language model or thumbnails. It is kept between
  versions, but is not in the backups. Create the folder if it is not there.
- **Everything in the cache must be safe to delete, at any time, also while the program runs.** It is emptied with **Clear cache**
  under **Files → Disk**, which also empties the home folder (`HOME` is the same folder, where npm and others keep
  what they download) and the cache some frameworks write while they run. The program goes on running: it must not stop or fail
  when a file it had there is gone, but make it again, or create the folder again. Never keep anything there that cannot be made
  again; that belongs in `DATA_DIR`.
- **Commit the lock file** (`package-lock.json`) for Node.js and Next.js.
- **It must be able to restart at any time.** Updates of the server restart it, sometimes at night, so do not keep anything only in
  memory that cannot be lost.
- **Work with the versions on the server.** They are under **System → Server**. Small updates of Node.js and the .NET
  SDK are installed every night; a new major version is only used when it is chosen there, and then from the project's next
  deploy. A running Node.js project gets a small update when it is restarted, a .NET project when it is deployed again.
- **Read secrets from environment variables,** set under Variables on the project. Never commit them.
- **Do not need secrets to build.** The build, also `npm ci` and its install scripts, gets the project's variables except the
  secret ones (and the MySQL database's). Read secrets when the program runs, not at build time. A value that a build puts
  into the site, such as `NEXT_PUBLIC_…`, is public anyway: make it a variable that is not secret.
- **Builds share three quarters of the server's memory.** Every build, of all projects, may together use at most that, so what is
  already running keeps the rest. A build that needs more stops with out of memory.
- **Keep the packages free of known vulnerabilities.** What NuGet (warnings NU1901 to NU1904) and `npm ci` say about them is shown
  with the deploy on the **Deploys** tab, and in `get_deploy`. High and critical ones in the version that runs are under **Needs
  attention** on the project list, and in `get_project_diagnostics`. During the build npm only counts them, so their names
  come with the first nightly check.
  The version that runs is checked again every night against [OSV](https://osv.dev), without building or deploying it, and a message is
  sent about new high and critical ones. Terrarium reads the packages from `package-lock.json`, and for .NET from what was published, .NET's
  own runtime included. Only the packages' names and versions are sent to OSV. Update the package, or the one that brings it in, and deploy
  again. For the .NET runtime, it is enough to deploy again when the server has the newest .NET SDK.

## Should: a health address

Terrarium asks every running project once a minute whether it is well. Without anything else it asks the front page, and
every answer below 500 counts as well. Give the project its own address for it when the front page is heavy, or when
there is more to check than that the program runs.

1. Add a route such as `GET /health`, and deploy the version that has it.
2. Set it as **Health check path** under **Settings → General** on the project. A running project is asked at once, so a typing
   mistake is found there.

Terrarium also asks the main address of every running project through the internet every five minutes, and shows it at the
top of the project list when visitors cannot get through, such as when the name or Cloudflare does not work. Nothing has to be
set up for it, and every answer from the project itself counts as reached.

What goes wrong is kept under **Incidents**, for each project and for all of them under **Monitoring**. Terrarium can also
send it to a channel in Discord or Slack, or to a topic on ntfy.sh: choose where, what and when not to
under **Monitoring → Notifications**, and what is different for a project under its **Settings → Notifications**.
It also tells at 08:00, in the server's time zone, which issues are due that day.
When the whole server is down, Terrarium cannot tell. An admin can set up a **Heartbeat** in the same place, so a service outside does.

Rules for the route:

| Answer | Means |
|---|---|
| 200–299 | All is well. |
| 503 (or anything else) | Something is wrong: the project is shown as down, with the status. |
| No answer within 5 seconds | Down. |

- **No login and no redirect.** Terrarium asks `http://127.0.0.1:<port>/health` directly, with `User-Agent: Terrarium-Health`.
  Leave that out of the access log if it logs every request.
- **Keep it quick and light.** Do not call a slow service in the request; let a timer check it, and answer with the last result.
- **Say no only when someone has to do something.** One failed call to another service is not yet a reason.
- **It is public** when the project has an address. No secrets, versions or error texts from inside.
- It does not decide deploys. Those ask `/`, so a problem at another service cannot stop a fix from going out.

Only the status decides whether the project is up. What the route answers is shown on the project's **Overview**, under
**Monitoring**, when it uses this form:

```json
{
  "status": "ok",
  "checks": {
    "database": { "status": "ok" },
    "import": { "status": "warning", "message": "Last run 26 hours ago" }
  }
}
```

`status` is `ok`, `warning` or `error`. Answer 503 when the whole is `error`, else 200. `checks` and `message` can be
left out. ASP.NET Core's own plain answer (`Healthy`, `Degraded` or `Unhealthy`) is shown as the status.

What is shown, and how:

- The last answer only, with the time it was asked: the whole status, and each check with its name, status and
  `message`. Terrarium keeps it in memory, not in its database, and shows it only to those who can see the project.
- Text from the answer is never put in incidents or messages. When the project is down, its page shows the failing
  checks, but incidents only say which status it answered.
- At most 16 KB is read, within the same 5 seconds. A bigger, slower, compressed (`Content-Encoding`), or other than
  UTF-8 answer shows nothing extra; so does a page (`text/html`) or JSON in another form. Use `application/json` or
  `text/plain`.
- At most 20 checks; the rest are counted, not shown. Names are cut at 60 characters and messages at 200. Control
  characters and marks that change the direction of text are taken out, and everything is shown as plain text.
- None of this ever makes the project count as down or up: that is the status alone.

The answer is still public, and now also shown on the page: no secrets, versions or error texts from inside, as above.
A message such as "Last run 26 hours ago" is the right size.

Next.js (`app/health/route.ts`):

```ts
export const dynamic = 'force-dynamic'

export async function GET() {
  const ok = await databaseAnswers()
  return Response.json({ status: ok ? 'ok' : 'error' }, { status: ok ? 200 : 503 })
}
```

ASP.NET Core:

```csharp
builder.Services.AddHealthChecks().AddDbContextCheck<AppDbContext>(); // Microsoft.Extensions.Diagnostics.HealthChecks.EntityFrameworkCore
app.MapHealthChecks("/health");
```

A static site needs none: its front page is a file.

## Could: a lock, headers and redirects

Under **Headers** on the project (its addresses are under **DNS**). nginx does all of it, before the project is asked, on all its addresses.

**Access control:** everyone, or only with a name and password, with a token, or with either. Terrarium makes the tokens and
shows each one once; clients send it as `Authorization: Bearer <token>`. Each name and token can be taken away alone.

- While the lock is on, the project **does not get the `Authorization` header**, so it never sees a password or a token. It gets
  `X-Terrarium-Visitor` instead: the name, or `token:` and the label of the token. nginx always sets that header itself, so a
  visitor cannot send one (when the lock is off, it is not there at all).
- **A project that uses `Authorization` itself,** for its own login or API, cannot use the lock.
- **Public paths** need no password: `/health` is exactly that path, and `/hooks/` is everything below it. They are matched on the
  path as nginx has decoded it. A path sent with encoded dots, slashes or backslashes, or with `.`, `..` or `//` in it, needs the
  password there too. nginx itself answers `/hooks` with a redirect to `/hooks/`.
- Many requests with a wrong password from one visitor get 429 for a while. Health checks from Terrarium go straight to the
  port, so they need no open path.
- "Back in a moment" is shown without the password; it says nothing about the project.

**Response headers** are put on every answer, also on errors and redirects, in place of the same header from the project. Headers that
nginx or browsers depend on, such as `Set-Cookie`, `Content-Type` or `Location`, cannot be set; `Content-Security-Policy` can,
with single quotes (`default-src 'self'`). Values cannot hold double quotes, backslashes, braces or `$`. **Caching** is as the project
says, never (`Cache-Control: no-store`), or a time for files: images, styles, scripts, fonts and media that are answered
with 200 or 304. Other answers keep the project's own `Cache-Control`.

**Redirects** go from a path to another path or a full `https://` address, permanent (301) or temporary (302). With
"everything below it", `/blog/a` goes to `/news/a`. The question, such as `?page=2`, is kept. nginx answers them without the
password.

## Jobs

A .NET console program that does one thing and ends. Terrarium builds it, starts it at the times chosen on the project's
page (every few minutes, hourly, on some days at a time, or monthly), and keeps how each run went. It can also be started
there with **Run now**. The program has no timer, loop or scheduler of its own.

**The repository**

- One project with `<Project Sdk="Microsoft.NET.Sdk">` and `<OutputType>Exe</OutputType>`, and a modern
  `<TargetFramework>`, such as `net10.0`. .NET Framework (`net48`) only runs on Windows and is refused.
- Test projects do not count. With more than one program, set the folder of the right one under **Settings → Deployment**.
- No Dockerfile, service file, cron job or deploy script. Terrarium publishes for `linux-x64`, with the runtime inside.
- A git tag for each version: `git tag v1.0.0 && git push origin v1.0.0`.

**The program**

- **Do the work, then end.** Exit code 0 is success. Anything else, or an unhandled exception, is a failed run, and is
  shown at the top of the project list until a run goes well. Do not catch an error only to end with 0.
- **Never wait for input.** There is no keyboard. What can be chosen for a run comes as [arguments](#arguments), and what is always the same as variables.
- **It must be safe to run once more.** Someone can choose Run now after the planned run. If doing it twice is a problem,
  such as sending the same message again, remember in the database what was done.
- A run is stopped after 1 hour, or if it uses more memory than it may (1 GB, unless another limit is chosen under **Settings → Performance**). Two runs of the same job never overlap.
- If the server was off at the time, the job runs once when the server is on again, so the time can be later than planned.
- If a planned run has not started after 10 minutes, Terrarium shows it at the top of the project list and sends a message, until the job has run.
- `DateTime.Now` and `DateTime.Today` are in the server's time zone, the same as the times chosen on the page.
- It can call other services on the internet. Give calls a timeout, and check the answer (`EnsureSuccessStatusCode()`).
- It runs on Linux: file names are case-sensitive, paths use `/`, and there is no registry or Windows login.

**Settings and secrets**

Environment variables, set under **Variables** on the project, where passwords, tokens and webhook addresses are marked as
secret. Never put them in the repository. They are read at each run, so a change is used by the next one. `Discord__WebhookUrl`
is `Discord:WebhookUrl` in .NET's configuration. Stop with a clear message when a needed one is missing.

Terrarium sets these itself:

| Variable | Is |
|---|---|
| `ConnectionStrings__DefaultConnection` | The SQLite database, as .NET wants it: `GetConnectionString("DefaultConnection")`. |
| `DATA_DIR` | The only folder where files can be kept. The database is `app.db` there. |
| `CACHE_DIR` | A folder for what can be made again. Not in the backups, and can be emptied at any time. Create it if it is not there. |
| `APP_VERSION` | The tag that is running. |

**Data**

- SQLite, through `Microsoft.Data.Sqlite` or Entity Framework Core, or a [MySQL database](#mysql) when the job needs one. There is no SQL Server. Tables and rows can be
  [brought along from one](#moving-data-from-sql-server-or-mysql). In the SQL, look at `GETDATE()`, `TOP`, `ISNULL` and date parts: SQLite has `date('now', 'localtime')`, `LIMIT`, `IFNULL` and
  `strftime('%m-%d', …)`. Store dates as text, `yyyy-MM-dd`.
- The database does not exist at the first run. Create what is missing at every start (`CREATE TABLE IF NOT EXISTS …`, or
  `Database.Migrate()`).
- Everything else is read-only, also the folder the program is in. Only `DATA_DIR` is backed up, every night.
- The database can be looked in, and changed, in Terrarium under *Database*. Every SQLite file in the data folder whose name
  ends in `.db`, `.db3`, `.sqlite` or `.sqlite3` is found. Changes are made while the project runs, so do not keep the
  database locked for long, and do not count on rows staying as they were read.
- To bring existing data along, make an `app.db` on your own machine and pack it, with the database at the top of the
  archive. Upload it under **Backups** on the project, after the first deploy, and restore it. A database with another name
  becomes `app.db`, unless the project already uses one with that name:

  ```
  tar -czf data.tar.gz app.db
  ```

  Close every program that has the database open first, so nothing is left in an `app.db-wal` file beside it.

**Log**

Write to standard output. What a run wrote is shown with the run, and can be searched on the Logs tab. Say what was found and
done ("3 rows, 1 message sent"), also when there was nothing to do. A line that starts with `<3>` is shown as an error and
one with `<4>` as a warning. Do not write secrets, also not a webhook address in an error message.

**A whole job**

```xml
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <OutputType>Exe</OutputType>
    <TargetFramework>net10.0</TargetFramework>
    <Nullable>enable</Nullable>
    <ImplicitUsings>enable</ImplicitUsings>
  </PropertyGroup>
  <ItemGroup>
    <PackageReference Include="Microsoft.Data.Sqlite" Version="10.0.16" />
    <PackageReference Include="Microsoft.Extensions.Configuration.EnvironmentVariables" Version="10.0.16" />
  </ItemGroup>
</Project>
```

```csharp
using System.Net.Http.Json;
using Microsoft.Data.Sqlite;
using Microsoft.Extensions.Configuration;

var config = new ConfigurationBuilder().AddEnvironmentVariables().Build();
var webhook = config["Reminders:WebhookUrl"]; // the variable Reminders__WebhookUrl
if (string.IsNullOrEmpty(webhook))
{
    Console.WriteLine("<3>The variable Reminders__WebhookUrl is missing.");
    return 1;
}

using var db = new SqliteConnection(config.GetConnectionString("DefaultConnection") ?? "Data Source=app.db");
db.Open();
Execute("CREATE TABLE IF NOT EXISTS Reminders (Id INTEGER PRIMARY KEY, Text TEXT NOT NULL, Day TEXT NOT NULL, SentAt TEXT)");

var due = new List<(long Id, string Text)>();
using (var find = db.CreateCommand())
{
    find.CommandText = "SELECT Id, Text FROM Reminders WHERE Day <= $today AND SentAt IS NULL";
    find.Parameters.AddWithValue("$today", DateTime.Today.ToString("yyyy-MM-dd"));
    using var rows = find.ExecuteReader();
    while (rows.Read()) due.Add((rows.GetInt64(0), rows.GetString(1)));
}

using var http = new HttpClient { Timeout = TimeSpan.FromSeconds(30) };
foreach (var (id, text) in due)
{
    var answer = await http.PostAsJsonAsync(webhook, new { content = text });
    if (!answer.IsSuccessStatusCode)
    {
        Console.WriteLine($"<3>The webhook answered {(int)answer.StatusCode}.");
        return 1;
    }

    Execute("UPDATE Reminders SET SentAt = datetime('now') WHERE Id = $id", ("$id", id)); // at once, so it is never sent twice
}

Console.WriteLine($"{due.Count} reminders sent.");
return 0;

void Execute(string sql, params (string Name, object Value)[] values)
{
    using var command = db.CreateCommand();
    command.CommandText = sql;
    foreach (var (name, value) in values) command.Parameters.AddWithValue(name, value);
    command.ExecuteNonQuery();
}
```

**On Terrarium**

1. Create the project, and give Terrarium access to the repository.
2. Add the variables.
3. Deploy the tag. Nothing runs yet.
4. Restore the data, if there is some to bring along.
5. Choose **Run now** and read what it wrote. Then choose when it runs.

### Arguments

A job can be told something on its command line, for work that is done by hand now and then, such as `import 2026-12-24 --dry-run`. Choose
**With arguments** beside **Run now** on the project's page. The planned runs can have arguments too, in **Schedule**. The two are
separate: **Run now** alone gives the program none, also when the schedule has some.

```csharp
// Program.cs. "args" is empty when the run has no arguments.
var dryRun = args.Contains("--dry-run");
switch (args.FirstOrDefault())
{
    case null: SendReminders(dryRun); return 0;                                     // the planned runs
    case "import" when args.Length > 1: Import(DateOnly.Parse(args[1]), dryRun); return 0;
    default: Console.WriteLine($"<3>Unknown: {string.Join(' ', args)}"); return 1;  // never guess
}
```

- Spaces separate the arguments. Put double quotes around one with spaces, `"Ann Lee"`, and write `""` inside the quotes for a quote
  itself. The page shows the list the program will get.
- There is no shell, so everything else is only text: `$HOME`, `*`, `%`, `;` and `\`.
- At most 50 arguments, with 4,000 characters in all.
- They are kept with each run, for everyone who can see the project. **Secrets belong under Variables**; an argument with the value of a secret
  variable in it is refused.
- A program that gets arguments it does not know should end with an error, and not do its usual work.

## Services

A .NET program that runs all the time but has no visitors: a Discord bot, or a worker that reads a queue or watches something. It
has no port and no address, so no web server is needed for it. Everything in [Must](#must) applies, except listening on `PORT` and
answering at `/`.

**The repository**

- One project with `<Project Sdk="Microsoft.NET.Sdk.Worker">`, as `dotnet new worker` makes it, and a modern `<TargetFramework>`,
  such as `net10.0`. That SDK is what tells Terrarium it is a service. A console program with `Microsoft.NET.Sdk` is a [job](#jobs).
- With a web project next to it, the web project is chosen. Set the folder of the service under **Settings → Deployment**, or make a
  project in Terrarium for each.

**The program**

- **Keep running** until it is asked to stop. Use `Host.CreateApplicationBuilder(args)` and a `BackgroundService`: then the stop
  signal (`SIGTERM`) ends it in an orderly way. It gets 20 seconds to log out and save, and is then stopped.
- **A new version is good when it keeps running for 10 seconds.** If it stops or crashes before that, the last version is started
  again, with the database as it was. Read the variables it needs and connect first, so a wrong token stops it at once, with a
  clear message in the log.
- The old version is stopped before the new one starts, so there is never more than one running: a bot does not answer twice.
- **When it crashes, it is started again** after 5 seconds, also when it ended by itself with exit code 0. After 5 crashes within 2
  minutes it is left stopped, and counts as down. It also counts as down while it waits to be started again.
- Nothing asks it whether it is well, so a program that hangs without stopping is not noticed. Let it end with an error when it
  cannot go on, such as when the connection is gone and does not come back: then it is started again. An exception out of
  `ExecuteAsync` does that. When `ExecuteAsync` only returns, .NET goes on running without doing anything, and Terrarium cannot see it.
- A program that does its work and ends is a [job](#jobs), not a service.
- It can call other services on the internet, also over a connection that stays open, such as Discord's gateway. Give calls a
  timeout.
- It gets the same variables as an ASP.NET Core project, without `ASPNETCORE_URLS`: `DATA_DIR`, `CACHE_DIR`, `APP_VERSION`, and the
  SQLite database in `ConnectionStrings__DefaultConnection`. It may use a [MySQL database](#mysql) too.
- Memory, disk, logs, backups, **Files**, Start, Stop and Restart are the same as for a site.

```csharp
var builder = Host.CreateApplicationBuilder(args);
builder.Services.AddHostedService<Bot>();
builder.Build().Run();

sealed class Bot(IConfiguration config, ILogger<Bot> log) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var token = config["Discord:Token"] ?? throw new InvalidOperationException("The variable Discord__Token is missing.");
        // Connect, then wait until Terrarium asks it to stop.
        await Task.Delay(Timeout.Infinite, stoppingToken);
    }
}
```

## A project with more apps

A project can have more apps. Each app has its own repository, kind (site, service or job), deploys, log, addresses, memory limit
and variables. They all share what is the project's:

- the Linux user, so they can read each other's files
- `DATA_DIR`, and the SQLite database in it: `DATABASE_URL` and `ConnectionStrings__DefaultConnection` point to the same file
- the [MySQL database](#mysql), with the same variables
- **Files**, **Backups**, the disk limit, sharing and notifications
- the project's variables: every app gets them, and an app's own variable with the same name wins

Make a project with **New project**, with or without code of its own (*Only data, for apps*), and add the apps on its **Overview** with
**Add an app**. An app's short name is suggested from its name and starts like the project's, such as `shop-bot`, or with its first
letters when the project's is long (`pwt-site` in `project-wrapper-test`). It can be changed to any short name no other project has, at
most 24 characters. Each app gets its own deploy key for its repository.

**Write the apps for it**

- **One app owns the structure of the database.** Only it has migrations (EF Core, Prisma or others), and it is deployed first when the
  structure changes. The others read and write rows, and do not mind a column they do not know.
- **SQLite is used by more programs at once.** Turn on `PRAGMA journal_mode=WAL` once, keep transactions short, and let a program wait a
  few seconds when the database is busy instead of failing. Microsoft.Data.Sqlite waits by itself, as long as the command timeout; with
  other libraries set `PRAGMA busy_timeout = 5000`.
- Keep each app's own files in a folder of its own in `DATA_DIR`, unless sharing them is the point.
- Apps reach each other on `127.0.0.1` and the other app's port, which is on its Overview and stays the same. Nothing outside the
  project can reach them there.

**What Terrarium does**

- A deploy of one app does not stop the others. The database is copied first, as always. If the new version does not start, the copy
  is **only put back when the version changed the structure of the database** (its tables, columns, indexes, views or
  `user_version`). Then the other apps are stopped while it is put back, and what they wrote during the deploy is lost. When the
  structure is the same, the database is left as it is, and the copy is kept.
- A restore and an import of tables stop all the apps, and start again those that ran.
- The nightly backup is of the project, and has the data of all its apps. A job of the project, such as a backup, and a deploy of one
  of its apps wait for each other. Two apps can be deployed at the same time.
- When the server's disk is almost full and the project keeps more than it may, all its apps are stopped.
- Deleting an app removes its code, deploys and addresses; the data stays. A project is deleted after its apps.

## MySQL

Every project has SQLite. A project that needs MySQL can have a MySQL 8.4 database of its own. Nothing is made by itself: a person chooses
**Create a MySQL database** on the project's **Database** tab. The first time on a server, MySQL itself is installed first, which takes a few
minutes. A project that has never been deployed can have one too.

- **One database and one user, for this project only.** The user can do anything in its own database, and nothing outside it: no other
  database, no files on the server (`LOAD DATA`, `INTO OUTFILE`), no other users. The database can only be reached from the server itself,
  on `127.0.0.1:3306`.
- **People can reach it from their own computer** with MySQL Workbench or another program, through an SSH tunnel: **Add access** under
  **SSH tunnel access** on the Database tab. Step by step in [MYSQL-ACCESS.md](MYSQL-ACCESS.md). A program that runs somewhere else is not what it is for.
- **Read the variables** `MYSQL_HOST`, `MYSQL_PORT`, `MYSQL_DATABASE`, `MYSQL_USER` and `MYSQL_PASSWORD`, or `MYSQL_URL`, or for .NET
  `ConnectionStrings__MySql`: `GetConnectionString("MySql")`. Never write the password anywhere. The project gets them from its next start;
  the Database tab offers to restart it. `DATABASE_URL` and `ConnectionStrings__DefaultConnection` go on being the SQLite database.
- **Create what is missing at every start**, as with SQLite: the database is empty at first.
- **UTF-8 is `utf8mb4`.** It is what the database uses, and what the connection should use (MySqlConnector and `mysql2` do by themselves).
- **Use InnoDB tables** (the default). Backups are made while the project runs, in one transaction: other tables can change while they are read.
- **At most 20 connections at a time.** MySQL is small, for a small server: keep the pool small.
- **The tables and indexes that are used often are kept in memory**, in MySQL's buffer pool, which every project's database on the server
  shares. It is an eighth of the server's memory, down to a power of two (128 MB to 4 GB), or what an admin chose under **System → Server → MySQL**, which also shows
  how many reads it finds in memory. `get_project` says the same. Keep indexes on what is looked up, so a query does not read a whole table.
- It counts in the project's disk limit, together with the data folder.

Backups have a dump of the database, `terrarium-mysql.sql` at the top of the archive, made with `mysqldump --single-transaction`. A restore
empties the database and puts the dump back, as the project's own user, so it cannot reach another project's database. A backup without a
dump leaves the database as it is. To bring an existing MySQL
database along, see [Moving data from SQL Server or MySQL](#moving-data-from-sql-server-or-mysql).

Before each deploy the running version is stopped while the database is copied, so it can be put back exactly if the new version does not
start. For a large database that takes a while, and the log says how long. If the server's disk has too little room for the copy, the deploy
stops before anything is changed. The copies of the last 3 deploys are kept (each app keeps its own), and they do not count
towards the disk limit.

The **Database** tab shows the project's databases, SQLite and MySQL, and opens each in the **SQL manager**: a window of its own with the
tables, their rows and structure, and SQL. What to know when a project's data is worked on there:

- SQL runs as the project's own user, and reaches nothing but the project's own database.
- **Somebody else can have only this window:** the project's owner invites them under **Settings → Users**, as *Only the database*. They can read
  and change everything in the project's databases, and see nothing else of the project.
- It is the real database, while the project runs, and no backup is made by itself. **Back up now** in the window makes one.
- Each statement is final at once, unless **Manual** is chosen. Then nothing is final before **Commit**, and a transaction nobody uses for
  10 minutes is rolled back. `CREATE`, `ALTER` and `DROP` are always final at once in MySQL.
- A `SELECT` gets only as many rows as chosen beside **Manual**, unless it has a `LIMIT` of its own. There is room for 50,000 at most.
- **Parameters:** write `@id` for what changes (in SQLite also `:id` and `$id`), and the window asks for the values when it runs. They are sent
  beside the SQL, so nothing in them is taken for SQL. In MySQL, a variable the SQL gives a value itself (`SET @x = 1`) is not asked for.
- **Save** (Ctrl+S) keeps the SQL with the project, as a **query** to go on working with, or a **snippet** that is run straight from the list.
  Everybody who can open the project's databases sees them. They are `.sql` files in `/etc/terrarium/projects/<project>/sql/`, which the project
  itself cannot read or change. They are in the copies of Terrarium, not in the project's backups, and are deleted with the project.
- **An open transaction can make the project wait.** SQLite lets only one write at a time, so the project needs a busy timeout
  (`PRAGMA busy_timeout = 5000`; .NET waits 30 seconds by itself).
- A deploy, a restore, an import and deleting the MySQL database close the window's connections, and what was not committed is rolled back. An export
  that is being downloaded then fails.
- **The structure of a table** is changed under **Structure → Edit structure**, and the **+** at Tables makes a new one. The SQL it takes is
  shown all the time, and nothing is done before **Save**. SQLite cannot change everything by itself: then a new table is made, the rows are
  copied, and it takes the old one's place, all in one transaction, so the project waits to write meanwhile. MySQL may lock a large table
  while it is changed. The project's own migrations know nothing of changes made here: put them there too.
- **Export** saves a table as CSV, or chosen tables or the whole database as SQL that can be run in another database. All of it is as it was
  when the export began, while the project goes on. Only a SQLite database that does not use WAL makes it wait to write while it is read. It is for moving and looking at data: the backups are still what to restore from.

The MySQL database can be deleted on the **Database** tab too, after typing the project's name. A backup with the database in it is made first, kept until it is
deleted by hand. Deleting the project deletes its database, without a backup.

## Moving data from SQL Server or MySQL

**Import a database** on the project's **Database** tab brings tables and their rows along in a file. Only tables come from SQL Server:
views, procedures, functions and triggers are written in its own language, and have to be made again. From MySQL everything in the dump
comes, except users and rights.

| From | The file | Into |
|---|---|---|
| SQL Server | `.bacpac` | SQLite, or the project's [MySQL database](#mysql) |
| MySQL or MariaDB | A dump: `.sql` or `.sql.gz` | The project's MySQL database |

**1. Make the file.** In SQL Server Management Studio, right-click the database and choose **Tasks → Export Data-tier Application**. A
backup (`.bak`) cannot be used: only SQL Server can read it. Or with a command:

```
sqlpackage /Action:Export /SourceConnectionString:"Server=…;Database=shop;…" /TargetFile:shop.bacpac
mysqldump --single-transaction --routines --triggers --events --no-tablespaces --set-gtid-purged=OFF --hex-blob \
  --default-character-set=utf8mb4 --result-file=shop.sql shop
```

A dump in `big5`, `cp932`, `gbk`, `sjis` or `gb18030`, or with the SQL mode `NO_BACKSLASH_ESCAPES` or `ANSI_QUOTES`, is refused: MySQL would
read where its strings end otherwise than Terrarium does. So is a mysql command such as `\C` outside a string. Dump with utf8mb4, as above.
The file may be at most the project's disk quota.

**2. Change the program, and deploy it.** It must work with the new database before it gets the data:

- **Entity Framework Core:** change the package to `Microsoft.EntityFrameworkCore.Sqlite` (or one for MySQL that fits the version), and
  `UseSqlServer` to `UseSqlite`. Delete the `Migrations` folder and make one new migration: those for SQL Server cannot run here. Types
  written out, such as `HasColumnType("nvarchar(max)")`, `[Column(TypeName = "decimal(18,2)")]` and `HasDefaultValueSql("GETDATE()")`,
  must go or be changed. A `rowversion` is not counted up by the database any more: use a number or a `Guid` the program changes itself.
- **SQL of its own:** `Microsoft.Data.SqlClient` becomes `Microsoft.Data.Sqlite` or `MySqlConnector`. Look for `TOP`, `ISNULL`, `GETDATE()`,
  `SCOPE_IDENTITY()`, `OUTPUT`, `MERGE`, `[names]`, `dbo.`, `+` between texts, and calls of procedures.
- The connection string comes from the [variables](#variables), not from `appsettings.json`.

**3. Import.** Choose the file, and the database it goes into. Terrarium first shows what would come of it, and changes nothing: each table,
its rows, what each column becomes, and what is left out. Then say what to do with each table:

- **Add the rows to it** is right when the program has made its tables itself, with migrations or `CREATE TABLE IF NOT EXISTS`. Columns are
  found by name. This is the usual choice after step 2.
- **Import** makes the table as it was in the file. Entity Framework's `Migrate()` fails if it later tries to make the same table.
- **Replace it** deletes the table that is there first.
- `__EFMigrationsHistory` from SQL Server is left out, as it names the old migrations.

A backup is made first, and the project is stopped meanwhile. Either all of it comes, or the database is put back as it was, and the rows are
counted at the end. The uploaded file is deleted then, or after two days if it is not used.

**What to look at afterwards** in a database from SQL Server:

| It was | In SQLite | In MySQL |
|---|---|---|
| `decimal`, `money` | `TEXT`, as Entity Framework Core keeps it. Every digit is there, but SQL compares and sorts it as text: `CAST(Price AS REAL)` | `DECIMAL` |
| Dates and times | `TEXT`, such as `2026-01-31 13:45:00` | `DATETIME(6)`, without the seventh decimal |
| `datetimeoffset` | `TEXT`, with the offset | `DATETIME(6)` in UTC, without the offset |
| `uniqueidentifier` | `TEXT`, with capital letters | `CHAR(36)` |
| Text without regard to case | The same, but only for A-Z: `Æ` and `æ` are different | The same |
| Two schemas with a table of the same name | `sales.Orders` becomes `sales_Orders` | The same. `Orders` and `orders` are two tables in MySQL |
| Computed columns | Left out | Left out |

## Static sites

- **Put the site in `public/`,** not at the top of the repository. Everything next to `index.html` is public, so at the top
  that is also notes, scripts and deploy files. Only names that start with a dot are held back.
- **Files too large for git** (videos, PDFs) go in `/srv/terrarium/<project>/files/` on the server. Upload them under
  **Files → Site files** on the project: one or many at a time, several GB each, and folders can be made there. They are
  served together with the site: `files/cases/1.pdf` is `/cases/1.pdf`. The repository's own files win when both have one.
  Deploys do not touch them, the site itself cannot change them, and **they are not in the nightly backups**, only in a copy of
  the whole server, downloaded or sent outside it, so keep the originals. Names that start with a dot are not served.

  They can also be copied there as root, but then they belong to root, and cannot be replaced or deleted in Terrarium while they
  are in a folder that root made. Give them to the project afterwards:

  ```
  scp -r cases root@<server>:/srv/terrarium/<project>/files/
  ssh root@<server> chown -R terra-<project>: /srv/terrarium/<project>/files
  ```

## Should: logs

- **Keep secrets out of addresses.** nginx logs the whole address of every visit. If a client can only take an address with
  a token in it, turn **Request logging** off under **Settings → General** before the project gets an address.
- `APP_VERSION` is the tag that is running, for showing or logging it.

Write to standard output, one line per event. The lines are on the project's Logs tab and on the Logs page, where they can
be searched and followed live. For a project with more apps, the tab shows all its apps, or one at a time. A line that
starts with `<3>` is shown as an error and one with `<4>` as a warning.

## Could: faster deploys

Every version is built in a new, empty folder, so nothing of the last build is used again except the downloaded packages.
The deploy log ends with how long each step took. What helps most:

- **Blazor WebAssembly:** most of the build is compressing its files for visitors, at the strongest setting. With
  `<_BlazorBrotliCompressionLevel>Optimal</_BlazorBrotliCompressionLevel>` in the web project, a typical deploy took about
  half as long, and visitors download about a quarter more the first time. This is a setting of .NET's own, which a later
  version may change.
- **Fewer projects.** Each class library is compiled on its own; a handful of small ones can often be one.
- **Lock package versions** (`11.0.1`, not `11.0.*`), so a deploy does not have to ask which version is the newest.
