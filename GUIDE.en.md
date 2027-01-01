# Easy Guide (detailed, for absolute beginners)

It's fine if computers and commands are new to you. Follow the steps below slowly.
Even when an English screen appears, you can look up its meaning here.

> This guide covers **install / run / use / how it works / quick start / prerequisites /
> download / troubleshooting / workflow / file & doc locations / commands / license**.
> Pictures and fuller explanations are in [README.en.md](./README.en.md). This guide describes release `v1.2.1`.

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
- **This kit** = a helper that turns Wrangler into a **click-a-button** window (screen text is in Korean).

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
| **Node.js** (22.19+) | The part Wrangler runs on | Button in the window, or `고급\INSTALL.bat` |
| **Wrangler** | Cloudflare's official CLI tool | Button in the window, or `고급\INSTALL.bat` |

**Already on your computer:**

| Item | Note |
|---|---|
| **Windows 11** | This kit is for Windows. Wrangler officially supports Windows 11 (Windows 10 was not checked) |
| **Internet** | Needed for install, login, deploy |
| **Edge or Chrome** | The dashboard window and login page open here |

> Summary: the only thing you do yourself is **sign up at Cloudflare for free**.

---

## 2. Install (once, at the very start)

The easiest way is to **double-click `시작하기.bat`** ("Start here"). A window opens and, if something is missing, shows an **install button**. Click it and wait.

If you prefer the black window, double-click `고급\INSTALL.bat`. When four steps finish with **"ALL DONE"**, the dashboard window opens. If Node.js was installed through winget, close the black window and run it once more so that it goes on to install Wrangler.

- The Node.js button installs **for your account only**, without an administrator prompt (official nodejs.org file, checksum verified).
- If Node.js is missing, `고급\INSTALL.bat` tries **winget** and **automatically accepts** winget's agreement prompts. If you do not want that, use the button in the window.
- "Node.js is too old" means your Node.js is below 22.19. Install the newest **LTS**.

> Installing downloads from the internet and can take **1–2 minutes**.

---

## 3. Start (your everyday entry point)

Double-click `시작하기.bat`. The **dashboard window** opens. Its labels are Korean:

| Part | What it does |
|---|---|
| Three boxes on top | Node.js · Wrangler · login status |
| **지금 할 일** (what to do now) | The one button to press next |
| **내 프로젝트** (my projects) | 만들기 create · 고치기 edit · 내 PC에서 보기 preview · 연습 dry run · 인터넷에 올리기 deploy · 기록 history · 사이트 열기 open site · 폴더 folder · 인터넷에서 내리기 take down |
| **도구** (tools) | update · log out · remove · full menu (black window) |

Closing the window ends it. A job already running is finished first.

### If the window does not open
A **keyboard menu** opens in the black window instead. Arrow keys + ENTER, or a number. **★ green** = recommended, **red** = careful. **Q** or **0** closes.

---

## 4. Quick start — full workflow

1. **로그인하기 (log in)** — a black window and your browser open. Press **Allow** in the browser, then **로그인했어요** in the dashboard.
2. **새로 만들기 (new)** — pick a kind (hello program / web page) and a name: **lower-case letters, digits and hyphens** only.
3. **고치기** (edit) opens the file in Notepad: `public\index.html` for a web page, `src\index.js` for the hello program. Save with **Ctrl+S**. **폴더** opens the folder for other files.
4. **내 PC에서 보기** — press `b` in the black window to open the browser, `x` to stop.
5. **인터넷에 올리기** — check the list of files that become public, confirm, and you get `https://...workers.dev`.

**What the window protects you from**
- Secret files such as `.env` in the public folder block the deploy.
- If the name already exists, you are asked before it is overwritten.
- **연습** checks without publishing.
- If the config connects an address (`route`, `routes`), you see it and must agree.
- If the config builds a container (Dockerfile), you must agree before practice or publish. These checks prevent mistakes, so do not run or publish a project from someone you do not know.
- A public folder outside the project is not published. Preview also asks first when it would touch your real account, data or outside code. A public folder containing a link (shortcut) file is not published.
- The secret-file check looks at **file names** in the **public folder** only. It cannot find a password written inside code.
- A new account needs a **workers.dev address** once; the window offers a button to open that screen.
- Deploying from the black window (keyboard menu 6, `고급\RUN.bat` 8) also asks when the name already exists.
- **Caution:** deploying from the black window **does not show the list of files that become public and has no final confirmation.** If there is nothing to ask, it publishes as soon as you type the folder name. If you are new, deploy from the dashboard window.

