# Copilot CLI Mobile - Azure VM + tmux + Mosh

24/7 persistent GitHub Copilot CLI environment on Azure, accessible from your iPhone via Termius.

## Architecture

```
iPhone (Termius, Mosh mode)
    v SSH port 9898 + Mosh UDP 60000-60010
Azure VM (B2als_v2, Ubuntu 24.04)
    |- tmux session "copilot" (auto-attach on login)
    |- gh CLI + Copilot CLI
    |- fail2ban + UFW + hardened SSH
    `- unattended security upgrades
```

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.10
- [Azure CLI](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli) (`az login` completed)
- An SSH key pair (`ssh-keygen -t ed25519` if you don't have one)
- [Termius](https://apps.apple.com/app/termius/id549039908) installed on your iPhone

## Deploy

```bash
cd /tmp/copilot-mobile

# 1. Configure your values
cp terraform.tfvars.example terraform.tfvars
#    Edit terraform.tfvars - set subscription_id, location, ssh_public_key

# 2. Deploy
terraform init
terraform plan
terraform apply

# 3. Note the outputs
#    public_ip_address = "x.x.x.x"
#    ssh_command       = "ssh -p 9898 dev@x.x.x.x"
#    mosh_command      = "mosh --ssh='ssh -p 9898' dev@x.x.x.x"
```

> **Note:** Cloud-init takes 3-5 minutes after VM creation to finish installing
> all packages and applying configuration. Wait before connecting.

## First-Time VM Setup

SSH into the VM once cloud-init completes (~5 min after `terraform apply`):

```bash
ssh -p 9898 dev@<public-ip>
# You'll land inside a tmux session automatically

# Authenticate GitHub CLI (used by copilot for identity)
gh auth login
# Choose: GitHub.com -> HTTPS -> Login with a web browser

