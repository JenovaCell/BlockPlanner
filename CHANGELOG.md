# BlockPlanner changelog

## 0.5.0, Dec 31, 2026
Projects gets feature rich. The New card sheet is redesigned Jira style and scrollable in light and dark: project and type picker for Task, Bug, Story, Epic, and Chore, summary field, description editor with a markdown toolbar, status picker with Awaiting Review mapping to Review, Summary and Details tabs, attachment area with a file picker, Software Requirements, Priority, labels editor with chips, Links, Assignee with Automatic, parent epic picker, Components, Feature Class, Shiproomed, Require Security Review, Roadmap Theme, sprint, due date, and a Create another checkbox that keeps the sheet open with project, type, status, and priority retained. Card detail shows and edits the same fields. GitHub mapping rides on labels for type, components, feature class, roadmap theme, shiproomed, security review, and parent epic, with software requirements, links, attachment names, and the parent reference as structured issue body sections, since GitHub issue attachment upload is not available in this flow. Local cards store every field including attachment paths, and older saved cards keep loading. Boards can hide or delete from a right click menu on board chips and sidebar boards. Hidden boards persist and restore from Settings. Deleting a local project board deletes its local cards after confirmation. Deleting a repo board only hides it here and unchecks the repo in Settings, never deleting the GitHub repo or any issue. All Projects always stays, and Local can hide but not delete.

## 0.4.0, Dec 31, 2026
Dark mode. Settings gains an Appearance picker with Auto, Light, and Dark, saved in planner data and defaulting to Auto so it follows the Mac. Panels, cards, kanban columns and chips, calendar cells, sheets, and the XP bar now adapt to the appearance, with deep navy frosted panels and soft white text in Dark. Sidebar and header art keep their look in every mode.

## 0.3.2, Dec 31, 2026
Color fix from first run screenshot: light panels now carry dark navy text in every appearance, app uses light appearance consistently, and the XP bar shows an empty track at 0 percent instead of a full bar.

## 0.3.1, Dec 31, 2026
Fixed first compile error on Hylian: renamed a card body state property that collided with SwiftUI View body, and removed deprecated EventKit authorization checks.

## 0.3.0, Dec 30, 2026
Per repo boards. Projects now opens with a board selector: All Projects for the combined view, one board per enabled repo so each repo stays its own entity, and a Local board for cards saved on this Mac. A repo board shows only that repo cards across Backlog, To Do, In Progress, Review, and Done, with the repo name, open and done counts, and search, label, assignee, priority, and sprint filters scoped to that repo, including its own milestones. New cards default to the open board, creating a GitHub issue in that repo or a local card on the Local board. The sidebar lists boards with open counts under Projects. The open board persists in planner.json. Offline, boards group local cards by project name. Drag and drop, card detail, comments, sprint view, and GitHub sync work the same on every board. Not yet compile tested on Hylian.

## 0.2.0, Dec 30, 2026
Projects kanban. New Projects section with Backlog, To Do, In Progress, Review, and Done columns, drag and drop plus move menus, card detail editing, comments, create card, filters, and sprint view by milestone. GitHub Issues sync through a personal access token saved in the macOS Keychain, with repo checklist in Settings and status, priority, and due date labels documented in BOARD.md so Muse and the app share one board. Offline local board with seeded BlockPlanner cards and repo placeholders when no token is saved. Not yet compile tested on Hylian.

## 0.1.0, Dec 30, 2026
First tracked version. Native Mac planner with Apple Calendar and Reminders sync, Dashboard, Calendar, To Do, Reminders, Finances, Goals, Settings, four generated header scenes rotating by time of day, live weather effects, subtle real moon phase in the wallpaper, sounds with toggle, notifications, and menu bar next item. Not yet compile tested on Hylian.
