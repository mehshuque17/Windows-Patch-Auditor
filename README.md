# Windows Patch Auditor

A read-only Windows hotfix inventory for administrators. Run from Windows PowerShell 5.1. No SCCM, internet access, external modules or web server required. Version 0.1.0 is a preview.

## Upload from a phone

Extract the ZIP and upload all files together at the repository root. Keep the filenames unchanged. The app runs on Windows. The sample report opens independently in a browser.

Two optional templates use visible names for phone uploads. To enable GitHub Actions, move windows-checks.yml to .github/workflows/test.yml in GitHub. To activate Git exclusions, rename gitignore.txt to .gitignore or merge its entries into your existing file. Keep private host lists and generated reports out of browser uploads.

## Try it locally

Open SampleReport.html in a browser for a fictional eight-server report. To regenerate the demo and then check only your current machine, open Windows PowerShell in the extracted project directory.

~~~powershell
.\Windows-Patch-Auditor.ps1 -Demo -OpenReport
.\Windows-Patch-Auditor.ps1 -OpenReport
~~~

Review downloaded scripts before running and follow your organization's signing policy. Reports appear in a dated folder under `$HOME/Windows-Patch-Auditor-Reports`. Open Report.html for an offline dashboard or Inventory.csv for the full inventory. Expand a host to see its hotfixes, boot time and any error. Filter by status or search by name, OS or hotfix.

## Check multiple hosts

Use an authorized account with PowerShell remoting and inventory read access. Start with one test server. Hostnames default to Kerberos on existing domain WinRM connections. For IPv4 use an existing WinRM HTTPS listener with a trusted matching certificate and explicit credentials. No listener or trust settings are changed. Localhost always uses the current account.

~~~powershell
.\Windows-Patch-Auditor.ps1 -ComputerName app01.example.test -Verbose
Copy-Item .\servers.example.txt "$HOME\servers.txt"
notepad "$HOME\servers.txt"
.\Windows-Patch-Auditor.ps1 -ServerList "$HOME\servers.txt" -OpenReport -Verbose
.\Windows-Patch-Auditor.ps1 -ComputerName 192.0.2.10 -UseSSL -Credential (Get-Credential)
~~~

Replace the examples with approved hosts. Enter one DNS name or IPv4 per line. Blank lines and lines starting with # are ignored. Collection is sequential. Remote errors appear in the report.

## Verify a list of IDs

~~~powershell
.\Windows-Patch-Auditor.ps1 -RequiredKB KB1234567,KB1234568 -OpenReport
~~~

Replace these illustrative IDs with the expected KBs for one OS group. All supplied IDs apply to every target in a run. Inventory means no IDs were requested. Found requires every ID. Not observed lists unmatched IDs. Unknown indicates an empty hotfix inventory when IDs were requested. Error indicates collection failed.

Get-HotFix reports only a subset of installed updates. The dashboard shows all KBs tied for the latest readable installation date. Undated entries still participate in ID checks. This tool does not determine applicability, supersedence or vulnerability status. Reboot checks cover CBS, Windows Update and pending file renames. Clear means none of these indicators were detected. Boot times are in each target's local time.

## Tests and privacy

Run .\Test-Audit.ps1 in Windows PowerShell. The optional dashboard test uses Node and runs with node dashboard.test.js. Once activated, the GitHub Actions workflow also checks localhost on a hosted Windows runner. Remote WinRM needs separate testing.

Keep live reports, server lists, logs and internal screenshots private. Use synthetic data in issues. See SECURITY.md and CONTRIBUTING.md. MIT licensed.
