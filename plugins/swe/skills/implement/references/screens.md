# Screens

Capture each screen the finished plan changed, so the user sees the work running. This happens at the plan's end, not after each slice.

## 1. List the screens

Read the plan's steps, every slice included, and this run's units. A **screen** is a page, view, dialog, or state of one that a user sees and that the plan's work changed: what a step's files render, or how a step's criteria say it looks or behaves. List each with the state that shows the change (an empty list, an open dialog, an error), in the plan's order.

With no screen on the list, the block's line is `Screens: none changed`. Skip the rest.

## 2. Gather what the capture needs

- **A browser tool** the host offers that can load a page and save a screenshot: a browser pane, a browser MCP server, or a command such as `playwright-cli`. With none, the capture is `not captured: no browser tool`.
- **How to start the app** and **its address**, from the repo's instructions, else its README, launch configuration, or scripts.
- **How to sign in**, when the screens need it: a test account that the repo's instructions, seed data, or example config define. Sign in with nothing else.
- **What data you may change** to reach a state: what the repo's instructions allow. Where they say nothing, reach each state through the app with the data it has, and list a state it can't reach as not captured.

A missing fact ends the capture: the block's line is `not captured: <the missing fact>`.

## 3. Capture

Use the app when it is already running. Otherwise start it as the repo says. Once the capture ends, stop it or leave it running, as the invariant says, and close the browser session you opened.

Save one PNG per screen to a folder beside the plan, named after the plan's file with `-screens` in place of `.md`, overwriting files from an earlier run. Name each file by the order and the screen: `01-person-page-life-tab.png`. Where the host can show images to the user, show them too.

When a step fails (the app won't start, a sign-in is refused, a page errors), stop the capture there and keep what was saved.

## The Screens block

`SKILL.md`'s report holds this block where its template names it:

````
Screens: <n> of <n> captured in <the folder's path> | none changed | not captured: <why>

- <file name>: <the screen and the change it shows>
- <screen>: not captured: <why>
````

The list has one bullet per screen from step 1. Leave it out when nothing was captured.
