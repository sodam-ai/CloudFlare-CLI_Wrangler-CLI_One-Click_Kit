# Easy Guide (detailed, for absolute beginners)

It's fine if computers and commands are new to you. Follow the steps below slowly.
Even when an English screen appears, you can look up its meaning here.

> This guide covers **install / run / use / how it works / quick start / prerequisites /
> download / troubleshooting / workflow / file & doc locations / commands / license**.

---

## Table of Contents

- [0. What is this?](#0-what-is-this)
- [0.5 Download + Unblock](#05-download--unblock-do-this-if-you-got-it-from-the-internet)
- [1. Prerequisites / required programs](#1-prerequisites--required-programs)
- [2. Install (once, at the very start)](#2-install-once-at-the-very-start)
- [3. Start (your everyday entry point)](#3-start-your-everyday-entry-point)
- [4. Quick start — full workflow](#4-quick-start--full-workflow)
- [5. Menu meanings (all items)](#5-menu-meanings-all-items)
- [6. How it works (what the kit does behind the scenes)](#6-how-it-works-what-the-kit-does-behind-the-scenes)
- [7. File & doc locations](#7-file--doc-locations)
- [8. Command reference](#8-command-reference)
- [9. Troubleshooting](#9-troubleshooting)
- [10. Uninstall](#10-uninstall)
- [11. FAQ](#11-faq)
- [12. License · Copyright · Commercial use](#12-license--copyright--commercial-use)

---

## 0. What is this?

- **Cloudflare** = a company that rents out servers worldwide, with a generous **free tier**.
- **Workers** = tiny programs that run on those servers.
- **Wrangler** = the **command-line tool** that builds and publishes Workers.
- **This kit** = a helper that turns Wrangler into a **press-a-number** menu.

In short: it lets you **make a tiny program and publish it to a real internet address
(`https://...workers.dev`)** — without knowing any commands.

---

## 0.5 Download + Unblock (do this if you got it from the internet)

Files downloaded from the internet (GitHub, etc.) may be locked by Windows for safety.
This causes double-click to do nothing, or a blue warning popup. Unlock it **once**.

**If you got a ZIP — the surest way:**
1. Right-click the ZIP file → **Properties**.
2. If you see an **"Unblock"** checkbox at the bottom, check it → **OK**.
3. Then extract the ZIP. All files inside will now be unblocked.

**If a blue "Windows protected your PC" popup appeared:**
- Click **"More info"** → then the **"Run anyway"** button.
  (Not malware — it appears because the publisher isn't yet registered with Microsoft.)

> Keep the folder somewhere easy like the **Desktop**.
> Fewer spaces / non-ASCII characters in the path means fewer problems.

---

## 1. Prerequisites / required programs

**What you prepare yourself (just one):**

| Item | Description | How |
|---|---|---|
| **Cloudflare account** | Free sign-up (email is enough) | https://dash.cloudflare.com/sign-up |

**What the kit handles for you (you don't do this yourself):**

| Program | What | Note |
|---|---|---|
| **Node.js** | The part Wrangler runs on | `INSTALL.bat` **auto-installs** if missing |
| **Wrangler** | Cloudflare's official CLI tool | Installed by `INSTALL.bat` |

**Already on your computer:**

| Item | Note |
|---|---|
| **Windows 10/11** | This kit is for Windows |
| **Internet** | Needed for install, login, deploy |
| **Web browser** (Edge/Chrome) | The login window opens here |

> Summary: the only thing you do yourself is **sign up at Cloudflare for free**.

---

## 2. Install (once, at the very start)

1. Double-click `INSTALL.bat`.
2. A black window opens and runs through 4 steps by itself. Wait.
   - (1/4) Check Node.js → (2/4) Check npm → (3/4) Install Wrangler → (4/4) Check version
3. When you see **"ALL DONE"**, install succeeded. The menu window opens by itself shortly after.

### If it says Node.js is missing
This tool needs a part called **Node.js**. If it's missing, `INSTALL.bat` tries to install it.
- **If auto-install works:** **close the window and double-click `INSTALL.bat` again.** (A fresh window is needed to detect Node.js.)
- **If auto-install doesn't work:** a web page opens. Click the big **"LTS"** button, install it, then run `INSTALL.bat` again.

> Installing downloads from the internet, so it can take **about a minute**. The window isn't frozen — please wait.

---

## 3. Start (your everyday entry point)

Double-click `START.bat` (the Korean-named `시작하기.bat` is the same). A guided menu appears.

**How to choose (very easy):**
- Move with the **↑ ↓ arrow keys**, land on the line you want, press **ENTER**. (You can't pick a wrong number — safe.)
- Once comfortable, just press the **number key** to pick directly.
- **★ green** = recommended now. **red** = careful (remove, etc.), asks once more.
- To close, press **Q** or **0**.

> The start screen **auto-detects your current state**.
> If Node.js is missing it shows only "Open installer"; if Wrangler is missing it recommends "Install now"; if you're not logged in it recommends "Log in" with a ★.

---

## 4. Quick start — full workflow

For your first time, this is the standard order. The start screen marks the next step with **★**.

```
 [2] Log in ──→ [4] New project ──→ [5] Test ──→ [6] Deploy
   │              │                   │            │
 browser login   create tiny program  preview PC   publish to a real URL
```

| Step | Press | What happens | Beginner tip |
|---|---|---|---|
| 1 | **2** | A web page opens to log in to Cloudflare | If the browser doesn't open, copy the http address from the black window |
| 2 | **4** | Creates a new project (a tiny program) | Pick with arrows + ENTER. Template = Hello World, language = JavaScript, last "Deploy?" = **No** |
| 3 | **5** | Previews it on your computer (test) | Open `http://localhost:8787` in your browser. To stop, press **x** (or Ctrl+C) |
| 4 | **6** | Publishes to the real internet (deploy) | When done, your `https://...workers.dev` address appears. Done! |

> **Test (5) vs Deploy (6):** Test is a preview visible **only on your computer**; Deploy is the real publish that **anyone can see**.

---

## 5. Menu meanings (all items)

### 5-1. START.bat / 시작하기.bat (guided arrow menu)

| No. | Menu | Meaning |
|---|---|---|
| 1 | Check version | See the current Wrangler version |
| 2 | Log in | Log in with your Cloudflare account |
| 3 | My account | Check your logged-in info |
| 4 | New project | Create a new tiny program |
| 5 | Test on my PC | Start the preview server |
| 6 | Deploy | Real publish |
| 7 | Log out | Sign out |
| 8 | Full menu | Open RUN.bat (advanced 21-item menu) |
| 9 | Remove this tool | Open UNINSTALL.bat (red · asks again) |
| 0 | Close | Quit |

### 5-2. RUN.bat (full 21-item menu — English + Korean)

`RUN.bat` shows English and Korean together. (For the easier arrow menu, use `START.bat`.)

**Setup / Account**
- 1) Check the Wrangler version
- 2) Update Wrangler to the newest version
- 3) Log in to Cloudflare
- 4) Log out
- 5) Show who I am (my account)

**Build / Run**
- 6) Make a new Worker project
- 7) Start a test server on my computer
- 8) Put my Worker on the internet (deploy)
- 9) Show my past deploys
- 10) Go back to an older deploy (rollback)
- 11) Watch live logs
- 12) Delete a Worker (caution: cannot be undone)

**Storage / Secrets**
- 13) KV storage tools
- 14) D1 database tools
- 15) R2 file storage tools
- 16) Secret value tools
- 17) Pages website tools

