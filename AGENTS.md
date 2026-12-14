# For coding agents: projects that run on Terrarium

Terrarium is a control panel on an Ubuntu server. It takes a git tag from a project's GitHub repository, builds it on the server, and
runs it behind nginx with an address, a database and nightly backups. You write the project; a person creates it in Terrarium.

This is the documentation for Terrarium **v0.22.0**.

## Before you start

1. **Get the newest version of this repository.** The rules change with Terrarium: `git pull` if it is here already, else
   `git clone https://github.com/lizzard85/Terrarium-Public`.
2. Read [PROJECTS.md](PROJECTS.md). *Must* applies to every project that runs all the time, *Jobs* to a program that does its work and ends,
   and *Static sites* to a site that is only files.
3. If something here does not fit the project, say so and ask. Do not work around it: there is no Docker, no shell on the server, and no
   way to change its nginx or systemd files.

## A new project

Choose the simplest kind that does the work:

| It is | Make |
|---|---|
| Pages that are the same for everyone | A static site, with the site in `public/`, or built with `npm run build`. |
| A site with data, login or an API | ASP.NET Core or Next.js, with SQLite. |
| Something that has to happen at certain times | A .NET console program, as a job. Not a timer in a site, unless it belongs to that site. |

- One repository for each project is easiest. With more in one, each gets its own folder in Terrarium.
- The database is SQLite. There is no SQL Server, MySQL, PostgreSQL or Redis on the server.
- Make it run on a developer's own machine without Terrarium: use a default, such as `./data`, when `DATA_DIR` is not set.
- Put this in the project's own `AGENTS.md`, so the next agent finds its way here:

  ```
  This project is deployed by Terrarium. Before changing how it starts, builds, stores files, logs or reads settings, read the newest
  AGENTS.md and PROJECTS.md in https://github.com/lizzard85/Terrarium-Public.
  ```

## A project that exists already

Go through *Must* in PROJECTS.md and fix what does not hold. What most often has to change:

- It listens on a fixed port, or on all addresses, and not on `127.0.0.1` and `PORT`.
- It writes files next to its code: uploads, logs, a cache, the database. They go in `DATA_DIR`, or in `CACHE_DIR` when they can be made again.
- It has secrets in a file in the repository. They become variables. A secret that has been pushed must also be replaced.
- It has no lock file, or the lock file is not committed.
- Files that have to do with how it was deployed before, such as a Dockerfile, a service file or an nginx file, are not used.

## Before a version is tagged

- [ ] It builds from a fresh clone, with the commands Terrarium uses (see the kinds in PROJECTS.md).
- [ ] It starts with only the variables Terrarium sets and those that are written down for the person, and answers at `/`. For a job: it
      runs to its end, also the second time.
- [ ] Changes to the database are made by the project itself, and the last version can still read it. If a new version does not start,
      Terrarium goes back to the last one with the database as it was before.
- [ ] No secrets in the repository, in addresses or in the log.
- [ ] The person has been told which variables to add, with an example for each and which are secret.

Then `git tag v1.2.0 && git push origin v1.2.0`. **Only tag when the person has asked for it:** after the first deploy a new tag is put on the
server by itself within a few minutes.
