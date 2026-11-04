# issuez-test

Repository to try out issue tracking stored in git:

- [git-native-issuez](https://github.com/EuroZig/git-native-issuez): a Zig
  library and drop-in `git-issue` command with a terminal UI, milestones,
  blockers, dates and an MCP server.
- [git-native-issue](https://github.com/remenoscodes/git-native-issue): the
  original shell implementation and issue format, which git-native-issuez
  stays compatible with.

Issues live as commit chains under `refs/issues/<uuid>`; there is no server
or database, and they sync through any git remote.

![The timeline: milestones and their issues as a gantt chart, with due dates and blockers](docs/issuez-gantt.png)

## Usage

Install git-native-issuez (see its
[README](https://github.com/EuroZig/git-native-issuez#install)), then:

```sh
git issue create "Login page crashes" -l bug -p high
git issue ls
git issue comment a7f3 -m "Happens on Safari only."
git issue close a7f3
git issue sync origin   # merge the remote's issues, push ours
git issue               # the terminal UI
```

Issue IDs can be shortened to any unique prefix.

## Demo data

`seed-demo.sh` fills this repository with a small demo project (milestones,
issue trees, blockers, dates relative to today) to explore in the terminal
UI. It only writes local refs and pushes nothing.

```sh
./seed-demo.sh           # seed an empty repository
./seed-demo.sh --reset   # delete all issues and milestones first
```