**More**
- 18) Type my own Wrangler command (for advanced users)
- 19) Open the Wrangler help
- 20) Open the Cloudflare website
- 21) Show my tool versions (Node, npm, Wrangler)
- 0) Exit

---

## 6. How it works (what the kit does behind the scenes)

In simple terms, the kit works like this:

1. **`START.bat` / `시작하기.bat`** (small files with only English letters) launch **`lib\start.ps1`** (the actual menu).
   - Why split it? The black cmd window can break Korean text, so the menu is handled by **PowerShell**, where text stays crisp.
2. When you pick a number, the kit runs the **real Wrangler command** for you (e.g. 6 → `wrangler deploy`).
3. Everything you create is saved inside the **`my-workers`** folder.
4. Login info is stored **only on your computer** (the `.wrangler` folder) and **never leaves it**.

> So the kit acts as "a translator that turns hard commands into easy Korean/English numbers."

---

## 7. File & doc locations

**Executable files (inside the kit folder):**

| Name | What |
|---|---|
| `시작하기.bat` | Korean start menu (recommended) |
| `START.bat` | Same (English name) |
| `INSTALL.bat` | Install (Node.js auto-included) |
| `RUN.bat` | Full 21-item menu (EN+KR) |
| `UNINSTALL.bat` | Safe removal |
| `lib\start.ps1` | The actual menu content |
| `my-workers\` | **Folder where your projects are saved** |
| `_backup\` | Backup of older versions |

**Documents (same folder, both MD and PDF):**

| Doc | Content |
|---|---|
| `README.md` / `README.pdf` | Korean summary |
| `쉬운-사용법.md` / `쉬운-사용법.pdf` | Korean detailed guide |
| `README.en.md` / `README.en.pdf` | English summary |
| `GUIDE.en.md` / `GUIDE.en.pdf` | English detailed guide (this doc) |
| `LICENSE` | Full license (Apache-2.0) |
| `NOTICE` | Third-party & trademark notices |

---

## 8. Command reference

You don't need to type these, but use it to see what the menu does behind the scenes.

| What | Command | Menu No. |
|---|---|---|
| Check version | `wrangler --version` | 1 |
| Log in | `wrangler login` | 2 |
| My account | `wrangler whoami` | 3 |
| New project | `npm create cloudflare@latest` | 4 |
| Test server | `wrangler dev` | 5 |
| Deploy | `wrangler deploy` | 6 |
| Log out | `wrangler logout` | 7 |
| Deploy history | `wrangler deployments list` | RUN 9 |
| Rollback | `wrangler rollback` | RUN 10 |
| Live logs | `wrangler tail` | RUN 11 |
| Help | `wrangler --help` | RUN 19 |

> To type a command yourself, use `RUN.bat` item **18 (type my own command)** and enter only the part after `wrangler`.

---

## 9. Troubleshooting

Most issues are solved by **① close the black window and reopen → ② run `INSTALL.bat` again → ③ restart the PC**.

| Symptom / message | Meaning / fix |
|---|---|
| `Node.js is not on this computer` | Node.js missing → `INSTALL.bat` auto-installs. When done, close the window and run again |
| `not authenticated` / `not logged in` | Not logged in → start screen **2 (Log in)** first |
| `command not found` / `is not recognized` | Tool not detected → close and reopen the window, then re-run `INSTALL.bat` |
| **Browser doesn't open** during login | Copy the **http address** in the black window into your browser's address bar |
| **Too many English questions** in new project | Pick with arrows + ENTER. Template "Hello World", language "JavaScript", last "Deploy?" = **No** |
| `address already in use` / `port 8787` | A test server is already running → press **x** in the other test window, then retry |
| `EPERM` / `permission` issues | Turn off antivirus briefly and retry, or move the kit folder **outside OneDrive** (e.g. Desktop) |
| **Korean shows as boxes/question marks** | Likely a cmd font issue → use **`START.bat` (arrow menu)**; the text is crisp there |
| Blue **"Windows protected your PC"** warning | See **0.5 Unblock** above → "More info → Run anyway" |
| Deploy fails with permission/account error | Check you are logged in (**2**), confirm with **3 (My account)** |
| Internet-related error | Check your connection → try again shortly |
| Still not working | Turn the PC off and on, then retry |

---

## 10. Uninstall

1. Double-click `UNINSTALL.bat` (or start screen item **9**).
2. Type `YES` in **capital letters** to remove Wrangler.
3. If it then asks "Also remove saved login data?", type `YES` only if you want to.
4. **Node.js and your projects (`my-workers`) are kept.** No worries.

> Removing keeps your projects and Node.js. It only cleanly removes the Wrangler program.

---

## 11. FAQ

- **Does it cost money?** Cloudflare has a generous free tier. Heavy use may incur charges — check Cloudflare's screens. (See section 12.)
- **Does my data leak?** The kit sends nothing outside. Login info is stored only on your computer.
- **The black window is scary.** It just shows progress. Only press the numbers you're guided to.
- **Can I make several projects?** Yes. Each is saved separately inside `my-workers`.
- **Does it work on Mac/Linux?** This kit is **Windows-only**.

---

## 12. License · Copyright · Commercial use

> These are the exact rights. Please read before any commercial use. (Full text: [LICENSE](./LICENSE), [NOTICE](./NOTICE))

### 12-1. This kit (the part we made)
- **Apache License 2.0** — © 2026 SoDam AI Studio.
- **Commercial use, modification, and redistribution are all allowed**, provided you follow Apache-2.0:
  - (a) include a copy of the **LICENSE**
  - (b) **state that you changed** any modified files
  - (c) keep existing **copyright / trademark / attribution notices**
  - (d) include the **NOTICE** file

### 12-2. Wrangler / create-cloudflare (made by Cloudflare)
- **MIT OR Apache-2.0** (per the npm registry, verified).
- This kit **does not bundle or redistribute** Wrangler. `INSTALL.bat` downloads it **directly from the official npm registry to your PC**. (So no Cloudflare code ships inside the kit.)

### 12-3. Node.js
- You install it separately; it follows Node.js's own license (https://nodejs.org/).

### 12-4. Trademarks (important)
- "Cloudflare", "Workers", and "Wrangler" are **trademarks of Cloudflare, Inc.**
- This kit is an **unofficial, independent helper** and is **not affiliated with, endorsed, or sponsored by** Cloudflare, Inc.
- Trademarks are used only to **describe what this kit helps you run** (Apache-2.0 §6; stated in NOTICE).

### 12-5. Commercial use — must know
- Using **the kit itself** commercially is free (Apache-2.0).
- However, **using the Cloudflare service** is governed by **Cloudflare's terms** (Self-Serve Subscription Agreement / Terms of Service), and **you contract directly with Cloudflare**.
- Going **beyond the free tier may incur charges**. Check usage and fees in the Cloudflare dashboard yourself.

### 12-6. Disclaimer (no warranty)
- This kit is provided **"AS IS"** with **no warranty of any kind**.
- The author is **not liable** for data loss, charges, or service interruptions. (Apache-2.0 §7–8)
- Always back up before important work, and check Cloudflare's pricing and terms yourself.

---

To go back to the start, double-click **`START.bat`**. Just follow the ★ on screen.
