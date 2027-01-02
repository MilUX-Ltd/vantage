![Vantage](assets/vantage-banner.svg)

# Vantage Field Guide

What the console does, screen by screen, and what happens underneath when you press the
button. The screens are from console 2.71.0, captured on 2 January 2027 with made-up servers.

Vantage is MilUX's operations console for a whole TAK estate: one place to build, watch,
operate, upgrade and federate every TAK server you run, from a browser. It turns a fresh
Ubuntu server into a running TAK server without an open shell, then grows with you.

Three ideas shape everything:

1. **Health is what a service produces.** The checker never trusts a green light from
   systemd. It looks at what each box actually serves: ports answering, certificates valid
   on the wire, tilesets present, federation carrying traffic.
2. **A catalogue, never a remote shell.** Every operation is a single-purpose SSH key
   locked to a forced command, handing one validated request to a privileged wrapper on the
   box that re-validates it again. Two gates, both on the box's side.
3. **The operator sets the leash.** A connected AI reads the estate and the Knowledge
   Vault, and does exactly as much as you allow: look only, suggest (a person confirms), or
   act by itself, chosen per connection, changeable any time, everything audited.

## Finding your way round

The mountain at the top of every page is the state of your servers. A **blue** sky means all is
well, **amber** that something needs a look, **red** that a server is down, and **grey** that
the console has not been able to check for a while. The sentence in it always says the same
thing in words, so nobody has to read the colour.

There are four tabs:

| Tab | What is there |
|---|---|
| **Overview** | What needs doing, and your servers |
| **Servers** | Every server, adding one, links between servers, updates, and the record of what was done |
| **Knowledge** | Files, Notes and Sharing |
| **Settings** | Password, AI assistants, what this console may do, details for new servers, role, colours |

If you knew the older console: Deploy is **Add a server** on the Servers tab. Operations is the
Servers tab. Federation is **Links between servers**. File store is **Files**, Knowledge Vault
is **Notes**, and AI Connections and Customize are both under **Settings**. The old addresses
still work.

## First run

![The first screen on a fresh install.](assets/screens/01-the-welcome-gate-on-a-fresh-install-nothing-else.png)
*The first screen on a fresh install: choose the operator password.*

![The Overview before there is a server: the details a build needs, on one page.](assets/screens/02-the-empty-overview-is-the-build-screen-release-i.png)
*The Overview before there is a server: the details a build needs, on one page.*

The first screen asks you to choose the **operator password**, and nothing else is reachable
until you do. It signs you in, and you are asked for it again before anything that cannot be
undone. Three or four unrelated words make a strong one you can type. Forgotten it? Root on
the box deletes `/etc/vantage-console/auth.json` and this screen returns.

Signed in, the empty Overview is where you build your first server. It needs:

1. **The TAK Server file.** The `.deb` from your own tak.gov account. TAK Server is licensed,
   so the console never fetches or includes it. Once uploaded it is offered to every later
   build and upgrade.
2. **The server's name.** The public name devices will connect to, an email address for
   certificate notices, and the organisation details that go on its certificates. The console
   checks the name as you leave the field and says whether it points at this machine. You can
   set a certificate password or leave it blank to have a strong one made.
3. **First handsets, if you want them.** Their QR codes are made when the build finishes.