### Taking it down
1. Press **인터넷에서 내리기** on the project.
2. **Type the name** exactly as shown; only then does **내리기** become clickable.
3. A **black window** opens and asks `Are you sure you want to delete ...?`. Press **y** to delete or **n** to stop. (Enter alone means yes.)
4. If it says `currently in use by other Workers`, something else depends on it: press **n**.
5. Close the black window and press **지워졌는지 확인** (check it is gone). The address stops working. **This cannot be undone.** Your local files stay.

The button works only for things deployed **from this window**, while logged in to **the same account**. Delete anything else from the full menu (`고급\RUN.bat` 12).

**Take it down before you delete the project folder.** Deleting only the folder leaves the site online. If you then create the same name again, it shows **전에 같은 이름으로 올린 주소** (published before under this name), and taking it down there **deletes that earlier site.**

---

## 5. Menu meanings (all items)

### 5-1. Keyboard menu (when the window cannot open)

| No. | Menu | Meaning |
|---|---|---|
| 1 | Check version | See the current Wrangler version |
| 2 | Log in | Log in with your Cloudflare account |
| 3 | My account | Check your logged-in info |
| 4 | New project | Create a new tiny program |
| 5 | Test on my PC | Start the preview server |
| 6 | Deploy | Real publish |
| 7 | Log out | Sign out |
| 8 | Full menu | Open 고급\RUN.bat (advanced 21-item menu) |
| 9 | Remove this tool | Open 고급\UNINSTALL.bat (red · asks again) |
| 0 | Close | Quit |

### 5-2. RUN.bat (full 21-item menu — English + Korean)

`고급\RUN.bat` shows English and Korean together. The dashboard button **전체 메뉴 (검은 창)** opens it too. Storage, secrets, rollback, live logs and deleting things not deployed from the window are here.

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

1. `시작하기.bat` runs `lib\open_dashboard.ps1`, which starts a small server reachable **only from your own PC** (127.0.0.1) and opens the window.
2. Buttons run the **real Wrangler commands** for you.
3. Your projects live in **`my-workers`**. Published addresses are noted in `my-workers\.published.json`.
4. Wrangler stores your login **on your computer** (`.wrangler` folder). Commands run through the kit turn Wrangler's usage statistics off (the install and removal `.bat` files do not).

---

## 7. File & doc locations

**Executable files (inside the kit folder):**

