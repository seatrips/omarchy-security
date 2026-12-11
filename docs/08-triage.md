# 8. When you get a notification

Every Security Watch scan ends with one popup:

| Popup | Means | What to do |
|---|---|---|
| 🟢 happy face, **all good** | the scan found nothing new | nothing: this is the "it works" sign. It fades by itself |
| 🟠 neutral face, **something to check** | something new that's usually harmless but worth a look (a new open port, a failed service, a security update, a `.pacnew`, a "usually normal" rkhunter warning) | click **Check with Claude** or **Show details**. It stays until you close it |
| 🔴 unhappy face, **something is wrong** | firewall or OpenSnitch off, sshd on, Bluetooth auto-accept back, passwordless sudo for everything, or rkhunter sees changed system files or rootkit signs | look now: **Check with Claude**, or **Show details** and the steps below |

**Show details** lists the new findings worst first (also in `/var/lib/security-watch/last-alert.txt`).
The full history: `sudo tail -40 /var/log/security-watch.log`.

| Finding | Meaning | What to do |
|---|---|---|
| **Security updates available — run omarchy update** | an installed package has a known vulnerability and the fixed version is out | `omarchy update` |
| **Rootkit Hunter warning** | rkhunter saw something unusual | see below; don't whitelist without checking |
| **Lynis security warning** | a new hardening warning | `sudo lynis show details <TEST-ID>` |
| **System check warning: Failed service** | a service failed | `systemctl status <name>`, `journalctl -u <name> -b` |
| **Config needs merging** | an update shipped a new default config next to yours (`.pacnew`) | compare with `diff`, merge what's new, delete the `.pacnew` |
| **Listening on network** | a program opened a TCP port reachable from outside | find the program in the message; if you didn't expect it, stop or disable it. ufw drops it from outside **unless** ufw has a rule for that port (`sudo ufw status`; Omarchy allows 53317 for LocalSend) |
| **Passwordless sudo** | a new NOPASSWD rule appeared | a rule for **one specific command** from Omarchy is normal; `ALL` is not: find which package or person added it |
| **Firewall (ufw) is not active** / **OpenSnitch is not running** | a firewall is off | `sudo systemctl enable --now ufw` / `sudo systemctl enable --now opensnitchd` |
| **sshd is enabled** | the SSH server will start at boot | `sudo systemctl disable --now sshd` unless you need it |
| **bt-agent … no longer masked** | an update brought Bluetooth auto-accept back | `systemctl --user mask bt-agent.service` |
| **Blocked network protocol: X** | a program tried to use a blocked protocol | if you know and need that program, delete its line in `/etc/modprobe.d/blocked-protocols.conf` |

## Checking an rkhunter warning

1. Read the exact line in `/var/log/rkhunter.log`: which file, which test.
2. **File properties changed** (hash, size, date): did an update just replace it? `pacman -Qo <file>` gives the package; `pacman -Qkk <package>` checks it against the package's own hashes. If pacman says it's fine, run `sudo rkhunter --propupd`.
3. **Hidden file or `/dev` file:** find what made it. `ls -la`, `file`, `pacman -Qo`, and for `/dev/shm` files check which program has them open: `sudo lsof <file>`.
4. **Suspicious (large) shared memory segments:** the warning names the process. Java and Electron apps
   (for example the Sparrow wallet) hold a buffer just over rkhunter's 1 MB limit; that's normal. If it's an
   app you installed and trust, whitelist its path: `ALLOWIPCPROC=/path/to/program`.
5. **Network TCP port N is being used. Possible rootkit: …:** rkhunter knows ports that old rootkits used.
   A normal program can pick the same number as a random port. `sudo ss -tnp | grep :N` shows which program;
   if nothing is on it any more, it was a passing connection. A rootkit named for Solaris or BSD can't run on Linux.
6. **User or group 'X' has been added:** a package you just installed made its own system user
   (for example `clamav`). `pacman -Qi X` and the install date in `/var/log/pacman.log` confirm it.
7. Only when you know it's harmless, add a line to `/etc/rkhunter.conf.local` (`ALLOWHIDDENFILE=`, `ALLOWDEVFILE=`, `SCRIPTWHITELIST=`, `ALLOWIPCPROC=`) with a comment saying what it is.
8. If you **can't** explain it: take the laptop off the network and ask for help before you do anything else.

## An app suddenly can't connect

Almost always OpenSnitch: you missed its popup and it's now denied for 12 hours. OpenSnitch → **Rules** → delete that app's deny rule → restart the app → allow it in the popup. See [07-opensnitch-last.md](07-opensnitch-last.md).
