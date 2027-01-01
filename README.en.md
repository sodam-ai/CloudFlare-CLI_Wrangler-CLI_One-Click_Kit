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
- **This kit** = a helper that turns Wrangler into a **click-a-button** window (screen text is in Korean).

What you can do: Log in → make a tiny program → preview it on your PC → **publish it to a real internet address**.

---

## 2. Prerequisites (what you need)

| Item | Description | How |
|---|---|---|
| **Windows PC** | Windows 10 or 11 | The PC you already use |
| **Internet** | Needed for install, login, deploy | Wi-Fi / LAN |
| **Cloudflare account** | Free sign-up | https://dash.cloudflare.com/sign-up (email is enough) |
| **Web browser** | The login window opens here | Edge/Chrome (already installed) |
| **Node.js** (22.19+) | The part Wrangler runs on | **Install button** in the window, or `INSTALL.bat` |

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

**Double-click `START.bat`** (`시작하기.bat` is the same). The **dashboard window** opens and its "what to do now" box points to the next button.

```
 (install if needed) → log in → create → edit → preview on PC → deploy
```

You end with an address like **`https://...workers.dev`**. Secret files in the public folder block the deploy, and an existing name is never overwritten without asking. What you deployed from the window can be taken down again with **인터넷에서 내리기** (you type the name, then answer y in a black window; it cannot be undone).

If a window cannot be opened, a keyboard menu opens in the black window instead.

---

## 5. Files & folders

| Name | What it does | When |
|---|---|---|
| **START.bat** / **시작하기.bat** | Opens the dashboard window (recommended) | Always |
| **INSTALL.bat** | Installs Wrangler (+Node.js auto) | Once, at the start |
| **RUN.bat** | Full menu (21 items: KV·D1·R2…, EN+KR) | Once comfortable |
| **UNINSTALL.bat** | Safely removes the tool | When removing |
| `lib\` | Dashboard, keyboard menu, project templates | (automatic) |
| `my-workers\` | **Where your projects are saved** | (auto-created) |

> In daily use, just remember **`START.bat`**. The full menu (RUN.bat) and removal are under "도구" (tools) in the window.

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

## 7. Common buttons & commands

| Button | Actual Wrangler command |
|---|---|
| 로그인하기 (log in) | `wrangler login` |
| 만들기 (create) | Copies a template from the kit (nothing downloaded) |
| 고치기 (edit) | Opens the file in Notepad |
| 내 PC에서 보기 (preview) | `wrangler dev` |
| 연습 (dry run) | `wrangler deploy --dry-run` |
| 인터넷에 올리기 (deploy) | `wrangler deploy --strict` |
| 기록 (history) | `wrangler deployments list` |
| 인터넷에서 내리기 (take down) | `wrangler delete <deployed name>` |
| 로그아웃 (log out) | `wrangler logout` |

> KV, D1, R2, secrets, Pages, rollback and deleting things not deployed from the window are under **"전체 메뉴 (검은 창)"** (full menu). See **[GUIDE.en.md](./GUIDE.en.md)**.

---

## 8. Troubleshooting (summary)

Most issues are solved by **① close the black window and reopen → ② run `INSTALL.bat` again → ③ restart the PC**.

| Symptom | Fix |
|---|---|
| Node.js missing or too old | **Node.js 설치** button, or the newest LTS from nodejs.org |
| Not logged in | **로그인하기** → Allow in the browser |
| No workers.dev address yet | **Cloudflare 화면 열기** → deploy again |
| Window does not open | Check Edge/Chrome. The keyboard menu works too |

More cases are in the "Troubleshooting" table of **[GUIDE.en.md](./GUIDE.en.md)**.

---

## 9. Safety & privacy

- The kit installs only **Wrangler** (and **Node.js** if missing). It collects and sends nothing of its own; there are only the downloads (nodejs.org, npm) and the traffic with Cloudflare.
- The dashboard uses an address reachable **only from your PC**. Commands run through the kit turn Wrangler usage statistics off.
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

**Wrangler (made by Cloudflare)**
- License: **MIT OR Apache-2.0** (per the npm registry, verified).
- This kit **does not bundle or redistribute** Wrangler. Installing downloads it **directly from the official npm registry to your PC**.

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
