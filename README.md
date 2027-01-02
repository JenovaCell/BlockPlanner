Version 0.6.0. See CHANGELOG.md for history.

# Block Planner

A native macOS planner in an original Minecraft inspired stylized voxel style. No Mojang assets are used. Header scenes are original generated art bundled with the app, the drawn scene is original code art, and sounds are synthesized.

## What it does

1. Dashboard with greeting, hearts, XP bar, habits, today quests, and next item.
2. Calendar month view plus day agenda, synced with Apple Calendar through EventKit.
3. To Do and Reminders synced with Apple Reminders through EventKit. Completing a task earns XP.
4. Finances with local income and expense entries, monthly totals, and a savings chest goal.
5. Goals with progress bars and XP rewards.
6. Day and night scene based on local time and live weather.
7. Live weather from Open Meteo with no key. Default place is Westlake, FL. Rain outside means animated rain in the app. Snow, clouds, fog, storms, sun, moon, and stars are included.
8. Mac notifications for upcoming reminders.
9. Menu bar extra showing the next item today, level, and XP.
10. Soft click, pop, XP, and level up sounds with a sound toggle in the sidebar and Settings.
11. Four bundled header scenes that swap by time of day, plus bring your own art support. Your own images in Pictures/BlockPlanner can replace the header scene, sidebar logo, and panel texture accents. See Header art and Your own art below.
12. The real moon phase painted into the scene wallpaper, soft and unlabeled. See Moon phases below.
13. Projects, a Jira like kanban board synced with GitHub Issues. See Projects board below.
14. Living dashboard with an expanding scene, birds, roaming meadow animals, rare surprises, and clickable Easter eggs. See Living dashboard below.

## Projects board

Version 0.2.0 added a Projects section, a Jira like kanban for tracking BlockPlanner and your other repos. Version 0.3.2 splits it into per repo boards.

Pick a board at the top of Projects, or from the board list under Projects in the sidebar. All Projects is the combined view with a repo chip on every card. Each enabled repo gets its own board showing only that repo cards, with its name, open and done counts, and filters scoped to that repo, including its own sprints. The Local board holds cards saved on this Mac only. Board chips and the sidebar list show open card counts, and the app remembers which board you left open. New cards default to the open board, so creating from a repo board files the issue in that repo, and creating from Local makes a local card. Offline with no token, boards group local cards by project name instead.

Columns are Backlog, To Do, In Progress, Review, and Done. Drag cards between columns, or use the move menu on any card. Cards show project, type, labels, priority, assignee, sprint, due date, comment count, and linked pull request. Filters cover search, label, assignee, priority, and sprint, all scoped to the open board. Sprint view groups the board by milestone.

Version 0.5.0 makes creating and editing cards Jira like. The New card sheet is scrollable with a project and type picker covering Task, Bug, Story, Epic, and Chore, a summary field, a description editor with a markdown toolbar for bold, italic, headings, lists, checklists, code, links, and quotes, and a status picker where Awaiting Review maps to the Review column. Summary and Details tabs hold an attachment area with a file picker, Software Requirements, Priority, a labels editor with chips, Links for issue numbers and web addresses, Assignee with an Automatic option, a parent epic picker, Components, Feature Class, Shiproomed, Require Security Review, Roadmap Theme, sprint, and due date. Create another keeps the sheet open with project, type, status, and priority retained. Clicking a card opens the same fields for editing, plus comments, close or reopen, and Open in GitHub.

On GitHub cards, type, components, feature class, roadmap theme, shiproomed, security review, and parent epic ride on labels, while software requirements, links, attachments, and the parent epic reference are structured sections in the issue body. GitHub issue attachment upload is not available in this flow, so attachment names are listed in the issue body and the files stay on your Mac. Local cards store every field, including attachment paths, in planner data.

Right click a board chip in Projects, or a board in the sidebar, to hide or delete it. Hidden boards disappear from the selector and sidebar and restore from Settings under Hidden boards. Deleting a local project board deletes its local cards after confirmation. Deleting a repo board only removes the board here and unchecks that repo in Settings. It never deletes the GitHub repo or any GitHub issue. All Projects always stays, and the Local board can hide but not delete.

GitHub sync setup:

1. Create a personal access token on GitHub with repo access.
2. Open Settings in Block Planner and paste it into the GitHub projects section.
3. Click Save token, then Test connection. Your GitHub username shows when it works.
4. Pick which repos get boards with the checklist. Your JenovaCell repos are checked by default, and each checked repo becomes its own board in Projects.

The token saves in your Mac Keychain only. It never goes into planner data and never needs to be shared in chat.

GitHub Issues are the shared source of truth. Muse reads and writes the same issues through its GitHub connection, so a card Muse creates or moves shows up on your board, and a card you move updates the issue for Muse. Status, priority, and due dates ride on labels. The exact convention both sides follow is in BOARD.md.

No token yet? The boards work offline with local cards marked Local, grouped into a board per project name and seeded with BlockPlanner starter cards plus a placeholder for each repo. Local cards save on this Mac, stay on the Local board while GitHub sync is on, and come back as project boards if you remove the token later.


## Build and run on Hylian

You need Xcode command line tools with Swift 5.9 or newer. macOS 14 or newer is required. Your macOS 27 setup is fine.

