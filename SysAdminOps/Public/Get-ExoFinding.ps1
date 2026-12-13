function Get-ExoFinding {
    <#
    .SYNOPSIS
    Audit Exchange Online mailboxes, inbox rules and Microsoft 365 licenses from an export.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Path,
        [datetime]$AsOf = (Get-Date),
        [string[]]$InternalDomains = @('example.com'),
        [int]$InactiveDays = 90
    )
    $d = Read-JsonData $Path
    $isExternal = { param($addr) $dom = ($addr -replace '^(smtp:|SMTP:)', '').Split('@')[-1]; $dom -notin $InternalDomains }

    foreach ($m in $d.mailboxes) {
        if ($m.ForwardingSmtpAddress -and (& $isExternal $m.ForwardingSmtpAddress)) {
            New-Finding EXO EXO-FORWARD-EXTERNAL High $m.UserPrincipalName "Mailbox forwards to $($m.ForwardingSmtpAddress)." 'Remove the forward unless a ticket approves it; check the message trace for what already left.'
        }
        if ($m.RecipientTypeDetails -eq 'SharedMailbox' -and @($m.Licenses).Count -gt 0 -and $m.TotalItemSizeGB -lt 50) {
            New-Finding EXO EXO-SHARED-LICENSED Low $m.UserPrincipalName 'Shared mailbox under 50 GB holds a paid license.' 'Remove the license; shared mailboxes under 50 GB do not need one.'
        }
        if (-not $m.AccountEnabled -and @($m.Licenses).Count -gt 0) {
            New-Finding EXO EXO-DISABLED-LICENSED Medium $m.UserPrincipalName 'Sign-in is blocked but a license is still assigned.' 'Convert to a shared mailbox if the data is needed, then remove the license.'
        }
        if ($m.ProhibitSendQuotaGB -gt 0 -and ($m.TotalItemSizeGB / $m.ProhibitSendQuotaGB) -ge 0.9) {
            New-Finding EXO EXO-QUOTA-NEAR Medium $m.UserPrincipalName ("Mailbox is at {0:P0} of its send quota." -f ($m.TotalItemSizeGB / $m.ProhibitSendQuotaGB)) 'Enable the archive mailbox or ask the owner to clean up.'
        }
        if ($m.RecipientTypeDetails -eq 'UserMailbox' -and @($m.Licenses).Count -gt 0 -and (Get-AgeDays $m.LastLogonTime $AsOf) -gt $InactiveDays) {
            New-Finding EXO EXO-INACTIVE Low $m.UserPrincipalName "No sign-in for $(Get-AgeDays $m.LastLogonTime $AsOf) days and still licensed." 'Confirm with the manager, then reclaim the license.'
        }
    }
    foreach ($r in $d.inboxRules) {
        if ($r.ForwardTo -and (& $isExternal $r.ForwardTo)) {
            New-Finding EXO EXO-RULE-EXTERNAL High $r.Mailbox "Inbox rule '$($r.Name)' forwards to $($r.ForwardTo)." 'Delete the rule and treat the account as possibly compromised: reset the password, revoke sessions.'
        }
    }
    foreach ($s in $d.skus) {
        if ($s.Assigned -gt $s.Purchased) {
            New-Finding EXO EXO-LICENSE-SHORT High $s.SkuPartNumber "$($s.Assigned) assigned, $($s.Purchased) purchased." 'Buy seats or reclaim unused ones before the next billing run.'
        }
        elseif ($s.Purchased -gt 0 -and (($s.Purchased - $s.Assigned) / $s.Purchased) -gt 0.1) {
            New-Finding EXO EXO-LICENSE-SURPLUS Info $s.SkuPartNumber "$($s.Purchased - $s.Assigned) of $($s.Purchased) seats are unused." 'Reduce the seat count at renewal.'
        }
    }
}
