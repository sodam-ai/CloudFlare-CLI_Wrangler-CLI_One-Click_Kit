# Cloudflare Wrangler One-Click Kit

A beginner-friendly toolset that lets you use Cloudflare's free server feature (**Workers**)
**without knowing any commands**. No complex setup — just **double-click one file**.

> **Wrangler** is Cloudflare's official command-line tool. This kit wraps it with a guided
> menu (Korean + English) so first-time users can run it safely. No prior computer or
> command-line experience needed — just press the numbers the screen tells you.

🇰🇷 **한국어:** **[README.md](./README.md)** 와 **[쉬운-사용법.md](./쉬운-사용법.md)** 참고.

---

## Table of Contents

1. [What is this?](#1-what-is-this)
2. [Prerequisites (what you need)](#2-prerequisites-what-you-need)
3. [Download + Unblock](#3-download--unblock)
4. [Quick Start (5 minutes)](#4-quick-start-5-minutes)
5. [Files & folders](#5-files--folders)
6. [Where the docs are](#6-where-the-docs-are)
7. [Common menu items & commands](#7-common-menu-items--commands)
8. [Troubleshooting (summary)](#8-troubleshooting-summary)
9. [Safety & privacy](#9-safety--privacy)
10. [License · Copyright · Commercial use](#10-license--copyright--commercial-use)

Full step-by-step details are in **[GUIDE.en.md](./GUIDE.en.md)** (beginner guide).

---

## 1. What is this?

- **Cloudflare** = a company that rents out servers worldwide, with a generous **free tier**.
- **Workers** = tiny programs that run on those servers (e.g. a simple website or API).
- **Wrangler** = the **command-line tool** that builds and publishes Workers.
- **This kit** = a helper that turns Wrangler into a **press-a-number** menu.

What you can do: Log in → make a tiny program → preview it on your PC → **publish it to a real internet address**.

---

## 2. Prerequisites (what you need)

| Item | Description | How |
|---|---|---|
| **Windows PC** | Windows 10 or 11 | The PC you already use |
| **Internet** | Needed for install, login, deploy | Wi-Fi / LAN |
| **Cloudflare account** | Free sign-up | https://dash.cloudflare.com/sign-up (email is enough) |
| **Web browser** | The login window opens here | Edge/Chrome (already installed) |
| **Node.js** | The part Wrangler runs on | **Auto-installed** — `INSTALL.bat` handles it if missing |

> So the only thing you prepare yourself is a **free Cloudflare account**. The kit does the rest.

---

## 3. Download + Unblock

Files downloaded from the internet (GitHub, etc.) may be **locked** by Windows for safety. You only need to unlock **once**.

1. **If you got a ZIP:** Right-click the ZIP → **Properties** → check **"Unblock"** at the bottom → **OK** → then extract.
2. **If a blue "Windows protected your PC" popup appears:** Click **"More info"** → **"Run anyway"**.
   (Not malware — it appears because the publisher isn't yet registered with Microsoft.)
3. Keep the folder somewhere easy like the **Desktop**. Fewer spaces/non-ASCII characters in the path means fewer problems.

---

## 4. Quick Start (5 minutes)

> Install once at the start; after that just remember **`START.bat`** (or **`시작하기.bat`**).

**(1) Install — once at the very start**
- Double-click `INSTALL.bat` → the black window runs by itself → when you see **"ALL DONE"**, it worked.
- (If Node.js is missing, it tries to auto-install. When done, close the window and run `INSTALL.bat` once more.)

**(2) Start — your everyday entry point**
- Double-click `START.bat` → a guided menu appears.
- **Arrow keys ↑ ↓ + ENTER**, or just press the number. **★ green = recommended now**, red = careful.

**(3) Four steps in order (the ★ guides you)**

```
   [2] Log in  →  [4] New project  →  [5] Test  →  [6] Deploy to the internet
   (browser login)  (create tiny program)  (preview on PC)   (publish to a real URL)
```

When done, the screen shows your address like **`https://...workers.dev`**. That's the finished result.

---

## 5. Files & folders

| Name | What it does | When |
|---|---|---|
| **START.bat** / **시작하기.bat** | Guided menu (recommended) | Always |
| **INSTALL.bat** | Installs Wrangler (+Node.js auto) | Once, at the start |
| **RUN.bat** | Full menu (21 items: KV·D1·R2…, EN+KR) | Once comfortable |
| **UNINSTALL.bat** | Safely removes the tool | When removing |
| `lib\start.ps1` | The actual Korean/English menu (PowerShell) | (automatic) |
| `my-workers\` | **Where your projects are saved** | (auto-created) |
| `_backup\` | Backup of older .bat files | (kept for safety) |

> In daily use, just remember **`START.bat`**. Inside it, item 8 opens RUN.bat (full menu), item 9 opens the remove screen.

---

## 6. Where the docs are

| Doc | Content | Format |
|---|---|---|
| **README.md** | Korean summary | MD / PDF |
| **쉬운-사용법.md** | Korean detailed guide | MD / PDF |
| **README.en.md** | This document — English summary | MD / PDF |
| **GUIDE.en.md** | English detailed guide | MD / PDF |
| **LICENSE** | Full license text (Apache-2.0) | text |
| **NOTICE** | Third-party & trademark notices | text |

Each PDF has the same name with a `.pdf` extension, in the same folder. **MD and PDF content are identical.**

---

## 7. Common menu items & commands

Numbers refer to `START.bat` / `시작하기.bat` (the guided menu).

| No. | What it does | Actual Wrangler command |
|---|---|---|
| 1 | Check version | `wrangler --version` |
| 2 | Log in | `wrangler login` |
| 3 | My account | `wrangler whoami` |
| 4 | New project | `npm create cloudflare@latest` |
| 5 | Test on my PC | `wrangler dev` |
| 6 | Deploy to internet | `wrangler deploy` |
| 7 | Log out | `wrangler logout` |
| 8 | Open full menu | (RUN.bat) |
| 9 | Remove this tool | (UNINSTALL.bat) |

> You never need to type commands. The table is just for reference. The full 21-item menu (KV·D1·R2·secrets·Pages) is explained in **[GUIDE.en.md](./GUIDE.en.md)**.

---

## 8. Troubleshooting (summary)

Most issues are solved by **① close the black window and reopen → ② run `INSTALL.bat` again → ③ restart the PC**.

| Symptom | Fix |
|---|---|
| "Node.js is not on this computer" | `INSTALL.bat` auto-installs → close window, run again |
| "not authenticated / not logged in" | Menu **2 (Log in)** first |
| Browser doesn't open during login | Copy the **http address** in the black window into your browser |
| Korean shows as boxes/question marks | Use **`START.bat` (arrow menu)** for clear text |

More cases are in the "Troubleshooting" table of **[GUIDE.en.md](./GUIDE.en.md)**.

---

## 9. Safety & privacy

- The kit installs **only the Wrangler program** on your PC. **It sends nothing outside.**
- Your Cloudflare login is stored **only on your computer** (the `.wrangler` folder).
- Uninstalling keeps **Node.js and your projects (`my-workers`)**.
- There are **no hardcoded secrets** (passwords/keys) inside the `.bat` files.

---

## 10. License · Copyright · Commercial use

> These are the exact rights. Please read before any commercial use. (Full text: [LICENSE](./LICENSE), [NOTICE](./NOTICE))

**This kit (the part we made)**
- License: **Apache License 2.0** — © 2026 SoDam AI Studio.
- **Commercial use, modification, and redistribution are all allowed**, provided you follow Apache-2.0:
  (a) include a copy of the **LICENSE**, (b) **state changes** to modified files, (c) keep existing **copyright/trademark/attribution notices**, (d) include the **NOTICE**.

**Wrangler / create-cloudflare (made by Cloudflare)**
- License: **MIT OR Apache-2.0** (per the npm registry, verified).
- This kit **does not bundle or redistribute** Wrangler. `INSTALL.bat` downloads it **directly from the official npm registry to your PC**.

**Trademarks (important)**
- "Cloudflare", "Workers", and "Wrangler" are **trademarks of Cloudflare, Inc.**
- This kit is an **unofficial, independent helper** and is **not affiliated with, endorsed, or sponsored by** Cloudflare, Inc. (stated in NOTICE)

**Commercial use — must know**
- Using **the kit itself** commercially is free (Apache-2.0).
- However, **using the Cloudflare service** is governed by **Cloudflare's terms** (Self-Serve Subscription Agreement / Terms of Service), and **you contract directly with Cloudflare**.
- Going beyond the free tier may **incur charges**. Check usage and fees in the Cloudflare dashboard.

**Disclaimer (no warranty)**
- This kit is provided **"AS IS"** with **no warranty of any kind**.
- The author is **not liable** for data loss, charges, or service interruptions. (Apache-2.0 §7–8)
- Always back up before important work, and check Cloudflare's pricing and terms yourself.

---

This kit is a Korean/English helper for **Cloudflare Wrangler**.
To start, double-click **`START.bat`**.