1. Unzip BlockPlanner.zip.
2. Open Terminal.
3. Go to the unzipped BlockPlanner folder.
4. Run this command:

```sh
./build.sh
```

5. Launch the app:

```sh
open BlockPlanner.app
```

6. Optional. Move BlockPlanner.app to Applications:

```sh
cp -R BlockPlanner.app /Applications/
```

## First launch

1. Open Dashboard.
2. Click Connect Calendar and Reminders.
3. Allow Calendar access.
4. Allow Reminders access.
5. Allow notifications if you want reminder alerts.
6. If you decline, the app shows sample quests and stays usable. You can grant access later in System Settings under Privacy and Security.

## Header art

Four original scenes ship inside the app: Sunrise Island, Cherry Grove, Dusk Cabin, and Cave Base. Settings has a Header art picker with these choices:

1. Automatic by time of day. Sunrise Island in the morning, Cherry Grove by day, Dusk Cabin in the evening, Cave Base at night. This is the default.
2. Dusk Cabin, Sunrise Island, Cave Base, or Cherry Grove to keep one scene all day. Clicking a thumbnail in Settings picks it too.
3. Drawn Scene for the original scene drawn in code, with its own day and night cycle.
4. My Own Art to use your header image from Pictures/BlockPlanner. Automatic always uses the bundled scenes, even when your own header file exists, so the choice is explicit.

Whichever art you pick, the greeting headline, weather chip, hearts, XP bar, and animated rain, snow, and storms stay on top.

## Moon phases

The moon lives in the scene wallpaper and nowhere else. There is no badge, no panel, no calendar mark, and no label. A large soft moon sits low in the center right sky, tinted by dusk purple with a warm pink rim, veiled by haze over its lower half and thin clouds drifting across, so it reads as part of the background art.

Its shape follows the real phase, calculated from the Moon and Sun positions. Waxing means the right side is lit. Waning means the left side is lit. It is present at dusk and night, and fades to almost nothing in bright daytime and sunrise scenes. Rain, snow, fog, and heavy cloud veil it further, like the real sky.

## Your own art

Block Planner bundles no game assets. Shipped art is original, generated scenes plus a scene drawn in code. If you want your own images in the planner, put them in this folder on your Mac:

```text
~/Pictures/BlockPlanner/
```

Settings has a Your own art section with an Open asset folder button that creates the folder if needed, a Reload button, and a list of which files were found. The app also checks the folder every launch. Any file you skip keeps the built in stylized look.

| File name | Where it shows | Suggested size |
| --- | --- | --- |
| header.png or header.jpg | Dashboard scene background when Header art is set to My Own Art, with headline, day and night tint, and live weather animated over it | 2400 by 760 or wider, landscape |
| logo.png | Top of the sidebar, replacing the voxel cube | 512 by 256 or square 512 by 512, transparent PNG works best |
| grass.png | Accent strip on grass and leaves panels | 256 by 256 |
| dirt.png | Accent strip on dirt panels | 256 by 256 |
| stone.png | Accent strip on stone panels | 256 by 256 |
| wood.png | Accent strip on wood and planks panels | 256 by 256 |
| cherry.png | Accent strip on cherry panels | 256 by 256 |

Tips:

1. File names must match exactly, lowercase.
2. Textures render crisp with no smoothing, so small square textures stay sharp. 16 by 16 or 64 by 64 sources upscale cleanly.
3. Your header art gets a soft dark gradient at the top and bottom so the greeting and weather chip stay readable, plus a purple tint at dusk and a navy tint at night. Rain, snow, and storms still animate over it.
4. After adding or changing files, click Reload in Settings. No rebuild needed.

## Data

1. Calendar events live in Apple Calendar.
2. To dos and reminders live in Apple Reminders.
3. Finances, goals, habits, XP, sound choice, header art choice, weather place, local board cards, and chosen GitHub repos save locally in Application Support under BlockPlanner. The GitHub token saves in the macOS Keychain only.
4. Weather place name, latitude, and longitude can be edited in Settings.

## Notes

1. The build script uses Swift Package Manager, assembles a real .app bundle, copies sounds and header scenes into the bundle, and ad hoc signs it for local use.
2. If Gatekeeper complains because the app was downloaded and ad hoc signed, right click the app and choose Open once.
3. EventKit permission prompts need the app bundle. Running the raw executable without the bundle may skip proper prompts, so use build.sh and open BlockPlanner.app.

## Appearance

Settings has an Appearance picker: Auto follows your Mac, Light keeps bright frosted panels, and Dark uses deep navy panels with soft white text. The sidebar and header art keep their look in every mode. Your choice saves with the rest of your planner data.

## Living dashboard

Version 0.6.0 makes the Dashboard alive. The scene header expands into quiet space, growing taller on light days and tall windows, and a meadow below the panels fills whatever room is left instead of leaving blank background.

Birds cross the header in a flock, butterflies drift during the day, and fireflies pulse at night. A bunny, fox, sheep, chicken, and cat roam the meadow on slow paths. Rare surprises pass through occasionally: a golden bird, a shooting star, a rainbow arc, or a distant dragon.

Tap any creature. Each of the twelve Easter eggs celebrates with a toast, first discovery earns 25 XP, and Settings keeps a discovery log under Living dashboard with toggles for ambient creatures and rare surprises.
