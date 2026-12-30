# Table of Contents

* [Choose which Prerequisite CLI's and Other Tools to Install](#tools-used)
* [System Setup for bash and PowerShell Profiles](#system-setup)
* [Machine Setup: PowerShell Profile & Azure CLI](#machine-setup)
* [How to use bashcuts](#how-to)
* [Azure DevOps, Azure resources, and timers (moved to azure-powcuts)](#azure-powcuts)

<br>

***

<br>

# <a name="tools-used"></a>Choose which Prerequisite CLI's and Other Tools to Install

- node - https://nodejs.org/en/download
- in order to use powershell shortcuts -> Powershell 7 (and higher) - Installation instructions by operating system: https://github.com/powershell/powershell#get-powershell
- GitHub CLI: https://cli.github.com/
- CumulusCI: https://cumulusci.readthedocs.io/en/stable/
- jQ: https://stedolan.github.io/jq/
- Azure CLI (only if you use the bash `az-*` aliases or [azure-powcuts](#azure-powcuts)): https://aka.ms/installazurecli
  - plus the `azure-devops` extension for the Azure DevOps shortcuts: `az extension add --name azure-devops`
- sfdx plugins:
  - sfdx scanner: https://forcedotcom.github.io/sfdx-scanner/
  - sfdx texei: https://github.com/texei/texei-sfdx-plugin
  - sfdx shane-plugins: https://github.com/mshanemc/shane-sfdx-plugins
  - sfdx data move utility sfdmu: https://github.com/forcedotcom/SFDX-Data-Move-Utility
 
<br>

***

<br>

# <a name="system-setup"></a> System Setup for bash and PowerShell Profiles

<br>

**IMPORTANT FOR MAC USERS** There are several use cases of the command "start" that allows files and websites to be opened from the terminal. An "if check conditional" has been introduced to create an alias for the mac command "open" to run whenever "start" is entered. From my initial setup on a mac this has been working for me but if any erros around "start is not a command" we can also replace all instances of "start" with "open" locally in your bashcuts clone to your machine.

<br>

## SETUP FOR BASH TERMINAL:

Shortcuts using bashrc or bash_profile files. Many of the shortcuts provide prompts to support populated necessary arguments/flags to make the functions work

You may not already have a .bashrc file on your system. To create one, open a bash terminal and copy and paste the below command in the terminal or create a new file in your user directory with the name **.bashrc**

**touch ~/.bashrc**

You can also use the .bash_profile file instead of the .bashrc.

To get started, add the below content and associated logic to the your .bashrc file and from there it will load up all the aliases and functions referenced from the .bcut_home file.

To open the .bashrc file that was created above type in the terminal: start ~/.bashrc

**IMPORTANT** -- clone the bashcuts directory into a folder directory structure without spaces or the source command won't be able to evaluate the path correctly (still working on setting it up correctly to not care about spaces). Also note you will have to provide that path to the variable below:

```
PATH_TO_BASHCUTS="/c/path/to/your-parent-directory-where-bashcuts-will-be-cloned-into/"  
if [ -f $PATH_TO_BASHCUTS/bashcuts/.bcut_home ]; 
then 
    echo "bashrc loaded"
    source $PATH_TO_BASHCUTS/bashcuts/.bcut_home
else
    echo "missing bashrc"
fi
	
```

<br>

## SETUP FOR PowerShell Terminal AND PowerShell Debugger Terminal in VS Code:

Once PowerShell Core has been installed on your machine you can open up a new PowerShell terminal in VS Code or a standalone PowerShell Terminal.

> **New to PowerShell profiles or the Azure CLI?** See [Machine Setup: PowerShell Profile & Azure CLI](#machine-setup) below for a from-zero walkthrough of finding, creating, and editing your `$profile` (with screenshots) plus installing and configuring `az`. The snippet below assumes you already have a profile file open for editing.

With the PowerShell Profile open add the following code snippet AND **IMPORTANT** replace the path directories to point to where the bashcuts directory was cloned to.

We will know if its working as expected if the terminal prompts out "powershell starting" on initialization/opening:

```

$path_to_bashcuts_parent_directory = 'C:\git'
$bashcuts_git_directory = "bashcuts"
if ("$path_to_bashcuts_parent_directory\$bashcuts_git_directory" -ne $NULL) {
    $path_to_bashcuts = "$path_to_bashcuts_parent_directory\$bashcuts_git_directory"
    Write-Host "PowerShell bashcuts exists"
	. "$path_to_bashcuts\powcuts_home.ps1"
} else {
	Write-Host "Cannot find bashcuts"
    Write-Host "pow_home not setup"
}

```

For the PowerShell terminal from the VS Code PowerShell extension, we can use the same steps as above. It more than likely will be a different profile to update. See [Machine Setup: PowerShell Profile & Azure CLI](#machine-setup) for the difference between the standalone-pwsh profile and the VS Code-host profile.

***

<br>

# <a name="machine-setup"></a>Machine Setup: PowerShell Profile & Azure CLI

This section is a from-zero walkthrough for a fresh machine: get your PowerShell `$profile` under control, then install and configure the Azure CLI (`az`) so the `az-*` shortcuts work. Everything below is one-time-per-machine setup.

<br>

## Managing your PowerShell profile

Your `$profile` is the script PowerShell runs every time a terminal starts — it's where bashcuts gets wired in (see [System Setup](#system-setup) above) and where [azure-powcuts](#azure-powcuts) gets wired in, if you use it.

### Find the active profile

```powershell
$profile                      # path PowerShell loads for the current host
$PROFILE.CurrentUserAllHosts  # shared across every PowerShell host on this machine
```

**Heads up — VS Code uses a different profile.** A standalone `pwsh` terminal and the VS Code PowerShell-extension terminal each load their **own** `$profile` path. Run `$profile` in each terminal to see the two distinct paths; if a shortcut works in one but not the other, you've likely only wired up one of them. `$PROFILE.CurrentUserAllHosts` is the path that applies to both, if you'd rather maintain a single file.

### Create it if it doesn't exist

```powershell
New-Item -ItemType File -Path $profile -Force
```

`-Force` creates any missing parent directories so this works on a clean machine.

### Edit it

```powershell
code $profile    # open in VS Code (recommended — syntax highlighting for .ps1)
start $profile   # or open in your OS default editor
```

If `start $profile` prompts for which application to open the file in, choose VS Code and tick the checkbox to use VS Code for all `.ps1` files.

Here's a screen shot of the empty profile being opened in VS Code:

![image](https://github.com/jdschleicher/bashcuts/assets/3968818/c76f2eb0-6091-496a-bfe5-d1dafe557b27)

Here's a side-by-side view of a regular PowerShell core terminal and the PowerShell VS Code extension terminal — note each has its own profile:

![image](https://github.com/jdschleicher/bashcuts/assets/3968818/f52313f0-a877-4971-828a-954fead5c25d)

### Reload after editing

You don't have to close and reopen the terminal — dot-source the profile to re-run it in the current session:

```powershell
. $profile
```

<br>

## Configuring the Azure CLI (`az`)

The bash `az-*` aliases here, and the PowerShell Azure DevOps shortcuts in [azure-powcuts](#azure-powcuts), all shell out to the Azure CLI. Get `az` installed and configured once and they all light up. (`az-Connect-AzDevOps` in azure-powcuts automates several of these steps interactively on first run — this is the manual reference.)

### 1. Install the Azure CLI

Follow Microsoft's per-OS installer: https://aka.ms/installazurecli

### 2. Verify the install

```powershell
az version
```

You should see a JSON blob with `azure-cli` and your installed version. If `az` isn't found, reopen your terminal so the updated `PATH` takes effect.

### 3. Sign in

```powershell
az login
```

This opens a browser to authenticate. On a headless box, or when the browser flow won't complete, use device-code auth:

```powershell
az login --use-device-code
```

If your organization spans multiple Entra ID tenants, target the right one explicitly:

```powershell
az login --tenant <tenant-id-or-domain>
```

### 4. Keep it current

```powershell
az upgrade
```

The `azure-devops` extension and the `az boards` surface move quickly; an out-of-date CLI is a common cause of confusing errors.

### 5. Pick the right subscription

```powershell
az account show                          # which subscription am I on?
az account list --output table           # all subscriptions available to me
az account set --subscription "<name-or-id>"
```

### 6. Add the `azure-devops` extension

Required for every `az boards` / `az devops` call the shortcuts make:

```powershell
az extension add --name azure-devops
```

(`az-Connect-AzDevOps` in azure-powcuts will offer to install this for you on first run.)

### 7. Set your org and project defaults

Org and project are stored in your Azure CLI profile — not in PowerShell env vars — so you only do this once per machine (or after switching orgs):

```powershell
az devops configure --defaults organization='https://dev.azure.com/myorg' project='My Project'
```

With those seven steps done, the bash `az-*` aliases are ready. For the PowerShell work-item shortcuts, head to [azure-powcuts](#azure-powcuts).

***

<br>

# <a name="how-to"></a>How to use bashcuts

<br>

### The bashcuts commands (for the majority of commands) have a convention of 'verb-noun' and meant to be auto-filled with tab-tab to avoid any typos or copy/paste mistakes
![image](https://github.com/jdschleicher/bashcuts/assets/3968818/6eeb578a-e6f1-4e3e-89f2-efd4e09872dc)


### Press tab twice for auto-fill and available command options:
![image](https://github.com/jdschleicher/bashcuts/assets/3968818/3e4b7f16-831e-4134-a5a5-3998f5e6032e)


### To See Where Shortcuts are Loaded and may be available
- "o-" for "Open" --> "o-sfdx" will open the file containing all aliases and supporting logic for sfdx cli shortcuts. With the sfdx-bashcuts (or any bashcuts commands file) can be easily searched, modified, or new commands added and can be committed. When modifying files enter the command "reinit" when done to reload the current terminal instead of closing and repopening.
- To see all possible aliases and associated functions, in bash terminal, type "o-" and then press tab twice to see options of each file of shortcuts
![image](https://github.com/jdschleicher/bashcuts/assets/3968818/cc4af98b-2e74-4d30-b64e-1637c7fd0823)

![image](https://github.com/jdschleicher/bashcuts/assets/3968818/87f2fefe-f81f-42a8-b6fc-100e2292703b)

## Outlook day agenda (`ol-`, PowerShell + Windows)

If you run desktop Outlook on Windows, the `ol-` shortcuts (in `powcuts_by_cli/outlook_agenda.ps1`) show your day from the terminal — no alt-tab into Outlook:

- `ol-Show-OutlookDay` (alias `ol-day`) — today's meetings, then the open tasks you're expected to work on (due today or overdue)
- `ol-Get-OutlookAgenda` / `ol-Get-OutlookTasks` — the same data as objects you can pipe/filter (`ol-Get-OutlookAgenda | Format-List`)
- `ol-Show-OutlookAgenda` / `ol-Show-OutlookTasks` — the individual tables

These read the Calendar and Tasks folders via Outlook COM automation, so they require **Windows + the desktop Outlook client** (no cloud/Graph auth). On macOS/Linux — or if Outlook can't be reached — every command prints a short hint and exits cleanly.

If you also load [azure-powcuts](#azure-powcuts) (after bashcuts), your assigned work items appear automatically as a **🎯 Azure DevOps** section at the bottom of `ol-Show-OutlookDay` — the active items in your current iteration, sorted by priority. It's read-only and served straight from the existing assigned cache (no extra sync or `az` callout), so run `az-Sync-AzDevOpsCache` if the section says the cache isn't found. Pass `ol-Show-OutlookDay -NoWorkItems` to hide it and show only the built-in agenda + tasks. The Outlook module has no hard dependency on `az-*`: on a machine without azure-powcuts the section simply doesn't appear.

## Opening VS Code Snipppets

When using VS Code it is HIGHLY recommend to setup VSCode settings sync: https://code.visualstudio.com/docs/editor/settings-sync

This will sync settings, keyboard shortcuts, much more, AND SNIPPETS. 

For windows machines, the snippets are stored in an expected directory, so we can created custom snippet files or use VSCode made snippet files and quickly open them to add new snippets as needed. VS-Code saves those snippets via sync and bashcuts allows us to easily open, edit, and add to them without leaving our VS Code editor.

![image](https://github.com/jdschleicher/bashcuts/assets/3968818/00f97b96-60a3-488a-9eca-71202fd922d2)

***

<br>

# <a name="azure-powcuts"></a>Azure DevOps, Azure resources, and timers (moved to azure-powcuts)

The PowerShell Azure suite that used to live here now has its own repo: **[azure-powcuts](https://github.com/jdschleicher/azure-powcuts)**. That covers:

- The Azure DevOps work-item shortcuts (`az-Connect-AzDevOps`, `az-Sync-AzDevOpsCache`, `az-Show-Assigned`, the `az-New-AzDevOps*` creators, draft mode, `az-help`)
- The daily viewer and the Azure Resource Viewer
- Timer sessions and unplanned work sessions

Command names and the cache folders (`~/.bashcuts-az-devops-app/`, `~/.bashcuts-az-resources-app/`) are unchanged, so existing cached data carries over without a re-sync.

### Using both

Follow the azure-powcuts README to clone it, then dot-source it from your PowerShell `$profile` **after** bashcuts:

```powershell
$path_to_bashcuts = "C:\git\bashcuts"
. "$path_to_bashcuts\powcuts_home.ps1"

. "C:\git\azure-powcuts\azure_powcuts_home.ps1"
```

The order matters: azure-powcuts adds its work-item section to `ol-Show-OutlookDay` while it loads, and only if the bashcuts Outlook commands already exist.

The bash `az-*` aliases in `bashcuts_by_cli/.az_bashcuts` stay in bashcuts and need only the [Azure CLI setup](#machine-setup) above.
