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

## Repos on the board

Default repos under JenovaCell: BlockPlanner, ESP32-KVM-Touchscreen,
FreeDisplay, Safari_Rewind, Tesla, zero-rax, Claud, Smoll, KVM_3MF,
zfold8Uultragrip, HBPi3Display. Scott can change the checklist in
Settings. Muse should only create or move issues in repos Scott has
on the board, unless he asks for another repo by name.

## Local mode

Without a GitHub token in Settings, the app board is local. Local
cards save in planner.json on the Mac and are marked Local. They do
not sync to GitHub or to Muse. Once a token is saved, the board
shows GitHub issues instead. Local cards stay saved and return if
the token is removed.

## Token handling

The app token is a personal access token Scott pastes into Settings.
It lives in the macOS Keychain only. It is never written to
planner.json, never committed, and never shared in chat. Muse uses
its own GitHub connection and never needs Scott token.
