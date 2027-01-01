# One-Click Kit for Cloudflare® Wrangler

[한국어](./README.md) | **English**

A Windows helper that lets you publish your own small program or web page to the internet **without knowing any commands**.
Double-click one file (`시작하기.bat`, "Start here"), a window opens with Korean labels, and you just press buttons.

> This is an **unofficial, independently made tool**. It is not made, sponsored or endorsed by Cloudflare, Inc.

![Dashboard window. Node.js, Wrangler and login status on top, the project list and its buttons in the middle](docs/images/dashboard-published.png)

*The screen above was captured with sample data (`you@example.com` and `example.workers.dev` are fake values).*

**Version:** this document describes release `v1.2.2`.

---

## Table of Contents

**For first-time users**

1. [About the project](#1-about-the-project)
2. [Main features](#2-main-features)
3. [Prerequisites and required programs](#3-prerequisites-and-required-programs)
4. [Download](#4-download)
5. [Install](#5-install)
6. [Quick start](#6-quick-start)
7. [How to run](#7-how-to-run)
8. [Configuration](#8-configuration)
9. [How to use](#9-how-to-use)
10. [How it works](#10-how-it-works)
11. [Commands](#11-commands)
12. [Workflows](#12-workflows)
13. [Problems and fixes](#13-problems-and-fixes)
14. [FAQ](#14-faq)
15. [Update and remove](#15-update-and-remove)

**For the curious · developers · administrators**

16. [Architecture](#16-architecture)
17. [Security and data flow](#17-security-and-data-flow)
18. [Files and documents](#18-files-and-documents)
19. [Test · build · release](#19-test--build--release)
20. [Change summary](#20-change-summary)
21. [Legal · copyright · license · commercial use](#21-legal--copyright--license--commercial-use)

---

## 1. About the project

First, the unfamiliar words in plain language.

| Word | Plain meaning |
|---|---|
| **Cloudflare** | A company that rents out servers worldwide. Some usage is free |
| **Workers** | A small program or web page that runs on those servers |
| **Wrangler** | Cloudflare's official command-line tool for making and publishing Workers |
| **Node.js** | The base program Wrangler needs in order to run |
| **Deploy (publish)** | Sending files on your PC so they can be seen at an internet address |
| **Black window** | The Windows command window where you type text |
| **This kit** | A helper that turns Wrangler into buttons in a window with Korean text |

**Who it is for:** people who have never coded, people who find commands daunting, and anyone who wants to show a simple page or small program at an internet address.

**What it does not do:** it does not design your website for you, and it has no payment or sign-up features.

## 2. Main features

| Feature | What it does |
|---|---|
| Dashboard window | Install · log in · create · edit · preview · deploy · history · take down · remove, all with buttons |
| Two templates | **Hello program** (a program that returns text), **web page** (a single page) |
| Checks before publishing | Secret files, overwriting an existing name, account, commands written in the config |
| Take down | Only things published from the window, only with the same account, only after you type the name |
| Black-window menus | An arrow-key menu for PCs that cannot open the window, and a 21-item menu for advanced tasks |

## 3. Prerequisites and required programs

### 3-1. Your computer

| Item | Details |
|---|---|
| Operating system | **Windows 11**. It is the only Windows version the official Wrangler documentation lists as supported. Windows 10 is not on that list and was not checked with this kit |
| macOS · Linux | Not supported by this kit (it is built with `.bat` and PowerShell) |
| Hardware | The kit sets no minimum specification of its own. Minimum requirements have not been measured |
| Internet | Needed to install, log in and publish |

### 3-2. Required

| What you need | Version | How to get it | Official address |
|---|---|---|---|
| Cloudflare account | - | Sign up yourself (there is a free plan) | https://dash.cloudflare.com/sign-up |
| Windows PowerShell | 5.1 | Already included in Windows 11 | - |
| Node.js | **22.19 or newer** | **Node.js 설치** (install Node.js) button in the window | https://nodejs.org/en/download |
| Wrangler | Latest at install time | **Wrangler 설치** (install Wrangler) button | https://developers.cloudflare.com/workers/wrangler/install-and-update/ |
| Web browser | - | Used for login and for viewing results | - |

> The only thing you must do **yourself** is **sign up at Cloudflare**. Node.js and Wrangler are installed with buttons.
> `22.19` is the minimum version the Wrangler package asks for (as of 2027-01-01, Wrangler 4.177.0).

### 3-3. Optional

| Optional item | Why | Without it |
|---|---|---|
| Microsoft Edge or Google Chrome | Shows the dashboard **window** | The arrow-key menu in the black window opens instead |
| winget (Windows package installer) | Used by `고급\INSTALL.bat` to install Node.js | The Node.js download page opens |
| Git | To clone the code or develop | Download the ZIP instead |
| Your own domain | To use your own address instead of `workers.dev` | Keep using the `workers.dev` address |

### 3-4. Does it cost money?

The kit, Node.js and Wrangler are free open source. The Cloudflare service has a **free plan** and charges for heavier use.
The figures below were **checked in the official documentation on 2027-01-01** and Cloudflare may change them.

| Free plan item | Limit |
|---|---|
| Program requests | 100,000 per day |
| Requests for static assets (web page files) | Free and unlimited |
| Program processing time | 10 ms of CPU per request |
| Workers per account | 100 |
| Static files per version / size per file | 20,000 / 25 MiB |

The paid plan has a **minimum charge of 5 US dollars per month** per account. Your own domain costs extra.
Latest values: [pricing](https://developers.cloudflare.com/workers/platform/pricing/) · [limits](https://developers.cloudflare.com/workers/platform/limits/)

## 4. Download

1. Open the **[latest release page](https://github.com/sodam-ai/CloudFlare-CLI_Wrangler-CLI_One-Click_Kit/releases/latest)** in a web browser.
2. Click **Source code (zip)** near the bottom.
3. **Right-click** the downloaded ZIP file → **Properties**.
4. If there is an **Unblock** checkbox at the bottom, check it and press **OK**.
5. **Right-click** the ZIP → **Extract All**. Choose an easy place such as the **Desktop**.

**Expected result:** the folder contains `시작하기.bat`, `README.md` and a `lib` folder.

**If it fails:** the message `Some files are missing. Please EXTRACT the ZIP first` means you ran the file from inside the ZIP. Use **Extract All** as in step 5, then run it again from the extracted folder.

Developers may clone with Git instead (optional):

```text
git clone https://github.com/sodam-ai/CloudFlare-CLI_Wrangler-CLI_One-Click_Kit.git
```

## 5. Install

The kit itself **needs no installation**; use it straight from the extracted folder. What gets installed is Node.js and Wrangler.

### Way A — in the dashboard window (recommended)

1. Double-click `시작하기.bat` ("Start here"). If a blue **"Windows protected your PC"** screen appears, press **More info → Run anyway**.
2. If the **지금 할 일** (what to do now) box shows **Node.js 설치**, press it. The button does not appear if Node.js is already there.
3. Then press **Wrangler 설치**.

**Expected result:** two of the boxes at the top show `설치됨 v...` (installed). It may take 1–3 minutes.

**If it fails:** open **자세한 기록 보기** (show details) in the window, check your internet connection and press the same button again.

### Way B — in the black window

Double-click `고급\INSTALL.bat`. After four steps you should see **ALL DONE**, and the dashboard window opens.
If Node.js is missing, `고급\INSTALL.bat` tries to install it with **winget** and **automatically accepts** winget's agreement prompts. If you do not want that, use Way A or install from nodejs.org yourself.
If Node.js was installed through winget, **close the black window and run `고급\INSTALL.bat` once more** so that it goes on to install Wrangler.

### Where things are installed

| Item | Location | Administrator rights |
|---|---|---|
| Node.js (window button) | Under `%LOCALAPPDATA%\Programs\node-portable`, added only to your account's PATH | Not needed |
| Node.js (`고급\INSTALL.bat`, winget) | The default location of the Node.js installer | Windows may ask |
| Wrangler | npm global folder (check with `npm config get prefix`) | Usually not needed |
| Your projects | `my-workers\` inside the kit folder | Not needed |

> `%LOCALAPPDATA%` is Windows shorthand for a folder belonging to your account. Paste it into the File Explorer address bar to open it.

The window button downloads a file (about 30 MB) from nodejs.org, checks its **SHA-256 value** (a fingerprint showing the file was not altered) and then unpacks it. If an **old Node.js** is already installed for the whole PC, it is not replaced automatically; you are told to update it yourself.

## 6. Quick start

Once installation is done, press these in order.

| Step | Do this | Expected result | If it fails |
|---|---|---|---|
| 1 | Double-click `시작하기.bat` | The dashboard window opens | [13-1](#13-1-start-and-install) |
| 2 | **로그인하기** (log in) → **Allow** in the browser → **로그인했어요 (다시 확인)** (I logged in) in the window | Your e-mail appears in the login box | [13-2](#13-2-login-and-account) |
| 3 | Under **새로 만들기** (create new) choose `웹페이지` (web page), type `my-first-page` → **만들기** (create) | `my-first-page` appears in the list | Names allow only lower-case letters, digits and hyphens |
| 4 | **고치기** (edit) → change the text in Notepad and press `Ctrl+S` | Saved | Open the file yourself with the **폴더** (folder) button |
| 5 | **내 PC에서 보기** (preview on my PC) → press `b` in the black window | Your page opens in the browser; press `x` to stop | [13-4](#13-4-take-down-removal-other) |
| 6 | **인터넷에 올리기** (publish) → check the file list → **올리기** (publish) | `올렸어요! 주소: https://....workers.dev` | [13-3](#13-3-publishing) |

![Screen before logging in. The what-to-do-now box has a log-in button](docs/images/dashboard-login.png)

An account publishing for the first time must create a `workers.dev` address once. If you are told so, press **Cloudflare 화면 열기** (open Cloudflare) and publish again.

## 7. How to run

Everything is started by **opening the kit folder in File Explorer and double-clicking**. No commands to type.

| File | What opens | When | Needed first |
|---|---|---|---|
| `시작하기.bat` | Dashboard window | **Everyday** | Nothing |
| `고급\INSTALL.bat` | Black-window installer | To install from the black window | Nothing |
| `고급\RUN.bat` | Full 21-item menu | Advanced features | Node.js, Wrangler |
| `고급\UNINSTALL.bat` | Removal | When removing | Node.js, npm |

- **Closing the window ends it.** A job in progress is finished first.
- If the window cannot open (no Edge or Chrome, or it does not appear within 30 seconds), the **arrow-key menu** opens in the black window. Use `↑` `↓` and `Enter`, or a number key. Close with `Q` or `0`.

## 8. Configuration

At first there is **nothing to configure**. Read on only if you want to change something.

### 8-1. Project config file

Each project has `my-workers\<name>\wrangler.jsonc`. Find it with the **폴더** (folder) button and open it in Notepad.

| Key | Meaning | Example |
|---|---|---|
| `name` | First part of the internet address | `"my-first-page"` |
| `main` | Starting file of the program | `"src/index.js"` |
| `compatibility_date` | Reference date for Cloudflare behavior | `"2026-12-01"` |
| `assets.directory` | Folder with the files to publish (web page) | `"./public"` |

- Names allow **lower-case letters, digits and hyphens**, up to 63 characters, starting and ending with a letter or digit. Windows reserved names such as `con`, `nul`, `com1` are refused.
- Keep **only one** config file per project (one of `wrangler.json`, `wrangler.jsonc`, `wrangler.toml`).
- `account_id`, address connection (`route`, `routes`) and a pre-deploy command (`build.command`) are for experienced users. The window asks first or stops.

### 8-2. Environment variables

**There are no environment variables you need to set.** You log in through the browser. (An environment variable is a setting that Windows hands to programs.)

| What the kit does for you | Why |
|---|---|
| `WRANGLER_SEND_METRICS=false` | Turns off usage statistics. Applies to the window, the arrow-key menu and the full menu, not to `고급\INSTALL.bat` · `고급\UNINSTALL.bat` |
| Clears `CLOUDFLARE_ENV` | So a different config section is not published than the one checked |
| Sets `CLOUDFLARE_ACCOUNT_ID` | When the window publishes or shows history, only the chosen account is used (or the only one you have) |

**Values not in the table above are passed on exactly as you set them in Windows.** For example, if `CLOUDFLARE_API_TOKEN` is set, Wrangler uses that token instead of the browser login, so the log-in and log-out buttons may not behave as expected. If you once created it, search Windows for **환경 변수** ("environment variables") → **Edit environment variables for your account** to check and delete it. Reopen the window for the change to take effect.

If a file in the project folder whose name starts with `.env` (except `.env.example`) has values starting with `CLOUDFLARE_`, `CF_` or `WRANGLER_`, what gets published could differ from what was checked, so **in the window, preview on my PC, dry run, publish and history stop**.

## 9. How to use

### 9-1. Parts of the window

| Part | What it does |
|---|---|
| Three boxes on top | Node.js · Wrangler · login status |
| **지금 할 일** (what to do now) | Shows the next button. Choose the account here if you have several |
| **내 프로젝트** (my projects) | Buttons per project, and creating a new one |
| **도구** (tools) | Update, open folder, Cloudflare site, full menu, log out, remove |

### 9-2. Project buttons

| Button | What it does | Login needed |
|---|---|---|
| **고치기** (edit) | Opens the file in Notepad (`public\index.html` for a web page, `src\index.js` for a program) | No |
| **내 PC에서 보기** (preview) | Preview in a black window (`b` opens, `x` stops) | No |
| **연습** (dry run) | Checks for problems without publishing. If the config has a command to run or a container, it really runs them after you consent | No |
| **인터넷에 올리기** (publish) | Shows the files to be published, then publishes | Yes |
| **기록** (history) | Past deployments | Yes |
| **사이트 열기** (open site) | Opens the published address (shown only once published) | No |
| **폴더** (folder) | Opens the project folder | No |
| **인터넷에서 내리기** (take down) | Deletes it from Cloudflare (shown only for things published from the window) | Yes |

### 9-3. What the window protects you from

![Publish confirmation box listing the files that become public, with a publish button](docs/images/publish-confirm.png)

| Situation | What the window does |
|---|---|
| A secret file such as `.env` or `.pem` in the public folder | Does not publish and shows the file names |
| The same name already exists in your account | Asks before overwriting |
| The config has a pre-deploy command (`build.command`) | A project with a public folder (web page) is not published. Otherwise shows the command and asks for consent |
| The name or account differs from what you published before | Says **예전 주소가 인터넷에 남아요** (the old address stays online); you must press **그래도 올리기** (publish anyway) |
| You deleted a published folder and made it again under the same name with the kit's **새로 만들기** | Does not trust your old record and asks again before overwriting. A folder you copy or make yourself in Explorer is not asked about |
| The config connects an address (`route`, `routes`) | Shows the address and asks for consent |
| The public folder is outside the project | Does not publish; also asks before previewing on your PC |
| Preview would touch your real account, real data or outside code (`remote`, AI, VPC, containers, an outside database and so on) | Shows what it would touch and asks for consent |
| The public folder contains a link (shortcut) file | Does not publish |
| The config builds a container (Dockerfile) | Asks before practice and publish; does not build if it reads files outside the project |
| You are confirmed to be logged out | Refuses publishing and history |

> **Limit:** these checks are meant to **prevent mistakes**. They cannot stop every trick in a project that someone built to do harm. Do not run or publish a project when you do not know who made it.

> **The table above describes the dashboard window.** Publishing from the black window differs in part ([9-5](#9-5-arrow-key-menu-in-the-black-window)).

> **Caution:** the secret-file check looks at **file names**, and only in the **public folder**. It cannot find a password written inside your program code. Never write passwords or keys in code.

### 9-4. Taking it down

![Take-down confirmation box. The take-down button works only after the name is typed exactly](docs/images/take-down.png)

1. Press **인터넷에서 내리기** on the project.
2. **Type the name exactly** as shown and press **내리기** (take down).
3. A **black window** asks `Are you sure you want to delete ...?`. Press `y` to delete or `n` to stop. **Pressing Enter alone means yes.**
4. If it says `currently in use by other Workers`, another program depends on it. Press `n`.
5. Close the black window and press **지워졌는지 확인** (check it is gone).

**This cannot be undone.** The files on your PC stay.

- If you delete a folder and make it again under the same name with the kit's **새로 만들기** (create new), it shows **전에 같은 이름으로 올린 주소** (address published before under this name). Taking it down there **deletes that earlier site.**
- Deleting only the project folder leaves the site online and removes the button. **Take it down first.**

### 9-5. Arrow-key menu in the black window

| Number | Menu |
|---|---|
| 1 · 2 · 3 | Check version · Log in · My account |
| 4 · 5 · 6 | New project · Test on my PC · Deploy |
| 7 · 8 · 9 · 0 | Log out · Full menu (`고급\RUN.bat`) · Remove tool · Close |

If Node.js or Wrangler is missing, only the entries needed to install them are shown.

**Publishing from the black window (arrow-key menu 6, full menu 8) is not the same as the window.** It checks secret files, the public folder and the same name, but it keeps no publish record, so the window gets no **사이트 열기** (open site) or **인터넷에서 내리기** (take down) button for it. It also has no account re-check just before publishing, no old-address warning and no stop on a settings mismatch (`--strict`). It also **does not show the list of files that will be published and has no final confirmation.** If there is nothing to ask (command, domain, overwrite), **it publishes as soon as you type the folder name.** If you are new, publish from the **dashboard window**.

## 10. How it works

1. `시작하기.bat` calls `lib\open_dashboard.ps1`.
2. That starts a small server, `lib\cf_server.ps1`, at an address **reachable only from your own PC** (`127.0.0.1`).
3. Edge (or Chrome if there is no Edge) opens that address as an app window, using a **temporary profile** separate from your normal browser.
4. When you press a button, the server runs the **real Wrangler command** for you.
5. After a successful publish the address is noted in `my-workers\.published.json`.
6. Closing the window stops the server and deletes the temporary work folder.

## 11. Commands

You do not have to type any. This table shows what the buttons do behind the scenes.

| Window button | Command that runs |
|---|---|
| Install · update Wrangler | `npm install -g wrangler@latest` |
| Log in / log out | `wrangler login` / `wrangler logout` |
| Check login status | `wrangler whoami --json` |
| Create | Copies a template from the kit into `my-workers` (nothing is downloaded) |
| Preview on my PC | `wrangler dev --config <config file>` |
| Dry run | `wrangler deploy --dry-run --config <config file>` |
| Publish | `wrangler deploy --strict --config <config file>` |
| History | `wrangler deployments list --name <name> --config <config file>` |
| Take down | `wrangler delete <published name> --config <empty config file>` |
| Remove Wrangler | `npm uninstall -g wrangler` |
| Test · publish from the black window | `wrangler dev` · `wrangler deploy` (in the chosen project folder) |

### Full menu (`RUN.bat`, 21 items)

Double-click `고급\RUN.bat`, or press **전체 메뉴 (검은 창)** (full menu) in the window, then type a number and press Enter.

| No. | Meaning | No. | Meaning |
|---|---|---|---|
| 1 | Check version | 12 | Delete a Worker (cannot be undone) |
| 2 | Update to the newest version | 13 | KV storage tools |
| 3 | Log in | 14 | D1 database tools |
| 4 | Log out | 15 | R2 file storage tools |
| 5 | Show my account | 16 | Secret value tools |
| 6 | New project | 17 | Pages tools |
| 7 | Test on my PC | 18 | Type your own command |
| 8 | Publish | 19 | Wrangler help |
| 9 | Past deployments | 20 | Open the Cloudflare website |
| 10 | Roll back to an older deployment | 21 | Show tool versions |
| 11 | Watch live logs | 0 | Exit |

> **Important:** the kit's safety checks exist only on **7 (test) and 8 (publish)**. Items 9–18 run Wrangler as is. Check the account and name carefully before using 12 (delete) and 18 (your own command).

- **Item 12** deletes the name written in the config of the project folder you pick.
- **Item 18** runs in the kit folder. To target one project, add `--cwd`. Example: `deploy --dry-run --cwd my-workers\my-first-page`

## 12. Workflows

The pictures below are diagrams written in a text format called **Mermaid**. They show as pictures on the GitHub website, and as text (code) in programs that do not support it, such as Notepad. In that case read the table or text under each picture; the content is the same. To see the pictures, open the [repository page](https://github.com/sodam-ai/CloudFlare-CLI_Wrangler-CLI_One-Click_Kit) in a web browser.

### 12-1. Diagram ① Start and install

What happens after you press `시작하기.bat`.

```mermaid
flowchart TD
    A["Double-click the start file"] --> B{"Can the window open?"}
    B -->|"Yes"| C["Dashboard window"]
    B -->|"No"| D["Arrow-key menu in black window"]
    C --> E{"Node.js 22.19 or newer?"}
    E -->|"No"| F["Press the Node.js install button"]
    E -->|"Yes"| G{"Is Wrangler there?"}
    F --> G
    G -->|"No"| H["Press the Wrangler install button"]
    G -->|"Yes"| I["Check login status"]
    H --> I
```

| Step | Condition | Next |
|---|---|---|
| Double-click | Dashboard if a window can open, otherwise the arrow-key menu | |
| Check Node.js | Install if missing or older than 22.19 | Check Wrangler |
| Check Wrangler | Install if missing | Check login status |

### 12-2. Diagram ② Make and publish

The usual order from logging in to taking down.

```mermaid
flowchart TD
    A["Log in"] --> B["Create new"]
    B --> C["Edit"]
    C --> D["Preview on my PC"]
    D --> E{"Happy with it?"}
    E -->|"No"| C
    E -->|"Yes"| F["Publish"]
    F --> G["Open the site"]
    G -->|"Change it"| C
    G -->|"Stop sharing"| H["Take down"]
```

| Order | What you do |
|---|---|
| 1 → 2 → 3 → 4 | Log in, create, edit, preview |
| If not happy | Go back to edit |
| 5 → 6 | Publish and check the site |
| Afterwards | To change, start again from edit; to stop sharing, take down |

### 12-3. Diagram ③ Checks before publishing

When you press **publish** in the dashboard window, the kit checks step by step and stops or asks if something is wrong.

```mermaid
flowchart TD
    A["Press publish"] --> B{"Are config and public folder fine?"}
    B -->|"No"| X["Stop and show why"]
    B -->|"Yes"| C["Review file list and domains"]
    C --> D{"Right account and no secret files?"}
    D -->|"No"| X
    D -->|"Yes"| E{"Anything to ask about?"}
    E -->|"Yes"| F["Ask about commands, overwriting, old address"]
    E -->|"No"| G["Run publish"]
    F -->|"Agree"| G
    F -->|"Cancel"| Y["Nothing is published"]
    G --> H["Record the address"]
```

| Order | Check | If it fails |
|---|---|---|
| 1 | One readable config file, no overriding `.env` values, public folder inside the project and fully checkable, no pre-deploy command in a project with a public folder | Stop |
| 2 | List of files to be published and domains to be connected | You must confirm to continue |
| 3 | Current login account | Stop if it cannot be checked |
| 4 | Login state, chosen account, `account_id` in the config, secret files | Stop |
| 5 | Pre-deploy command, container build | Ask for consent |
| 6 | Same name (not asked if your own record matches the account) | Ask before overwriting |
| 7 | Name or account differs from the one used before | Say the old address stays online, and ask |
| 8 | Publish | On success the address is recorded |

Pressing **취소** (cancel) in any question box means nothing is published.

## 13. Problems and fixes

Most problems are solved by **① closing the window and the black windows → ② running `시작하기.bat` again**. If not, restart the PC.

### 13-1. Start and install

| Message · symptom | Fix |
|---|---|
| Blue "Windows protected your PC" | **More info → Run anyway** (shown because the publisher has no signature) |
| `Please EXTRACT the ZIP first` | **Extract All** on the ZIP, then run from the extracted folder |
| Only the black menu, no window | Check Edge or Chrome. The black menu also works |
| "Node.js needs a newer version" (`Node.js 를 새 버전으로`) | **Node.js 설치** button, or the newest LTS from nodejs.org |
| Wrangler is old (`Wrangler 가 오래됐어요`) | **Wrangler 업데이트** button |

### 13-2. Login and account

| Message · symptom | Fix |
|---|---|
| Login "could not check" (`확인 못 함`) | Check the internet, then press **다시 확인** (check again) |
| Browser does not open during login | Copy the `http` address from the black window into the browser |
| Several accounts (`계정이 여러 개예요`) | Choose the account in the **지금 할 일** box |
| `account_id` differs (`account_id 가 ... 계정과 달라요`) | Delete the `account_id` line in the config, or log in to that account |
| Account differs from the one used to publish (`올렸던 계정과 달라요`) | Log in to that account, or choose it |

### 13-3. Publishing

| Message · symptom | Fix |
|---|---|
| No `workers.dev` address yet (`인터넷 주소(workers.dev)가 아직 없어요`) | **Cloudflare 화면 열기** → open it once, then publish again |
| E-mail verification needed (`이메일 확인이 필요해요`) | Click the link in the sign-up mail |
| Secret files (`비밀 파일이 함께 올라갈 수 있어요`; in a dry run `비밀 파일(.env, 키 파일 등)이 있어요`) | Move the listed files **out of** `public` |
| Could not check every file (`파일을 다 확인하지 못해서 멈췄어요`) | Remove link (shortcut) files from the public folder and reduce the number of files |
| Folder outside the project (`올릴 폴더가 프로젝트 폴더 밖이에요` · `프로젝트 폴더 밖의 파일을 쓰게`) | Move the files inside the project folder and fix the path in the config |
| More than one config file (`설정 파일이 두 개 이상`) | Keep only `wrangler.jsonc` |
| No config file, or unreadable (`설정 파일(wrangler.jsonc)이 없어요` · `읽지 못했어요`) | Look for typos in the config. Compare with a project made by "create new" |
| `CLOUDFLARE_` values in `.env` (`.env 파일에 CLOUDFLARE_ ... 값`) | Delete those lines |
| A setup the kit cannot check: redirect (`.wrangler/deploy/config.json`), old `site` setting, a pre-deploy command that builds the public files | It cannot be published with the kit's checks (see below) |
| **예전 주소가 인터넷에 남아요** (the old address stays online) | To continue press **그래도 올리기**. To close the old site, **cancel → take down**, then publish again. If the account changed, you can take it down only after switching back to the old account |
| Differs from the settings online (`인터넷에 있는 설정과 달라서`) | Check for settings changed on the Cloudflare website. Full menu 8 may not stop here, so read what the black window asks (your changed settings may be overwritten) |
| No answer, given up (`응답이 없어서 그만뒀어요`) | Check the internet and press again |

> **Where the on-screen advice is wrong (known problem):** when publishing stops because of `.env` values, a redirect, the `site` setting or a pre-deploy command, the window tells you to use the "전체 메뉴" (full menu), but item 8 (publish) of the full menu stops for the same reason. Remove the cause, or, if you know the settings well, use item 18 (your own command, **no checks**) and name the folder, for example `deploy --cwd my-workers\projectname`.

### 13-4. Take down, removal, other

| Message · symptom | Fix |
|---|---|
| No **take down** button | It appears only for things published from the window. Otherwise use `고급\RUN.bat` 12 and pick that project folder |
| Still online (`아직 인터넷에 올라가 있어요`) | Press `y` in the black window to delete, then **다시 확인** |
| Not sure the login information was really removed | The window shows only "끝났어요" (done) even if something is left (known problem). Check yourself whether a `.wrangler` folder from [17-3](#17-3-what-is-stored-on-your-pc) remains. `고급\UNINSTALL.bat` tells you when it could not delete everything |
| Record file could not be saved (`기록 파일(...)을 저장하지 못했어요`) | Check that `my-workers\.published.json` is not read-only |
| Window lost its connection (`창과의 연결이 끊겼어요`) | Close it and run `시작하기.bat` again |
| `address already in use` | Press `x` in the other preview window |
| `EPERM` · permission error | Move the kit folder outside OneDrive |

**If it still fails:** open **자세한 기록 보기** (show details) in the window. Errors of the kit itself are written to `%TEMP%\sodam-cf-kit-error.txt`. Before sharing that text to ask for help, **delete personal information such as e-mail addresses, account IDs and tokens.**

## 14. FAQ

**Do I need to know how to code?** No. Buttons are enough to create and publish a template. To change the content, edit the text in Notepad.

**Who can see what I publish?** **Anyone** who knows the address. Do not publish anything private.

**If I remove the kit, does my published site disappear?** No. It stays at Cloudflare. **Take it down first**, then remove.

**Can I make several projects?** Yes. Each is saved separately inside `my-workers`.

**Does the address change when I publish again after editing?** With the same name (`name`) and account, the content at the same address changes.

**Will I be charged?** The kit is free. Cloudflare has free limits and beyond them its plan applies. See [3-4](#3-4-does-it-cost-money).

**Does it work on Windows 10 or a Mac?** It targets Windows 11. Windows 10 was not checked, and Mac · Linux are not supported.

**Can it be viewed on a phone?** The published address also opens in a phone browser. The kit itself runs only on a Windows PC.

**Does the kit take my information?** The kit has no feature that sends anything to its author. See [section 17](#17-security-and-data-flow).

**Can I use it in English?** The dashboard text is Korean. `고급\RUN.bat` and `고급\INSTALL.bat` show English and Korean together.

## 15. Update and remove

### Update

| What | How |
|---|---|
| Wrangler | **도구 → Wrangler 업데이트** (tools → update Wrangler) in the window, or `고급\RUN.bat` 2 |
| Node.js | Newest LTS from nodejs.org. For the kit's portable Node.js, the install button fetches a new version when it is older than 22.19 |
| The kit | Extract the new ZIP into a **new folder** and move the whole `my-workers` folder from the old one |

### Remove

1. To stop sharing what you published, **take it down first**.
2. Press **도구 → Wrangler 제거** (tools → remove Wrangler) in the window (black window: `고급\UNINSTALL.bat`, type `YES`).
3. Choose whether saved login information is removed too **before anything is removed** (logging out needs Wrangler).

**What stays:** Node.js (including the portable one the kit downloaded) and its PATH entry, the `my-workers` folder, and what you published to Cloudflare. Delete the kit folder yourself (move `my-workers` first if you need it).

---

## 16. Architecture

The kit is a **set of scripts on your PC**. It operates no server or database of its own elsewhere.

### 16-1. Diagram ④ Parts of the dashboard window

Which file calls which when you use the dashboard window.

```mermaid
flowchart TB
    subgraph PC["My PC"]
        BAT["Start file (.bat)"] --> OPEN["open_dashboard.ps1"]
        OPEN --> SRV["cf_server.ps1"]
        UI["dashboard.html (Edge or Chrome)"] <--> SRV
        SRV --> CORE["cf_core.ps1"]
        CORE --> CFG["read_config.js"]
        CORE --> DATA[("my-workers")]
        SRV --> CON["console_task.ps1"]
        SRV --> INS["install_node.ps1"]
        CON --> CORE
        INS --> CORE
        SRV --> WR["Wrangler (Node.js)"]
        CON --> WR
        SRV -->|"Full menu"| RUN["RUN.bat"]
    end
    subgraph NET["Internet"]
        CF["Cloudflare"]
        NPM["npm registry"]
        NODE["nodejs.org"]
    end
    WR --> CF
    SRV -->|"Install Wrangler"| NPM
    INS -->|"Get Node.js"| NODE
```

| Component | Role |
|---|---|
| `open_dashboard.ps1` | Finds a browser and starts the server hidden; falls back to the black menu |
| `cf_server.ps1` | Local-only server: checks requests, runs safety checks, runs Wrangler and npm |
| `dashboard.html` | The screen shown in the window |
| `cf_core.ps1` | Rules shared by window and black window (names, secret files, records) |
| `read_config.js` | Reads the config file using Wrangler's own config reader |
| `console_task.ps1` | Tasks a person must watch (login, preview, delete) |
| `install_node.ps1` | Downloads Node.js from nodejs.org |
| `my-workers` | Your projects and the publish record |

### 16-2. Diagram ⑤ Parts of the black window

How the arrow-key menu (shown when the window cannot open) and the files in the `고급` folder are connected.

```mermaid
flowchart TB
    BAT["Start file (.bat)"] -.->|"if no window"| MENU["start.ps1"]
    MENU --> RUN["RUN.bat"]
    MENU --> INST["INSTALL.bat"]
    MENU --> UNIN["UNINSTALL.bat"]
    MENU --> CHK["check_deploy.ps1"]
    RUN --> CHK
    MENU --> NEW["new_project.ps1"]
    RUN --> NEW
    CHK --> CORE["cf_core.ps1"]
    NEW --> CORE
    MENU --> CORE
    MENU --> WR["Wrangler"]
    RUN --> WR
    INST -->|"Install"| TOOLS["winget · npm"]
    UNIN -->|"Remove"| TOOLS
```

| Component | Role |
|---|---|
| `start.ps1` | The arrow-key menu |
| `고급\RUN.bat` | The full 21-item menu |
| `고급\INSTALL.bat` · `고급\UNINSTALL.bat` | Install and remove, using winget · npm |
| `check_deploy.ps1` | Check before testing or publishing from the black window |
| `new_project.ps1` | Copies a template into a new project |
| `cf_core.ps1` | Rules shared with the window |

## 17. Security and data flow

### 17-1. Diagram ⑥ Where data goes when you publish

Who receives what when you publish from the dashboard window.

```mermaid
sequenceDiagram
    actor U as User
    participant W as Dashboard window
    participant S as Local server
    participant R as Wrangler
    participant C as Cloudflare
    U->>W: Press publish
    W->>S: Ask about the project (with token)
    S-->>W: List of files to publish
    U->>W: Confirm the list
    W->>S: Ask to check the account
    S->>R: Check account
    R->>C: Ask about login
    C-->>R: Account
    S-->>W: Account result
    W->>S: Publish request
    S->>S: Check secret files and more
    S->>R: Check the name (when needed)
    R->>C: Look up the name
    C-->>R: Exists or not
    S-->>W: Question, if consent is needed
    U->>W: Agree
    W->>S: Publish request again
    S->>R: Run publish
    R->>C: Send files
    C-->>R: Address and result
    R-->>S: Result file
    S->>S: Record the address
    S-->>W: Show the address
```

In words: ① the window asks about the project, and the server reads the config and folder and returns the file list. ② After you confirm, the current login account is checked again. ③ On the publish request the server checks for secret files and the like and, when needed, looks up whether the name exists. ④ Anything needing consent is asked in the window first, then requested again. ⑤ Wrangler sends the files to Cloudflare, and the server records the address it gets back. **Wrangler is what sends to Cloudflare**; there is no server of the kit's author in between.

### 17-2. What is exchanged with the internet

| With | When | What |
|---|---|---|
| Cloudflare | Log in, check, publish, take down | Login information, the files and settings you publish |
| npm registry | Installing · updating Wrangler | Downloading Wrangler |
| nodejs.org | Installing Node.js | Downloading Node.js |
| winget sources | Installing Node.js with `고급\INSTALL.bat` | Downloading Node.js |

### 17-3. What is stored on your PC

| Item | Location | Note |
|---|---|---|
| Projects | `my-workers\` in the kit | Excluded by `.gitignore` |
| Publish record | `my-workers\.published.json` | Name, address, time, account ID |
| Record backups | `.published.json.bak`, `.broken` | Used if the record gets damaged |
| Cloudflare login | Wrangler's `.wrangler` folder, in one of `%USERPROFILE%`, `%APPDATA%`, `%LOCALAPPDATA%`, `%APPDATA%\xdg.config` | Wrangler's default is an **unencrypted file**. Never give it to anyone |
| Temporary work files | `%TEMP%\sodam-cf-kit-...` | Deleted when the window closes |
| Error log | `%TEMP%\sodam-cf-kit-error.txt` | Only when an error happens |

### 17-4. Safeguards

- The server opens only on `127.0.0.1`, so **other computers cannot connect**.
- Every request is checked for a **one-time token** and the address (Host).
- The checked config file is the one used for publishing.
- **Take down** in the window requires typing the name, and **a person must answer once more in the black window**. There, **pressing Enter alone means "yes"**.

**What the kit cannot stop:** passwords written inside code, direct runs from `고급\RUN.bat` 9–18, and malicious code in a project someone gave you. **Run only projects you trust.** This kit has not been audited by an outside security expert.

## 18. Files and documents

### 18-1. Folder structure

```text
kit folder
├─ 시작하기.bat                   open the dashboard
├─ 고급/                          black-window tools (install · menu · remove)
│  └─ INSTALL.bat · RUN.bat · UNINSTALL.bat
├─ lib/
│  ├─ open_dashboard.ps1 · cf_server.ps1 · dashboard.html
│  ├─ cf_core.ps1 · read_config.js · console_task.ps1
│  ├─ start.ps1 · new_project.ps1 · check_deploy.ps1
│  ├─ install_node.ps1
│  └─ templates/  (hello, site)
├─ my-workers/                   your projects (created automatically)
├─ docs/images/                  screen pictures used in the documents
├─ tests/                        for development (not in the ZIP)
└─ README.md · README.en.md · 쉬운-사용법.md · GUIDE.en.md
   LICENSE · NOTICE · TEMPLATE-PERMISSION.txt
```

### 18-2. Documents

| Document | Content |
|---|---|
| [README.md](./README.md) | Korean version (same content) |
| [README.en.md](./README.en.md) | This document (English) |
| [쉬운-사용법.md](./쉬운-사용법.md) | Step-by-step guide for beginners (Korean) |
| [GUIDE.en.md](./GUIDE.en.md) | Step-by-step guide (English) |
| [LICENSE](./LICENSE) | Full license text |
| [NOTICE](./NOTICE) | Copyright and third-party notices |
| [TEMPLATE-PERMISSION.txt](./TEMPLATE-PERMISSION.txt) | Extra permission for results made from the templates |

The design record `docs/superpowers/specs` exists only in the GitHub repository, not in the ZIP.

## 19. Test · build · release

This section is for **developers**. Skip it if you only use the kit.

### Test

1. Clone the repository with Git (the ZIP has no `tests`).
2. Have Node.js 22.19 or newer on Windows.
3. Open PowerShell in the kit folder and run:

```text
node --test tests/core.test.mjs tests/dashboard.test.mjs tests/menu.test.mjs
```

**Expected result:** the final summary shows `tests 81`, `fail 0`. The tests use a **fake Wrangler and npm** and never touch a real account.
The repository has no `package.json`, lint configuration or type-check configuration.
`node --test tests/` (pointing at the folder) fails on some Node versions, so list the files. The tests leave `%TEMP%\cfkit-test-...` folders behind.

### Build

**There is no build step.** The scripts run as they are. Keep `.bat` files in CP949 (only `시작하기.bat` is plain-English UTF-8) with CRLF, and `.ps1` files in UTF-8 with BOM, or Korean text breaks.

### Release

- **Releasing the kit:** creating a GitHub release provides `Source code (zip)`. Because of `.gitattributes`, `tests/` and `docs/superpowers/` are left out of the ZIP. There is no automated deployment (CI).
- **Publishing your project:** the **인터넷에 올리기** button in the window.

## 20. Change summary

Written from the Git history. Click to expand.

<details>
<summary><strong>v1.2.2 — 2027-01-01</strong></summary>

A documentation-only release. The program behaves the same as v1.2.1.

- Publish check order, structure diagrams, troubleshooting and FAQ corrected to match what the program really does
- Added the warning that publishing from the black window has no file list and no final confirmation
- The beginner guides (`쉬운-사용법.md`, `GUIDE.en.md`) carry the same warning and fixes
- Replaced the screenshot of the publish confirmation

</details>

<details>
<summary><strong>v1.2.1 — 2027-01-01</strong></summary>

- Publishing again under a new name or account now says first that the old site stays online
- A project folder deleted and made again under the same name asks before overwriting
- The black menu and "전체 메뉴" work when the folder name contains `!`, `&` or `[ ]`
- Running without extracting the ZIP shows what to do; a missing pre-publish check file stops the publish
- Removal logs out first; `고급\UNINSTALL.bat` says so when saved login files could not be deleted (the dashboard window still does not, a known problem)
- A lookup that Wrangler never answers is given up after 90 seconds
- The practice run also says why publishing would currently be refused
- The removal screen says that published sites stay online
- The unpublished `.assetsignore` file is no longer listed as a public file

</details>

<details>
<summary><strong>v1.2.0 — 2027-01-01</strong></summary>

- One launcher at the top (`시작하기.bat`). `INSTALL.bat`, `RUN.bat` and `UNINSTALL.bat` moved to the `고급` ("advanced") folder; `START.bat` removed
- Window title changed to "원클릭 키트 for Cloudflare" (One-Click Kit for Cloudflare)
- One place decides what to block and what to ask, so the window and the black window behave the same
- Paths in a container's `images` setting are also checked for being outside the project

</details>

<details>
<summary><strong>v1.1.1 — 2027-01-01</strong></summary>

- The publish record is saved safely; if it is damaged or read-only, earlier records are kept and the window no longer hangs
- Consent before connecting an address; folders outside the project and link files are blocked from publishing
- Consent before building a container; the black window also asks before connecting an address
- Consent when "preview on my PC" would touch real data or outside code
- Publishing and history are refused once you are confirmed logged out
- A failed account check no longer locks account selection
- Project names containing invisible characters are refused
- Documents rewritten; PDF copies removed

</details>

<details>
<summary><strong>v1.1.0 — 2027-01-01</strong></summary>

- **Edit**: opens the file to change in Notepad
- **Take down**: type the name, then `y` / `n` in the black window
- Publishing from the black window also asks before overwriting the same name
- Fix: an error message containing `10007` could be mistaken for "new name" and overwrite without asking

</details>

<details>
<summary><strong>v1.0.0 — 2027-01-01</strong></summary>

- First release of the dashboard window: install · log in · create · preview · dry run · publish · history · remove
- Checks before publishing: secret files, overwrite, account, commands in the config
- Fixes in the black-window menus

</details>

<details>
<summary><strong>First version — 2026-06-19</strong></summary>

- Install · run · remove `.bat` files, guide documents, Apache-2.0 license

</details>

## 21. Legal · copyright · license · commercial use

> The following is general information, **not legal advice**. It does not guarantee legal effect or safety. Consult a lawyer before important commercial use.

### 21-1. License of this kit

| Item | Content |
|---|---|
| License | **Apache License, Version 2.0** |
| SPDX identifier | `Apache-2.0` |
| Copyright | Copyright 2026-2027 SoDam AI Studio |
| Full text | [LICENSE](./LICENSE) · https://www.apache.org/licenses/LICENSE-2.0 |
| Scope | Code, documents, screen pictures and templates in this repository |

**You may:** use commercially, modify, copy and redistribute.

**When redistributing you must** (section 4 of the license):

1. Give a copy of `LICENSE`.
2. Mark modified files as modified.
3. Keep the original copyright, patent, trademark and attribution notices.
4. Include the attribution notices from `NOTICE`.

The license includes a patent grant (section 3) and **no** trademark permission (section 6).

**Results made from the templates:** projects you create from the templates in `lib\templates` carry none of the above conditions (shipping the license, notices and so on). This is the extra permission in [TEMPLATE-PERMISSION.txt](./TEMPLATE-PERMISSION.txt).

**An easy mix-up:** this kit uses an **open-source license** that allows commercial use. That is different from a "non-commercial use only" license, and from having no license at all (all rights stay with the author).

### 21-2. Third-party programs

The kit **does not bundle or redistribute** the programs below. When you press a button or run an installer, they are downloaded directly from their official sources to your PC.

| Program | License | Source |
|---|---|---|
| Wrangler | MIT OR Apache-2.0 | https://github.com/cloudflare/workers-sdk |
| Sub-packages Wrangler installs with it | Each package's license | npm |
| Node.js | Node.js license (MIT style; bundled components have their own terms) | https://github.com/nodejs/node/blob/main/LICENSE |
| Edge · Chrome · PowerShell · winget | Each company's terms of use | Already on your PC |

The window uses fonts already on your PC and ships no fonts, icons or external images. The screen pictures in the documents were captured by running this kit with sample data.

### 21-3. Commercial use

| Subject | Commercial use |
|---|---|
| This kit | Allowed under Apache-2.0 conditions |
| Wrangler · Node.js | Under their respective licenses |
| **Cloudflare service** | **Governed by Cloudflare's terms.** It is a contract directly between you and Cloudflare |

- Terms: [Self-Serve Subscription Agreement](https://www.cloudflare.com/terms/) · Privacy: [Privacy Policy](https://www.cloudflare.com/privacypolicy/)
- When checked on 2027-01-01, both documents announced that **updated versions take effect on 2027-01-15**.
- A permissive license does not make the Cloudflare service free. Being public on GitHub does not by itself mean anything may be used.

### 21-4. Trademarks

"Cloudflare", "Cloudflare Workers" and "Wrangler" are trademarks or registered trademarks of Cloudflare, Inc. "Node.js", "Windows", "Edge" and "Chrome" are trademarks of their owners. The names are used here **to describe which tool this kit is for**. There is no affiliation, sponsorship or endorsement by Cloudflare. If you redistribute or rename this kit, follow the [Cloudflare trademark guidelines](https://www.cloudflare.com/trademark/).

### 21-5. Responsibility for what you publish

Whoever publishes a page or program is responsible for **copyright, likeness rights, personal data, advertising disclosures and unlawful content**. If you build a service that collects visitors' personal data, you must follow data protection laws (**expert review needed**).

- Korean law texts: [Copyright Act](https://www.law.go.kr/법령/저작권법) · [Personal Information Protection Act](https://www.law.go.kr/법령/개인정보보호법)
- When checked on 2027-01-01, amendments to the Personal Information Protection Act were scheduled to take effect on 2027-03-09 and 2027-07-01.
- If your visitors are in other countries, their laws may also apply (**expert review needed**).

### 21-6. No warranty

This kit is provided **AS IS** with no warranty of any kind. Limits on liability for data loss, charges, service interruption and the like follow sections 7 and 8 of the license. Back up important files first.