| Name | What |
|---|---|
| `시작하기.bat` | Opens the dashboard ("Start here") |
| `고급\INSTALL.bat` | Install (Node.js auto-included) |
| `고급\RUN.bat` | Full 21-item menu (EN+KR) |
| `고급\UNINSTALL.bat` | Safe removal |
| `lib\` | Dashboard, keyboard menu, project templates (`lib\templates`) |
| `my-workers\` | **Folder where your projects are saved** |

**Documents (same folder):**

| Doc | Content |
|---|---|
| `README.md` | Korean full description |
| `쉬운-사용법.md` | Korean step-by-step guide |
| `README.en.md` | English full description |
| `GUIDE.en.md` | English step-by-step guide (this doc) |
| `TEMPLATE-PERMISSION.txt` | Extra permission for results made from the templates |
| `LICENSE` | Full license (Apache-2.0) |
| `NOTICE` | Third-party & trademark notices |

---

## 8. Command reference

| Button | What runs |
|---|---|
| Install / update Wrangler | `npm install -g wrangler@latest` |
| Log in / out | `wrangler login` / `wrangler logout` |
| 만들기 (create) | Copies a template from the kit into `my-workers` (nothing downloaded) |
| 고치기 | Opens the file in Notepad |
| 내 PC에서 보기 | `wrangler dev` |
| 연습 | `wrangler deploy --dry-run` |
| 인터넷에 올리기 | `wrangler deploy --strict` |
| 기록 | `wrangler deployments list` |
| 인터넷에서 내리기 | `wrangler delete <deployed name>` |

Deploying from the black window runs `wrangler deploy` (no `--strict`). Black window only: `wrangler rollback` (RUN 10), `wrangler tail` (RUN 11), type your own command (RUN 18).

---

## 9. Troubleshooting

Most issues are solved by **① close the window and the black windows → ② run `시작하기.bat` again → ③ restart the PC**.

| Symptom / message | Meaning / fix |
|---|---|
| `Please EXTRACT the ZIP first` | **Extract All** on the ZIP, then run from the extracted folder |
| Stopped because of `CLOUDFLARE_` values in `.env` | Delete those lines from the `.env` in the project folder |
| The window does not open | Check Edge/Chrome. The keyboard menu works too |
| Node.js missing or too old | **Node.js 설치** button, or the newest LTS from nodejs.org |
| Not logged in / cannot check | Check the internet, then log in or check again |
| Browser doesn't open during login | Copy the **http address** from the black window |
| No workers.dev address yet | **Cloudflare 화면 열기** → open Workers & Pages once → deploy again |
| Email not verified | Click the link in your Cloudflare sign-up mail |
| Secret files would be published | Move the listed files **out of** the public folder |
| More than one config file | Keep only `wrangler.jsonc` in the project folder |
| Window lost its connection | Close it and run `시작하기.bat` again |
| No file found to edit | Open it yourself with **폴더** |
| The account differs from the one used to deploy | Log in to that account, or pick it in the window |
| No **인터넷에서 내리기** button | It shows only for things deployed from this window; otherwise use `고급\RUN.bat` 12 |
| "Record file could not be saved" | Check that `my-workers\.published.json` is not read-only |
| `address already in use` | Press **x** in the other preview window |
| `EPERM` / permission | Move the kit folder **outside OneDrive** |
| Blue "Windows protected your PC" | See **0.5 Unblock** → "More info → Run anyway" |
| Still not working | Open **자세한 기록 보기** (details), restart the PC |

---

## 10. Uninstall

1. In the dashboard press **도구 → Wrangler 제거**. (Black window: `고급\UNINSTALL.bat`, type `YES`.)
2. You choose whether saved login data is removed too.
3. If Wrangler cannot be removed, it says so. But **if some login data is left, the window still shows only "끝났어요" (done)**, so check yourself whether a `.wrangler` folder remains (locations: README.en.md 17-3).
4. **Node.js and your projects (`my-workers`) are kept.** No worries.

> Removing keeps your projects and Node.js. It only cleanly removes the Wrangler program.

---

## 11. FAQ

- **Does it cost money?** Cloudflare has a generous free tier. Heavy use may incur charges — check Cloudflare's screens. (See section 12.)
- **Does my data leak?** The kit collects and sends nothing of its own. There are only the downloads at install time (nodejs.org, npm) and the traffic with Cloudflare; your login stays on your PC.
- **The black window is scary.** Most things are buttons in the dashboard. The black window appears only for login, preview and advanced tasks.
- **Can I make several projects?** Yes. Each is saved separately inside `my-workers`.
- **Does it work on Mac/Linux?** This kit is **Windows-only**.

---

## 12. License · Copyright · Commercial use

> These are the exact rights. Please read before any commercial use. (Full text: [LICENSE](./LICENSE), [NOTICE](./NOTICE))

### 12-1. This kit (the part we made)
- **Apache License 2.0** (`Apache-2.0`) — © 2026-2027 SoDam AI Studio.
- **Commercial use, modification, and redistribution are all allowed**, provided you follow Apache-2.0:
  - (a) include a copy of the **LICENSE**
  - (b) **state that you changed** any modified files
  - (c) keep existing **copyright / trademark / attribution notices**
  - (d) include the **NOTICE** file
- **Projects you create** from the `lib\templates` examples carry none of these conditions ([TEMPLATE-PERMISSION.txt](./TEMPLATE-PERMISSION.txt)).

### 12-2. Wrangler (made by Cloudflare)
- **MIT OR Apache-2.0** (per the npm registry, verified).
- This kit **does not bundle or redistribute** Wrangler. Installing downloads it **directly from the official npm registry to your PC**. (So no Cloudflare code ships inside the kit.)

### 12-3. Node.js
- It is not bundled. The install button or `고급\INSTALL.bat` downloads it from official sources; it follows Node.js's own license (https://nodejs.org/).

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
- To the extent the law allows, the author is **not liable** for data loss, charges, or service interruptions. (Apache-2.0 §7–8)
- Always back up before important work, and check Cloudflare's pricing and terms yourself.

---

To go back to the start, double-click **`시작하기.bat`**. Just follow the ★ on screen.