# Authenticate Copilot CLI with same GitHub account
copilot
# -> /login   (follow on-screen instructions)
# -> /remote  (enables remote access - see next section)
```

> **Note:** `copilot` here is the **standalone Copilot CLI** (`/usr/local/bin/copilot`),
> not the `gh copilot` extension. They are different tools.
> The standalone CLI supports agentic sessions, MCP servers, and remote access.

## GitHub Mobile - Remote Copilot Sessions

The standalone Copilot CLI can expose its session to **GitHub Mobile**, so you
can prompt the agent running on your Azure VM from your iPhone *without* opening
a terminal. Termius is still great for full-terminal control, but GitHub Mobile
is the lightest way to steer long-running agent tasks from anywhere.

### How it works

```
iPhone (GitHub Mobile app)
    v HTTPS (GitHub's relay)
Copilot CLI on Azure VM (running inside tmux)
    ^ keeps working whether your phone is online or not
```

The `/remote` command in Copilot CLI registers the session with GitHub and prints
a QR code. Pairing with GitHub Mobile links that session to your GitHub account,
and the app surfaces it under **Agents** tab.

### Pair your VM with GitHub Mobile

1. SSH into the VM (Termius or any SSH client) so you land inside the
   `copilot` tmux session.
2. Start Copilot CLI if it isn't already running:
   ```bash
   copilot
   ```
3. Inside the Copilot CLI prompt, run:
   ```
   /remote
   ```
4. A QR code is rendered in the terminal along with a short pairing URL.
5. On your iPhone, open **GitHub Mobile** -> **Agents** tab ->
   tap **+** -> **Scan QR code** -> point the camera at the terminal.
6. Approve the pairing request. The session now appears in the Agents list.

> **Tip:** If the QR code is too large for your terminal, resize the Termius
> window or use the pairing URL printed underneath - open it on your iPhone
> while signed into GitHub Mobile.

### Using the session from GitHub Mobile

- **Send prompts**: Type natural-language instructions; they execute on the VM
  exactly as if you typed them into the CLI.
- **Approve tool calls**: When the agent requests a potentially destructive
  action (edits, shell commands, network calls), you get a mobile notification
  with **Allow / Deny** buttons.
- **Watch progress**: Streaming output, tool calls, and file diffs render in
  the app. You can background the app - the session keeps running on the VM.
- **Resume later**: Close the app, switch networks, let your phone sleep. The
  tmux session on the VM never drops; reopen GitHub Mobile and you're back.

### Unpair / rotate access

- In GitHub Mobile -> **Agents** -> swipe the session -> **Remove** to revoke
  that device.
- In the CLI, press `Ctrl+C` inside a `/remote` session, or run `/remote` again
  to restart with a fresh pairing token.
- Pairing tokens are tied to your GitHub account; losing your phone is
  recoverable by removing the device from
  [github.com/settings/mobile](https://github.com/settings/mobile).

### When to use GitHub Mobile vs. Termius

| Scenario | Best Tool |
|----------|-----------|
| Quick prompt while walking / commuting | GitHub Mobile |
| Approving agent tool calls away from desk | GitHub Mobile |
| Reading long diffs, editing files directly | Termius (Mosh) |
| Running `git`, `gh`, shell commands manually | Termius (Mosh) |
| Multi-window tmux workflow | Termius (Mosh) |

Both can target the **same** tmux session simultaneously - GitHub Mobile for
light steering, Termius when you need the full terminal.

## iOS Setup - Termius

### Add the Host

1. Open **Termius** -> tap **+** -> **New Host**
2. Fill in:
   - **Label**: `Copilot VM`
   - **Hostname**: `<public-ip>` (from Terraform output)
   - **Port**: `9898`
   - **Username**: `dev`
   - **Use SSH Key**: tap and import your private key
3. Tap **Save**

### Enable Mosh (Recommended)

Mosh survives WiFi<->cellular switches and iPhone sleep/wake - essential for mobile use.

1. Open the saved host -> tap **Edit** (pencil icon)
2. Scroll to **Advanced** -> **Connection Type**
3. Change from **SSH** to **Mosh**
4. Tap **Save**

### Enable Keep Alive

1. In host settings -> **Advanced** -> **Keep Alive**
2. Set interval to **30 seconds**
3. This prevents Azure's idle timeout from dropping your connection

### Optional: Keyboard Shortcuts

Termius has a virtual key bar. The keys you'll use most:

| Action | Keys |
|--------|------|
| tmux prefix | `Ctrl+B` |
| Detach tmux | `Ctrl+B`, then `D` |
| New tmux window | `Ctrl+B`, then `C` |
| Switch tmux window | `Ctrl+B`, then `0-9` |
| Scroll mode | `Ctrl+B`, then `[` |

> **Tip:** Pair a Bluetooth keyboard for the best experience. Termius fully
> supports hardware keyboards with all modifier keys.

## Daily Workflow

```
Option A - GitHub Mobile (light prompts, anywhere):
  1. VM is already running session.sh in tmux
  2. Open GitHub Mobile -> Copilot tab -> Agent Sessions
  3. Session keeps running on VM whether or not you're connected

Option B - Termius / Mosh (full terminal):
  1. Open Termius -> tap "Copilot VM"
  2. You're instantly in your tmux "copilot" session - right where you left off
  3. Work with Copilot CLI, gh, git, etc.
  4. When done: just close the app (Mosh keeps the session alive)
  5. Come back anytime - from iPhone, laptop, or any SSH client
```

## What's Pre-Installed (via cloud-init)

| Tool | Purpose |
|------|---------|
| **tmux** | Persistent terminal sessions |
| **mosh** | Resilient mobile connections |
| **git** | Version control |
| **gh** | GitHub CLI (authentication) |
| **Node.js 22** | Required for npx/Playwright |
| **copilot CLI** | Standalone agentic Copilot CLI with remote access |
| **Playwright Chromium** | Headless browser for web scraping (Yahoo Finance, etc.) |
| **fail2ban** | Brute-force SSH protection |
| **UFW** | Host firewall (ports 9898/tcp, 60000-60010/udp) |
| **unattended-upgrades** | Automatic security patches |

## Security Summary

| Layer | Protection |
|-------|------------|
| **SSH** | Key-only auth, no root, no password, custom port 9898 |
| **NSG** | Only SSH (9898/tcp) and Mosh (60000-60010/udp) allowed inbound |
| **UFW** | Host firewall mirrors NSG rules as defense-in-depth |
| **fail2ban** | Bans IPs after 5 failed SSH attempts for 1 hour |
| **OS** | Unattended security upgrades enabled |
| **tmux** | Auto-locks after 15 minutes of idle |

### Harden Further

Restrict `allowed_source_ips` in `terraform.tfvars` to your IP range:

```hcl
allowed_source_ips = ["203.0.113.42/32"]  # your home/office IP
```

> **Note:** This may break mobile access if your carrier changes your IP.
> Use `["*"]` if you rely on cellular connections, and depend on SSH keys +
> fail2ban for protection instead.

## Troubleshooting

### Can't connect after deployment

Cloud-init may still be running. Check status:

```bash
# From Azure Portal -> VM -> Run Command -> RunShellScript:
cloud-init status --wait
```

Or wait 5 minutes and try again.

### SSH connection refused

The VM's SSH is on port **9898**, not 22. Make sure your Termius host uses port 9898.

### Mosh won't connect

Verify NSG allows UDP 60000-60010:

```bash
az network nsg rule list --resource-group rg-copilot-mobile --nsg-name nsg-vm-copilot -o table
```

### tmux session lost after VM restart

tmux sessions don't survive VM reboots. After reboot, SSH in and a new
`copilot` session is created automatically. Your Copilot CLI session history
persists in `~/.copilot/sessions/`.

## Cost

| Resource | ~Monthly Cost |
|----------|---------------|
| VM (B2als_v2) | ~$24 |
| OS Disk (StandardSSD, 30 GB) | ~$2 |
| Public IP (Standard, static) | ~$4 |
| **Total** | **~$30/month** |

> Use a [Reserved Instance](https://azure.microsoft.com/en-us/pricing/reserved-vm-instances/)
> (1-year) to reduce VM cost by ~30-40%.

## Tear Down

```bash
terraform destroy
```
