# Screens

Capture each screen the finished plan changed, so the user sees the result. This happens at the plan's end, not after each slice.

## 1. List the screens

Read the plan's steps, every slice included, and this run's units. A **screen** is any visual output that the plan's work changed and that can be saved as an image: a page, view, dialog, or state of one, and also a rendered document, a chart, a generated image, or a 3D model. It is what a step's files render, or how a step's criteria say it looks or behaves. List each with the state that shows the change (an empty list, an open dialog, an error), in the plan's order.

With no screen on the list, the block's line is `Screens: none changed`. Skip the rest.

## 2. Gather what the capture needs

When the user in this conversation, or the repo's instructions, say not to run the project, run nothing: the block's line is `not captured: <the user | the repo's instructions> said not to run the project`.

Read `references/look-rules.md` first and follow it for everything the capture runs, with one exception: the images themselves go to the folder beside the plan that step 3 names. Then gather:

- **A tool that can capture each output**, from the repo or the host: a browser, a simulator, or the repo's own render command. With none, the capture is `not captured: no tool that can capture it`.
- **How to start or render it**, and an app's address.
- **How to sign in**, when the screens need it: a test account that the repo's instructions, seed data, or example config define. Sign in with nothing else.
- **How to reach each state**: through the app with the data it has, unless the repo's instructions allow changing that data. List a state it can't reach as not captured.

A missing fact ends the capture: the block's line is `not captured: <the missing fact>`.

## 3. Capture

Use an app that is already running only when it reloads by itself or the repo's instructions allow restarting it. Otherwise start one from this tree, or list its screens as not captured. Once the capture ends, stop what you started or leave it running, as the invariant says, and close the browser session you opened.

Save one PNG per screen to a folder beside the plan, named after the plan's file with `-screens` in place of `.md`, overwriting files from an earlier run. Name each file by the order and the screen: `01-person-page-life-tab.png`. Where the host can show images to the user, show them too.

When a step fails (the app won't start, a sign-in is refused, a page errors, a render fails), stop the capture there and keep what was saved.

## The Screens block

`SKILL.md`'s report holds this block where its template names it:

````
Screens: <n> of <n> captured in <the folder's path> | none changed | not captured: <why>

- <file name>: <the screen and the change it shows>
- <screen>: not captured: <why>
````

The list has one bullet per screen from step 1. Leave it out when nothing was captured.
