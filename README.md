# Lab Start

Lab Start starts a single GUI that is designed to make it easy for students to prepare the Skillable Check Point labs.
Designed to run **A-GUI** and help prepare the labs properly before starting the lab steps.
Includes extra tools and aims to be a single reference for anything outside of the Check Point book, including lab preparation and bonus extras.

## Start it (on A-GUI, in PowerShell)

```powershell
irm https://raw.githubusercontent.com/Caminoltd/Lab-Start/main/go.ps1 | iex
```

This opens the window and adds a **Lab Start** shortcut on the desktop, so students can reopen it after A-GUI restarts. The shortcut always fetches the latest version.

## Tabs

| Tab | What it does |
| --- | --- |
| 1. Localise | Applies keyboard and timezone to every lab VM in one click, without going to RDP-HOST. Lab Start reopens by itself after A-GUI restarts (RunOnce) and shows the result. |
| 2. Lab checklist | Steps to tick off; ticks are saved on A-GUI for that user. |
| 3. Credentials & IPs | Logins and IPs for the chosen course; double-click a cell to copy it. Button opens the course's credentials PDF. |
| 4. Check Point Tools | The chosen course's documents, then the main tools. "Show everything" lists the rest of the folder. |
| 5. Lab notes | Notes for the chosen course, plus buttons for the course page (lab notes, topology) and the checklist on caminoltd.github.io. |
| 6. Extras | Optional tools (MobaXterm setup, SmartConsole cleanup, ...) from `extras` in content.json. Each runs in its own PowerShell window. |
| 7. Gaia commands | Runs clish or expert commands on ticked Gaia hosts in parallel via plink. Skips hosts that are off (port 22 check), accepts host keys, detects the login shell (clish commands are wrapped in `clish -c` on bash hosts), one SSH call per command with a timeout, so nothing hangs. Built-in item: keyboard and time zone for the country chosen in tab 1 (the original `changes.ps1` Gaia sequence; restarts the host), for VMs that were off when Localise ran. Hosts and commands: `gaiaHosts` / `gaiaCommands` in content.json. |

The student chooses their course at the top right (remembered on A-GUI). Every course uses the same A-GUI image, so the course choice decides what tabs 3 to 5 show.

Tabs 2 to 5 are filled from **`content.json`** (cached on A-GUI in case the download fails): edit that file to change the wording, credentials, tool descriptions or notes. No code change needed.

## Without the window (trainer use)

