# BlockPlanner board convention

GitHub Issues are the shared source of truth for the Projects kanban.
Scott works the board in the BlockPlanner app. Muse works the same
issues through its GitHub connection. Both sides follow this file so
a card means the same thing in both places.

## Columns and status labels

| Column | Meaning | GitHub state |
| --- | --- | --- |
| Backlog | Not started, or no status label yet | Open issue, label `status:backlog` or no status label |
| To Do | Ready to pick up | Open issue, label `status:todo` |
| In Progress | Being worked now | Open issue, label `status:in-progress` |
| Review | Waiting on a check, test, or decision | Open issue, label `status:review` |
| Done | Finished | Closed issue, no status label needed |

Rules:

1. An issue carries at most one `status:` label at a time.
2. Moving a card removes the old status label and adds the new one.
3. Moving a card to Done closes the issue. Moving it out of Done
   reopens the issue and adds the new status label.
4. An open issue with no status label counts as Backlog.

## Priority labels

| Priority | Label |
| --- | --- |
| High | `priority:high` |
| Medium | `priority:medium` |
| Low | `priority:low` |
| None | No priority label |

An issue carries at most one `priority:` label at a time.

## Due dates

GitHub Issues have no native due date, so the board stores it as a
label in this exact shape:

```text
due:2027-01-15
```

One due label per issue. Remove it when the date goes away.

## Sprints, assignees, labels, comments

1. Sprints are GitHub Milestones. The sprint view groups cards by
   milestone title. No milestone means the No sprint group.
2. Assignee is the GitHub assignee login.
3. Any other label is a plain topic label and shows on the card face.
   Status, priority, and due labels are plumbing and stay hidden.
4. Comments are issue comments. Card discussion belongs there, not
   in the issue body, so both sides can follow the thread.
5. Linked pull requests are pull requests whose title or body
   mentions the issue number, like `Fixes #12`.

## Boards, one per repo

Since version 0.3.0 each repo is its own board and its own entity.
The board selector at the top of Projects, mirrored by the board
list under Projects in the sidebar, offers:

1. All Projects: every enabled repo on one board, repo chip on
   every card.
2. One board per enabled repo: only that repo issues, with its
   name, open and done counts, and search, label, assignee,
   priority, and sprint filters scoped to that repo. Sprint filter
   options come from that repo milestones plus milestones already
   on its cards.
3. Local: cards saved on the Mac only, never synced.

The open board persists in planner.json as selectedBoard, stored
as all, local, repo:Name, or project:Name. New cards default to
the open board. Creating from a repo board files a GitHub issue in
that repo. Creating from Local, or from an offline project board,
makes a local card. Drag and drop, move menus, card detail,
comments, and sprint view behave the same on every board. Local
cards never appear on a repo board or in the combined GitHub view,
and GitHub cards never appear on Local.

## Repos on the board

Default repos under JenovaCell: BlockPlanner, ESP32-KVM-Touchscreen,
FreeDisplay, Safari_Rewind, Tesla, zero-rax, Claud, Smoll, KVM_3MF,
zfold8Uultragrip, HBPi3Display. Scott can change the checklist in
Settings. Each checked repo gets its own board. Unchecking a repo
removes its board and falls back to All Projects if it was open.
Muse should only create or move issues in repos Scott has
on the board, unless he asks for another repo by name.

## Local mode

Without a GitHub token in Settings, the app boards are local.
Local cards save in planner.json on the Mac, are marked Local, and
group into one board per project name, plus All Projects and Local.
They do not sync to GitHub or to Muse. Once a token is saved, repo
boards show GitHub issues and local cards move to the Local board.
If the token is removed, a saved repo board reopens as that
project board with its local cards.

## Token handling

The app token is a personal access token Scott pastes into Settings.
It lives in the macOS Keychain only. It is never written to
planner.json, never committed, and never shared in chat. Muse uses
its own GitHub connection and never needs Scott token.

## Jira style card fields

Since version 0.5.0 cards carry the fields from the Jira create
screen. Both sides map them the same way.

| Field | GitHub home |
| --- | --- |
| Type, Task, Bug, Story, Epic, or Chore | Label `type:task`, `type:bug`, `type:story`, `type:epic`, or `type:chore` |
| Components | One `component:` label per component, slug form |
| Feature Class | Label `feature:` plus slug |
| Roadmap Theme | Label `roadmap:` plus slug |
| Shiproomed | Label `shiproomed` when checked |
| Require Security Review | Label `security-review` when checked |
| Parent epic | Label `parent-epic`, plus a Parent Epic section in the body naming the epic |
| Software Requirements | Software Requirements section in the body |
| Links | Links section in the body, one bullet per issue number or web address |
| Attachments | Attachments section in the body listing file names only |

Rules:

1. Slug form is lowercase letters and numbers joined by single
   dashes, so Tech Debt becomes `feature:tech-debt`.
2. The app parses those body sections back into fields when it
   loads issues, and writes them again on save. Keep the section
   headings exactly as written when editing an issue by hand.
3. GitHub issue attachment upload is not available in this flow.
   Attachment files stay on Scott Mac, local cards store their
   paths, and GitHub cards list only the names in the body.
4. Status in the card form reads Awaiting Review for the Review
   column. It still maps to the `status:review` label.
5. Assignee Automatic means no assignee on the issue.
6. Type, component, feature, roadmap, shiproomed, security review,
   and parent epic labels are plumbing and stay hidden on the card
   face. The type shows as its own chip instead.

## Hiding and deleting boards

Right click a board chip in Projects, or a board in the sidebar,
for Hide board and Delete board.

1. Hidden boards disappear from the selector and sidebar, persist
   in planner.json as hiddenBoards, and restore from Settings
   under Hidden boards. Hiding deletes nothing.
2. Deleting a local project board deletes that board and every
   local card on it, after confirmation.
3. Deleting a repo board only removes the board in the app and
   unchecks that repo in the Settings checklist. It never deletes
   the GitHub repo or any GitHub issue. Re checking the repo in
   Settings brings the board back.
4. All Projects cannot hide or delete. The Local board can hide
   but cannot delete.