**Twenty to thirty minutes is normal**, most of it in the first stage (a full system update)
and the last (TAK Server's first start, which can be quiet for fifteen minutes). You can
refresh or leave: the build carries on, and the Overview links back to its log. If TAK Server
is already running on the box, the console offers to look after it and installs nothing.

When it finishes, scan a QR code with ATAK. The handset collects its own certificate and
appears on the map.

## Overview

![The Overview: what needs doing first, then each server in a line.](assets/screens/05-the-estate-after-the-build-one-healthy-server-ch.png)
*The Overview: what needs doing first, then each server in a line.*

**To do** comes first: each thing that needs a person, what happens if it is left, and one
button that leads to it. Below it, **Your servers** lists each box with its state in words:
Working, Needs a look, Cannot be reached, Turned off or Not built yet. The worst is at the top.
A box waiting for its first build is never counted as a fault. **More** on a row opens its
quick links and its software against the baseline.

## A server's page

![A server's page: what needs attention, then how each part is doing.](assets/screens/06-a-server-s-page-health-in-full-software-against-.png)
*A server's page: what needs attention, then how each part is doing.*

Everything about one box, in five short sections: **Health**, **Handsets**, **Software**,
**Security** and **Manage**. Health opens first, with anything wrong at the top and every check
behind **Show all checks**. **Add a handset** is at the top of the page. A box with no TAK
Server on it yet shows one thing instead: **Build this server**.

**Turned off.** Under Manage. Mark a box turned off when it goes into store:
while it is turned off, this console does not report it as a fault for being absent, it is
left out of what needs doing, and its row reads Turned off. Nothing is done to
the box, so it works whether the box is on, off or already gone, and one press marks it
turned on again. The mark mutes absence only: if the box answers, its own verdict stands
and the page says the mark and the box disagree, because a box that is on and failing is a
fault wherever it is stored. The box running the console you are looking at is never offered
the mark - a console cannot report its own box being down.

**Add a handset.** Name, group, confirm with the operator password, and
you get a QR code (with Save QR and Save iTAK line buttons) plus the device's one-time
password. Groups matter: devices see only their own group's traffic.

**Credentials.** Lists itself on arrival: every client certificate and enrolment token
this box has issued, names and dates freely, the secrets gated behind the operator
password for re-download. **Show certificate password** is a gated action beside them -
what a device asks for when importing a `.p12`; revealed on screen, audited, and honest
on a box the console did not build.

**Modules** shows what else the box runs - CloudTAK's web map and missions stack, MediaMTX
for video - with one-press install where the box has a public name (and a plain sentence
telling you to set one where it does not). **Security posture** reads the box's hardening
state and offers Harden / Revert as stated, confirmed steps; **firewall drift** is its own
read-and-reconcile pair. **Upgrade TAK Server** takes a package straight from the shelf -
a picker that fills the name and checksum itself, and an upload control right on the card -
then backs up CoreConfig, certificates and the database, installs in place, migrates the
database (PostgreSQL major jumps included), and waits out the long first boot. A failed
upgrade is recovered by pressing Run again; every step heals half-done state. **Manage** holds the display name, whether the box is turned off, and
**Remove this box from the estate** (password-gated, and it touches only the console's records, so
it works whether or not the box still exists).

## Adding a server

![Adding a server: six short screens, one question at a time.](assets/screens/07-the-deploy-wizard-bootstrap-access-package-ident.png)
*Adding a server: six short screens, one question at a time.*

Press **Add a server** on the Servers tab. There are six short screens:

1. **Machine.** This computer, a box that is already connected, or another machine.
2. **TAK Server file.** Choose one you have uploaded, or upload it.
3. **Name and certificate.** The name handsets connect to and who can reach it.
4. **Extras.** CloudTAK, video and the rest. All optional.
5. **Handsets.** Who connects first. Optional.
6. **Check and build.** Everything you chose, on one page. Tick **Dry run** to see every step
   with nothing changed. Nothing is built until you press the button here.

**Next** says what is missing when something is. A deployment is saved on the console as you
go, so an unfinished one can be reopened where you left it, and a running build's log
reattaches. A box that is already connected needs its TAK Server file on that box before it
can be built; the page says so.

The build is staged and can be run again: finished stages are skipped. It refuses to install
over a working TAK server. The script is sent fresh each time with its checksum, the box
checks it before running it, and every value is checked again there.

**Start by pasting the plan.** If the box was prepared with the pre-install planner, the first screen
takes the line it gave you and fills in the name, label, address, admin user,
posture and components at once. The console prints what it understood in plain language before
anything is saved, so the code saves typing without ever acting unlooked at. The one field it
deliberately leaves blank is the address this console must reach, because on a box that has
just joined a private network that address did not exist when the plan was made.

**Reaching the box** is the journey's one terminal moment, and the wizard owns it. The
admin user is root *or any passwordless-sudo user* - no need to enable root SSH. Choose a
console-minted keypair and the wizard renders the exact placement command, already
targeted (`ssh <user>@<address> '...'`), with a Copy button: run it from any machine that
reaches the box, press **Test the connection**, and everything after is in the browser.
(Uploading or pasting a key that already reaches the box works too - either way the key
is held root-only, used for this build alone, and destroyed the moment a live run
succeeds.) The package is pushed to the admin user's own home and verified by hash at
both ends; the provisioner is told the path the push actually used.

**Enrol a server I already run** joins an existing TAK server for monitoring and
management - nothing installed, the bootstrap key shredded after enrolment. **Or deploy
infra-TAK instead** hands the box to the infra-TAK installer for a single-box stack that
its own console then manages.

## Servers

![The Servers tab: every server, links between them, updates and the record.](assets/screens/08-operations-with-the-tak-server-group-open-real-a.png)
*The Servers tab: every server, links between them, updates and the record.*

The same servers the Overview lists, with the same links, plus **Add a server**, **Links
between servers**, **Updates** and the record of what has been done. Open a server to act on it.

**How actions work.** This is a list of known operations, never a remote shell. Each action is
one reviewed, pinned script behind its own key. The console chooses when it runs, never what it
does. It points out software that has fallen behind and waits for you to press the button;
nothing here acts on its own. Reading runs on one click. Anything that changes a box says what
it will do and asks again, and anything that makes or reveals a credential needs the operator
password. Every run and every refusal is recorded. Adding an action is a deliberate job on the
console box, described in `console/actions/`.

## Links between servers (federation)

![Links between servers, and the map.](assets/screens/09-the-federation-map-with-one-server-external-fede.png)
*Links between servers, and the map.*

The map shows managed servers, external federates seen on the wire, and the federation
between them. Drag a node to arrange; drag the connect handle from one server to another
to federate, with enable, connect and CA trust as stated, confirmed steps.

Two servers that have each dialled the other are one federation, drawn as one line with an
arrowhead at each end. **An arrow shows who dialled whom, and one arrow is a complete
link**: federation is not one-way, so events cross both ways once the connection is up and
both sides share a group. A line with no arrow is a federate the servers can see connected
that was not set up from this console, so nobody here knows which side dialled.

Every link says what crosses it, because a federation link with no shared group is
connected and carries nothing, silently. Group sharing is its own gated action, run on both
sides; the map reports the group this console set and says plainly when it is set on one
side only. Under the map, the same links are listed as a table: servers, direction,
connection, what crosses, and where it dials.

A link reads **live** only when the checker can see the far end in that server's connected
peers. A server with one federate and five recorded links shows one live link, not five.

## The Meshtastic mesh: Mesh Manager

The mesh is not a console tab. Radios, trackers, channels, firmware and the map of what
the gateway can hear belong to Mesh Manager, a standalone application that runs on the box
carrying the gateway radio, with a screen of its own. A box running it shows a **Mesh
Manager** link on its Overview row and on its server page, beside CloudTAK's, on port 8093.

The Overview row still shows the mesh line, and only when it has something honest to say:
a gateway that has forwarded traffic shows the node count; a running gateway that has never
forwarded shows quiet, because a service being active proves nothing about a radio mesh.
The proof that matters is a marker from a tracker on a client that signed in normally.

Mesh Manager installs with its own installer today; installing it from this console as a
module, the way CloudTAK is, is the join still to come.

## Files

![Files: folders for maps, mission packs, phone apps and TAK Server files.](assets/screens/10-the-file-store-the-uploaded-tak-release-on-the-t.png)
*Files: folders for maps, mission packs, phone apps and TAK Server files.*

The estate's shelf, browsed like a desktop file manager: shelf tabs (tak-server,
mission-packs, map-packs, software) that stay put with the current one lit, sortable
columns, type icons, friendly dates, double-click to open or download, and a selection
toolbar - Download, Move, and a Delete that looks like what it is. Server packages record
sha256, size and architecture on arrival, and every push to a box is verified at both
ends. Devices browse the same shelf directly: **/eud** is a read-only downloads page for
phones and EUDs on the estate network - software, mission packs, map packs - with a QR on
the Files page that opens it on a device.

## Notes: the Knowledge Vault

![Notes: folders on the left, the note you picked on the right.](assets/screens/11-the-knowledge-vault-after-scaffolding-the-deploy.png)
*Notes: folders on the left, the note you picked on the right.*

![How notes link together, drawn as a graph.](assets/screens/12-graph-view-the-deployment-pack-s-shape-wikilinks.png)
*How notes link together, drawn as a graph.*

The estate's knowledge, readable and writable in the console, and what a connected agent
reads to answer "what do I need to know here?". An empty vault opens with **Start from a
template**: a Deployment pack (orders, locations, people, equipment, reports, reference,
with seed notes), an Exercise pack, Blank with guidance - or paste your own folders-and-
notes structure as JSON. Nothing you later write is ever overwritten by a template.

The tree browses folders and notes; markdown renders properly; wikilinks navigate; **New
note** creates instantly and **Rename** names it after the fact - no dialogs. Deleting a
note is undoable: it moves to a trash the Undo button restores from, which matters in a
vault whose changes sync onward. **Graph view** draws the vault's shape - folders gold,
notes green, `[[wikilinks]]` between notes as warm links; click a note in the graph to
open it.

One set of notes is special: **Agent Context**, under Settings, AI assistants, seeds itself with three notes - Identity,
Standing Orders, About this estate - and every connected AI reads them before answering.
Shaping your assistant is just editing notes.

## Sharing: the vault between boxes

The Sharing page is where the vault travels from this box to the others. It leads with a
one-line verdict on sharing on this box - on, off, or not readable, and why - with each
warning carrying the button that fixes it (**Protect it**, **Turn it off**, **Start at
boot**) and the control that turns sharing on or off. Sharing on means the boxes reconnect
and catch up on their own, and it comes back on by itself after a restart.

**Which boxes get which folders** is a grid: one row per folder in the vault, one column
per box, a tick in each cell. Tick a folder for a box and that box takes it and puts its copy
in its own vault; from then on the two keep it current both ways, and a note edited on the
box comes back here. Untick and the box keeps what it has; nothing is deleted. Tick the same
folder for a second box and the console introduces the boxes to each other for that folder,
so two forward boxes keep each other current while the firm base is out of reach, and both
reach back when they can. A box the engine does not know yet shows **Pair** in its column:
one press, over the enrolment channel the box already holds, and the box has the engine
(installed from the release if it had none), is hardened, and is known here by the identity
it reported. There is no password on this page; the sign-in that reached it is the gate, and
every press is audited with the folder, the box and who pressed.

**Where each folder has got to** lists only the shared pairs, a glance word first (current,
catching up, waiting, conflict), with when each line was last read. If sharing cannot be
read, every line says when it was read last and nothing shows a zero it did not read.
Earlier versions of a changed file are kept on the box for twelve months; a conflict keeps
both copies and asks a person to settle it, here, with **Keep this console's copy** or
**Keep the box's copy**.

Every press answers where it was pressed, in words, and the answer stays across a reload.
The engine's own name and the folder ids live under "Details for support", not in the
sentences you read.

## Vantage Deployed: knowledge on the handset

Vantage Deployed is the companion Android app. It carries a deployment's knowledge vault
and its mission and map packs onto a phone or tablet, keeps them in step with the box over
a signed link, and lets an operator read, search, edit and query the vault in the field,
offline. Its source is under `deployed/`; the app itself reaches devices from
Files, never from the console over the wire.

**Enrol a handset.** The Sharing page ends with Handsets on this box: this is where handsets
join the box. Enrol a device names it and the deployment or deployments it should carry, and mints
a single-use QR that lives for minutes. The holder opens Vantage Deployed, scans it, and
reads back a six-digit code shown large on their screen. You confirm that code against the
one on the page, and only then is the device on the roll. It is the Bluetooth-pairing
gesture, a number a person can actually say rather than a fingerprint to recite. Revoke
ends the binding when a deployment finishes; the device is refused from then on.

**What a device receives.** Exactly its deployment's folder from the Knowledge Vault, at
or below the content ceiling it was enrolled with, together with every pack shared to that
deployment from Files. What the handsets get, on the Sharing page, spells this out
per handset. Sharing is decided where the content lives: a folder in the vault, and **Packs
shared now** on the Sharing page. Nothing else on the box is visible to the device.

**On the handset**, the app opens on the vault's ways of working. Ask gives a grounded
answer drawn from the notes the device holds, entirely offline; with an on-device model
provisioned it writes the answer, and without one it surfaces the closest notes, always
filtered to the content ceiling and failing closed. Vault Viewer shows the deployment's
notes as a tree with markdown rendered and wikilinks you can follow. Knowledge graph draws
the deployment's entities and orders, coloured by kind. Capture records a person, place or
note. Packs hands a mission or map pack to ATAK through the share sheet. Sync pulls what
changed and pushes local edits.

**Editing in the field.** A note edited on the handset reaches the box on the next sync,
based on the version it was received at. If the box changed the same note in the meantime,
the vault keeps one version and stages the other for the operator to settle on the
Conflicts screen: keep mine, or take theirs. The vault never holds two copies of a note.

**One device, several deployments.** A device may carry more than one deployment and syncs
all of them; the operator then picks which to view, so the viewer and graph show a single
operation's detail while everything stays current underneath.

**Off the network.** Where a kit has LoRa radios, the mesh bearer carries vault content to
the handset with no network at all, one file at a time. The signed link, the deployment
scope and the content ceiling hold the same over the mesh as over IP. The app is designed
for landscape, because the device is expected to ride on the chest.

## AI assistants

![AI assistants: what is connected, and how to connect one.](assets/screens/13-the-agent-hub-the-autonomy-dial-explained-three-.png)
*AI assistants: what is connected, and how to connect one.*

Under Settings. You choose how an assistant connects and how much it may do. Nothing here bills
you for the AI: you bring your own.

**What it may do** is set for each connection. **Look only** reads the servers and notes and
changes nothing. **Suggest, you confirm** puts suggestions on this page for you to run; it is
the default. **Act by itself** runs the actions it is allowed, each one recorded under its name.
An action that asks for your operator password still waits for you, whatever the setting.

**Claude or another app** connects over MCP: point any MCP-capable agent at the console - Claude Desktop
or Claude Code from any machine that can reach this address; claude.ai and Cowork custom
connectors need the console on a public HTTPS address. Create a connection and the
console mints a token - shown once, stored only as a hash, revocable - with the exact
config to paste, and a **Test from this browser** button that proves the token before you
wire anything. The tools an agent gets: estate health, server detail, credentials (names
only), the action catalogue, vault search and read, and its own standing context - plus
propose or run, by autonomy.

**Built-in chat (API key)**: paste an Anthropic-compatible key and a chat appears right on the page. The
assistant reads the estate and the vault before answering, at the autonomy you set; the
conversation is kept on the console, so a refresh loses nothing, and New conversation
clears it deliberately. Your key, your cost, stored root-tight on the box.

**Assistant on a server** is the standing-assistant route for closed networks
and local models; it connects over MCP like any other, and the managed install is next on
the roadmap.

**What they did**, at the bottom, shows every tool call, proposal, act, connection
and revocation as it happens - the leash, visible.

## Settings

Each setting is one line that says how it stands, with a button to change it: the password, AI
assistants, which actions this console may run, the details used for new servers, this console's
role, and its colours. The details are entered once and fill in every later build. A console
installed from this one starts with the same colours and details.

## Vantage updates

**Updates** on the Servers tab: what Vantage release this box runs, and what the public
repository publishes. Press **Check GitHub for updates** and the console asks
`MilUX-Ltd/vantage` what its current release is, then tells you whether you are on it.

The check happens only when you press it. The console does not poll GitHub, download
anything, or send any credentials; a box with no route out says it could not reach GitHub,
which is not a fault. Two version numbers are in play and the panel keeps them apart: the
**Vantage release** (the public line, `0.9.x` through the beta) and the **console's own
version**, which moves faster as the product is built.

A release declares what it ships in a `VERSIONS` manifest, so the panel does not stop at
"a newer Vantage exists": it lists each component the release pins, what your baseline says,
and which boxes are running something else. **Adopt this release as the baseline** sets the
baseline to what the release ships, so the drift shown on the Servers tab is measured against what
is published rather than values typed in by hand. It changes no box.

**Download this release to the shelf** fetches the published archive, checks it against the
checksum published beside it, and stops there. Staging is not applying: nothing is installed
and no box is touched. What that check proves is that the archive arrived whole; it is a
checksum, not a signature, so it guards against a broken download rather than a compromised
publisher.

**Install it on this box** then applies a staged release here. The console restarts as part
of it, so the page drops for a moment; reload and the result is shown. If the new version
does not come up within its window, **the previous one is put back automatically** and the
panel says so. The version it replaced is kept, so there is always a way back.

**Update the checker on every box** pushes this console's health checker across the estate,
so boxes stop reporting against a stale one and the versions on Overview mean something. It
pushes only the checker: installing a console rewrites the address a box listens on, and that
is not something to guess for a box you configured deliberately, so the consoles on the boxes
are left for you to redeploy one at a time from their own pages.

**Copy it to a USB stick** writes the staged release onto a stick, and **Files > Import
software from a USB stick** takes it off again on the other side. A release carried in lands
on the same shelf a downloaded one does, so installing it is the same act either way. That is
what makes a box with no internet updatable rather than only rebuildable.

## Building a server with no internet at all

A TAK server needs more than the console: PostgreSQL, PostGIS, a Java runtime, and apt to
resolve the TAK package's own dependencies. On a disconnected box none of that can be
fetched, so it travels with you.

**While you still have internet**, on an Ubuntu box of the same release as the target:

    sudo vantage-build-offline-bundle --deb /path/to/takserver_<version>.deb

That collects the packages the build needs *and everything they depend on* (apt works out the
dependencies; a hand-written list goes stale silently), builds a real package index, and
carries the TAK Server package you point it at. TAK Server is licensed, so it is never
downloaded, only carried. Copy the whole folder to a stick, along with the Vantage release.

**On the offline box**, with no network at any point:

1. Install the console from the release archive, as above.
2. Put the TAK Server package on the shelf: *Files > Import software from a USB stick*.
3. Build, pointing the provisioner at the bundle:

        sudo vantage-tak-provision.sh --deb <takserver.deb> --offline-repo /media/usb/vantage-offline-<...>/apt ...

The bundle becomes a local apt repository, so apt resolves dependencies exactly as it would
online and a missing one is a clear error before the build rather than a broken server after
it. A bundle only installs on the Ubuntu release and architecture it was built for, and it
records both so the far end can refuse a mismatch.

**The certificate on an offline build.** Let's Encrypt proves control of a public name over
the public internet, which a disconnected box cannot do, so that step is not attempted. The
box uses the certificate its own CA issued during the build instead, on all three connectors:
8089 for CoT, 8443 for web and admin, and 8446 for device enrolment. Everything works,
including enrolling handsets; what you do not get is a *browser-trusted* certificate, so
browsers and devices will warn the first time. On a closed network that is unavoidable and
expected, not a sign the build went wrong. Use `--no-letsencrypt` to make the same choice on
a connected box.

The optional modules (CloudTAK, MediaMTX, offline maps, Node-RED, Ollama) still fetch what
they need when they install, so leave them out of a disconnected build: declare the box's
loadout as TAK Server only and its health checks will read "not fitted" rather than failing.
They can be added later, from the server's page, once the box has a connection or their artefacts
have been staged.

## Modes: admin and client

One console build, one setting. **Admin** mode manages the whole estate: every enrolled
box, adding servers, enrolment and links between servers. **Client** mode manages only its own box: install and
configure this box's own TAK Server, its certificates, groups, loadout, and its own
settings, and nothing beyond it. A new install comes up in client mode; the estate console
is admin.

Change it under Settings, This console's role. Switching it asks you to confirm, takes the
operator password, and reloads so the new surface shows.

**A standby admin** is more than a mode. On a box's server page, *Standby admin* gives that
box its own keys, authorises them on every box in the estate, hands it the estate and then
switches it to admin, in that order. It ends up able to run the estate on its own, so losing
your main console is survivable. The keys are its own: taking them away later leaves every
other console working. If any box cannot be authorised the promotion stops and nothing on
the box changes, because a console that believes it is an admin and cannot act is worse than
one that never changed. Taking it back to client revokes its keys everywhere, and says
plainly if a box was unreachable and still holds them.

## Before any of this: the pre-install planner

The guide above starts at a box that already exists. Getting there - the kit, the router, DNS,
the certificate, the Ubuntu install - is **`PRE-INSTALL.md`**, and
**`PRE-INSTALL-PLANNER.html`** is that guide made interactive: one self-contained file that
runs from a stick with no server and no internet. It takes your details once, prints every
command with your own values in it, refuses to show a command that still has a blank in it,
and ends with the build plan you paste into Add a server.

**One thing it will tell you plainly:** a box that cannot reach the internet *during the build*
cannot be built from the console yet. Build it by hand from an offline bundle instead, as
above. Running disconnected afterwards is a different thing, and
is what the rest of this guide describes.

## Kiosk mode

For a box with a screen. The kiosk boots the box straight into its own console, full
screen, so powering it on lands on Vantage and asks only for that console's password. Install it and turn it
on or off from the box's server page (Kiosk), or build it into a fresh box at Install time.

**Getting out to a terminal.** The full-screen browser holds the keyboard, so the usual
Ctrl+Alt+F-key console switch does nothing. Instead the console shows an **Exit to
terminal** button (bottom right), and the shortcut **Ctrl+Alt+X**. Either stops the kiosk
and hands the screen to a normal login prompt.

**Getting back in.** Exiting only stops the kiosk for that session; it stays enabled. From
the login prompt, sign in and run:

    sudo systemctl start vantage-kiosk

and the console returns to the screen. A reboot also brings it back, since the kiosk starts
on boot.

## The security model

Per-action keys with forced commands; two validation gates on the box's side; the
operator password for anything that mints or reveals a secret; bootstrap keys destroyed
on success; agent tokens hashed at rest, scoped by autonomy, revocable in one click; a
sandboxed, unprivileged console process; everything audited. The console never phones
home. It contacts GitHub for a new release only when you press Check, or when an agent you
connected asks for the release position.

**A console on a box has its own password.** Installing one from a box's server page shows a
generated password once: write it down. A console with no password can only be claimed from the
machine it runs on. If you lose the password, set a new one on that box:

        sudo python3 /usr/local/lib/vantage-console/vantage-console-serve.py --set-password

A box's own console can run everyday actions on that box and on no other. It can never erase the
box or hand it to another console. Building a server, updating the health checker and installing
a console stay with the estate console.

**Actions can be switched on and off** under Settings, What this console may do. It takes the operator
password. A fresh install starts with everything on except erasing a server, making a standby
admin and authorising another console.