`LabStart.ps1 -Do` runs Optimise and/or Localise with the same settings as the buttons, waits for each run on RDP-HOST to finish, and prints the per-VM result. Steps run in the order given. No VM restarts unless `-Restart`.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\LabStart\LabStart.ps1" -Do Optimise,Localise -Course CCSA -Country 'United Kingdom'
```

`-Keyboard` (name or Windows code, e.g. `en-GB`) overrides the country's keyboard; `-WaitMinutes` (default 45) limits the wait for each step. Exit code 0 when every VM took the change. The course and country are saved, so the window opens with the same choice.

## How Localise works

1. A-GUI connects to RDP-HOST with PowerShell remoting (WinRM) as `Admin`. Tested in a CCSA lab on 10 Nov 2026: this works with no extra setup.
2. It copies the localisation engine `LabLocalise.ps1` (from this repo, same commit as Lab Start) and a `settings.json` for the chosen country and keyboard to `C:\scripts\LabStart\` on RDP-HOST, and starts it as a one-off scheduled task (`LabStart-Localise`, running as Admin). The run therefore carries on when A-GUI restarts part-way through.
3. The engine does not use the image's own `changes.cmd` / `changes.ps1` at all. It localises RDP-HOST itself (no restart), then in parallel: every Windows VM over WinRM as `ALPHA\Administrator` (time zone, language list = chosen keyboard + en-US, rewrites `C:\scripts\local_changes.ps1` so the image's logon script keeps the new settings, restart after 60 s), and every Gaia host over plink (time zone, keyboard map, login shell back to clish, save config, restart). Hosts that are off are skipped and listed. Cluster addresses (`gaiaLateHosts`, default 10.1.1.1) run last and are skipped when they answer as a member that is already done, so a cluster member is never restarted twice. Optional per-course host lists: `localiseHosts` in content.json.
4. Progress goes to `C:\scripts\LabStart\status.json` and `localise.log` on RDP-HOST. The Localise tab polls them every 10 seconds, and reads them again when Lab Start is reopened after the restart.

## Status

- **Engine 1.6.6**: a service that will not stop no longer holds up a VM. Each service stop in Optimise waits at most 20 s; a service still stopping after that has its process ended when no other service shares it (otherwise it is left to stop by itself), is set to Disabled anyway, and is reported as 'stuck services'. Found 3 Dec 2026 in a CCSA lab: DiagTrack on A-LDAP stayed in Stop Pending after a lab resume and Optimise waited until its 20-minute limit.
- **v0.9.7**: `-Do Optimise,Localise -Course <code> -Country <name>` runs the tab 1 actions without the window (for trainer tools that prepare a lab from another machine). The buttons and `-Do` share one settings builder.
- **v0.9.2 / engine 1.6.0**: From the 26 Nov 2026 CTPS and CCAS tests. Optimise now also stops runs already in progress when it is applied (compatibility appraiser / CompatTelRunner, Firefox background update, OneDrive updaters; browser installers are left to finish); switches off the Windows Update, Update Orchestrator and InstallService scheduled tasks, the whole Application Experience task folder and the OneDrive per-machine update task; clears the Delivery Optimization cache (1.3-1.8 GB in the CTPS/CCSA images); with `quietDefender`, also stops Defender updating at start-up. While it runs, the status names the VMs still working every 30 s, and a VM that hits the 20-minute limit is reported as such (settings already made there stay). Localise now also copies the chosen keyboard list to the logon screen and to new user profiles (as Region > Administrative > Copy settings), because the images default to German (0407) there: the logon screen, new RDP sessions and new users started on German even after the per-user list was changed. The result line reports the logon-screen keyboard it found afterwards (Windows 11 22H2+/Server 2025 use the built-in `Copy-UserInternationalSettingsToSystem`). A scheduled task (`LabStart-ReconnectKeyboard`) re-applies the keyboard when a session is reconnected (RDP or console) or unlocked, because a reconnect is not a logon and the logon script does not run. The Localise tab now lists each lab VM's result first (OK / FAIL / CHECK / SKIP), and the status line names any VM that did not take the change. CPVS Extras: Poll sleep check / enable / disable (Set-PollSleep from CheckPoint-DPDK-Poll-Mode).
- **v0.9.1 / engine 1.5.0**: Optimise also switches off the update agents and Windows maintenance found in the 25 Nov 2026 launch tests (CTPS and CCSA): Edge, Chrome (Google Update/GoogleUpdater), Firefox and OneDrive updaters (policies, services, tasks); Windows Update and Delivery Optimization (policies; wuauserv, UsoSvc, DoSvc, InstallService - Windows may restore UsoSvc/DoSvc, the policies still hold); telemetry and compatibility inventory policies at minimum; Windows automatic maintenance (`MaintenanceDisabled`) and its heavy tasks (disk clean-up, component clean-up, disk check, Storage Sense, memory diagnostic, RegIdleBackup and others). Optional per course: `optimise.<course>.quietDefender = true` switches off Defender definition and cloud updates where Defender is the running antivirus - never where Check Point Endpoint is installed; real-time protection stays on. Gaia VMs untouched.
- **Engine 1.3.2**: Gaia hosts keep the login shell they had: one that logged in to bash (CPVS Border-Router) is no longer switched to clish.
- **v0.8.4 / engine 1.3.1 (CPVS)**: per-course `localiseHosts` can now list `linux` and `vyos` hosts as well as `windows` and `gaia`. Linux servers (e.g. CPVS A-DMZ, CentOS, root) get `timedatectl` + `localectl set-keymap`; VyOS routers (vyos) get `set system time-zone` from a vbash script file. Windows logins now also try `.\admin` (non-domain VMs such as CPVS C-Host and A-Remote). CPVS entries: host list (A-LDAP 192.168.110.101, A-Host .111.201, B-Host .120.201, C-Host .130.201, A-Remote 192.0.2.201, A-DMZ Linux, A-/B-/C-INT-Router), Optimise keeps SmartConsole R82.10 and R82, Gaia commands host list. Border-Router is Gaia R80.20 (admin, expert login shell) and is in the CPVS Gaia list; C-GW is not covered (no SSH from RDP-HOST). Tested 18 Nov 2026 in a fresh CPVS lab: Localise 16 of 16 done without restarts; Optimise 7 of 7, R82.10 and R82 kept.
- **v0.8.3 + CTPS tools**: Extras now merge the shared tools with a per-course list, so course-specific entries appear only in that course. New CTPS entries (in `extras.CTPS`): **HTTPS on A-DMZ add/remove** (`dmz-https.ps1` adds a self-signed cert + 443 binding to A-DMZ IIS via RDP-HOST, for an internal HTTPS-inspection target); and three **TP test** items (`ctps-tests.ps1`): malware/bot test pages from A-GUI (EICAR, wicar, Anti-Bot, threat-cloud), the Attacker steps on Kali via RDP-HOST (nikto + large-ICMP hping3), and a timed ICMP flood for the Lab 10A penalty box. Also `gaiaHosts.CTPS` = single gateway A-GW (10.1.1.1). A-GUI reaches Kali only through RDP-HOST; Kali needs SSH on (`sudo systemctl enable --now ssh`). Tested 12 Nov 2026 in a live CTPS lab with HTTPS inspection and Threat Prevention on.

- **traffic.ps1**: the traffic generator Extras now start in one step. `traffic.ps1 -Action Start` starts the Lab-Traffic-Gen server on A-Host through RDP-HOST (one-off SYSTEM scheduled task, so it outlives the remote session), waits until iperf3 listens, then starts the client on A-GUI; Stop and Status cover both. If the policy blocks A-GUI, it lists the rules to add. Tested 11 Nov 2026 in a fresh CCSA lab.
- **v0.8.2 / engine 1.2.0**: Optimise also switches off background scheduled tasks (weekly disk optimisation, compatibility appraiser, CEIP, disk diagnostics, WinSAT, error-report queue, feedback, maps), hibernation (if a hiberfil.sys exists), Windows Error Reporting and, on servers, Print Spooler; and sets visual effects to best performance for every profile (loaded, unloaded and default) and in the logged-on sessions. Edge/Chrome updates, Windows Update and .NET NGEN are left alone. CTPS Gaia host list: 10.1.1.1 is the single gateway A-GW. Tested 11 Nov 2026 in a fresh CCSA lab: Localise switched the keyboard in all 6 Windows sessions; Optimise in under 3 minutes.
- **Engine 1.1.3**: without restarts, the keyboard also changes in sessions that are already logged on. A one-off task for the Users group runs `session_keyboard.ps1` in each logged-on session: it sets the language list, switches the active keyboard (LoadKeyboardLayout, default input language, WM_INPUTLANGCHANGEREQUEST), then checks the taskbar's layout and, if needed, sends the switch to the taskbar directly or restarts Explorer. Results in `C:\scripts\LabStart\session_keyboard.log` on each VM. Tested 11 Nov 2026 in a fresh CCSA lab: all six Windows VMs showed ENG without a restart.
- **v0.8.1**: no restarts by default. Tab 1 option is now **Restart the VMs afterwards (not needed)**, unticked; the Gaia commands item **Keyboard and time zone** no longer restarts the host.
- **v0.8.0 / engine 1.1.0**: tab 1 gets **Optimise lab VMs** (engine mode `optimise`, no restarts): removes SmartConsole versions not in `optimise.keepSmartConsole` (default R82) with their shortcuts; disables Windows Search, SysMain, DiagTrack and, on the servers, VMware Tools; removes OneDrive set-up start-up entries from every profile; High performance power plan; clears the Windows Update download cache. Tab 1 also gets **Without restarting the VMs**: engine `noReboot`, and Lab Start sets the keyboard in the A-GUI session itself. New Extra **Update lab tools** (winget: PuTTY, WinSCP, Notepad++, 7-Zip). Tested in a fresh CCSA lab 11 Nov 2026: no-restart localise (A-GUI not restarted, ENG at once), Optimise in under 3 minutes freeing 10.8 / 9.5 / 10.8 GB on RDP-HOST / A-HOST / A-GUI, R82 still starts, Update lab tools to PuTTY 0.85 (plink still works with Gaia).
- **v0.7.3**: bookmark buttons go out to RDP-HOST and back in to A-GUI as its local Admin (a fresh CCSA lab refuses WinRM sessions from A-GUI to itself, for every account); the old loopback route is kept as a fallback. Engine 1.0.1 (cluster address handled last) re-published: 1.0.0 had been synced by mistake. Full test in a fresh CCSA lab 11 Nov 2026: UK from the German defaults, Windows VMs incl. local_changes.ps1, Gaia time zones, ClusterXL back to Active/Standby, Lab Start reopened after the restart, bookmarks add/remove.
- **v0.7.2**: browser bookmarks are optional: buttons 'Add browser bookmarks' and 'Remove bookmarks' on tab 3 (nothing is added at start-up any more). Once added, they follow a course change. Remove deletes the policies and any policy keys left empty, so the browsers stop showing 'Managed by your organization'. Extras: traffic generator start / stop. Tested on A-GUI 11 Nov 2026.
- **v0.7.1 / engine 1.0.1**: new engine `LabLocalise.ps1` replaces the `changes.ps1` patch method, so Lab Start no longer depends on the image's scripts. Tested in a CCSE lab on 11 Nov 2026: Netherlands (all 6 Windows VMs + RDP-HOST on W. Europe / en-US, 7 Gaia hosts on Europe/Amsterdam) and back to United Kingdom (GMT / en-GB, Europe/London); whole run about 10 seconds plus restarts. Cluster VIP handled last. Lab Start reopens after the restart with the same commit (`-Ref`).
- **v0.6.0**: web portal bookmarks: when a course is chosen (and at every start), the https addresses from its credentials list are added to Chrome, Edge and Firefox as a 'Lab - <course>' folder on the bookmarks bar. Written as machine browser policies through a WinRM session to A-GUI itself as ALPHA\\Administrator (no UAC prompt). Extra links per course: `bookmarks` in content.json. 'Open web address' button on tab 3. More Gaia commands (show version all, hcp -r all, show cluster state, show security-gateway policy, show route); command output up to 80 lines. Extras can run elevated / in PowerShell 7. Localise moves en-US to second place in the Windows language list (winget was falling back to French).
- **v0.5.0**: tab 7 Gaia commands (replaces Plink-Automation, which hung on interactive clish sessions). Tested 10 Nov 2026 on clish and bash hosts.
- **v0.4.0**: tab 6 Extras.
- **v0.3.0**: 31 countries plus a keyboard choice (values checked against the original `changes.ps1` menus). The runner adds a `custom` case to the SkillableMods preset block and calls `changes.ps1 'RDP-HOST' 'custom' <winKbd> <gaiaKbd> <winTz> <region> <zone>`. `go.ps1` pins the latest commit so new versions load at once. Tested in a CCSE lab on 10 Nov 2026 (Ireland): Gaia hosts set to Europe/Dublin, A-GUI restarted and Lab Start reopened by itself showing Done.
- **v0.2.0**: course selector; per-course credentials (CCSA, CCSE; others use `default`); tools tab filtered; notes link to the course pages; auto-reopen after the restart.
- **v0.1.0**: UK only.
- `content.json` holds only values confirmed so far. Add per-course credentials, IPs and lab notes.

## Test plan for a fresh lab

1. On A-GUI, run the one-liner. The window opens and the shortcut appears.
2. The Localise tab says "Not applied yet in this lab".
3. Click Apply and confirm. The status shows progress, and A-GUI restarts about a minute later.
4. Log back in and double-click the Lab Start shortcut. The Localise tab should say Done.
5. Check one Gaia host (`show clock`, `show timezone`) and the keyboard on a Windows VM other than A-GUI.
6. On RDP-HOST, `C:\scripts\LabStart\localise.log` should hold the full output.

## Bundled tools

The Extras that need helper scripts load them from `tools/` in this repo, so Lab Start depends on no other repository:

| Folder | Used by |
|---|---|
| `tools/pollsleep` | Poll sleep - check / enable / disable (`Set-PollSleep.ps1`; `start.ps1` is a stand-alone menu) |
| `tools/mobaxterm` | MobaXterm setup (script and session bookmarks) |
| `tools/smartconsole` | SmartConsole cleanup |
| `tools/traffic` | Traffic generator (`traffic.ps1` runs `LabTraffic.ps1`; `bin/openload.exe` for HTTP load) |

Update these copies here; the Extras always fetch them from `main`.
