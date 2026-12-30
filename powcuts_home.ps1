  Write-Host "powershell starting"

$pow_sfdxcli = Get-Content "$path_to_bashcuts\powcuts_by_cli\sfdx_cli.ps1"
if ($pow_sfdxcli -ne $NULL) {
 . "$path_to_bashcuts\powcuts_by_cli\sfdx_cli.ps1"
} else {
    Write-Host "no sfdx cli"
}

$pow_common = Get-Content "$path_to_bashcuts\powcuts_by_cli\pow_common.ps1"
if ($pow_common -ne $NULL) {
 . "$path_to_bashcuts\powcuts_by_cli\pow_common.ps1"
} else {
    Write-Host "no powcli"
}

$pow_open = Get-Content "$path_to_bashcuts\powcuts_by_cli\pow_open.ps1"
if ($pow_open -ne $NULL) {
 . "$path_to_bashcuts\powcuts_by_cli\pow_open.ps1"
} else {
    Write-Host "no pow_open"
}

$pester = Get-Content "$path_to_bashcuts\powcuts_by_cli\pester.ps1"
if ($pester -ne $NULL) {
 . "$path_to_bashcuts\powcuts_by_cli\pester.ps1"
} else {
    Write-Host "no pester"
}

$git_common = Get-Content "$path_to_bashcuts\bashcuts_by_cli\.gitcli_bashcuts"
if ($git_common -ne $NULL) {
    . "$path_to_bashcuts\powcuts_by_cli\git_common.ps1"
} else {
    Write-Host "no pester"
}

$jira_setup = Get-Content "$path_to_bashcuts\powcuts_by_cli\jira_automations.ps1"
if ($jira_setup -ne $NULL) {
 . "$path_to_bashcuts\powcuts_by_cli\jira_automations.ps1"
} else {
    Write-Host "no jira_automations.ps1"
}

# azure-powcuts (when installed) must load after bashcuts: it registers its
# work-item section through Register-OutlookDaySection, defined in
# outlook_agenda.ps1.
$outlook_agenda = Get-Content "$path_to_bashcuts\powcuts_by_cli\outlook_agenda.ps1"
if ($outlook_agenda -ne $NULL) {
 . "$path_to_bashcuts\powcuts_by_cli\outlook_agenda.ps1"
} else {
    Write-Host "no outlook_agenda.ps1"
}
