#Requires -Modules ExchangeOnlineManagement, Microsoft.Graph.Users, Microsoft.Graph.Identity.DirectoryManagement
<# Export Exchange Online and license data for Get-ExoFinding. Sign in first with Connect-ExchangeOnline and
   Connect-MgGraph -Scopes User.Read.All,Organization.Read.All. Syntax-checked in CI, not run against a live tenant by the author. #>
param([string]$OutFile = './exo.json')
$users = @{}; Get-MgUser -All -Property UserPrincipalName, AccountEnabled, AssignedLicenses | ForEach-Object { $users[$_.UserPrincipalName] = $_ }
$skus = Get-MgSubscribedSku
$skuName = @{}; $skus | ForEach-Object { $skuName[$_.SkuId] = $_.SkuPartNumber }
$mbx = Get-EXOMailbox -ResultSize Unlimited -Properties ForwardingSmtpAddress, ProhibitSendQuota | ForEach-Object {
    $stat = Get-EXOMailboxStatistics -Identity $_.UserPrincipalName
    $u = $users[$_.UserPrincipalName]
    [pscustomobject]@{ UserPrincipalName = $_.UserPrincipalName; RecipientTypeDetails = "$($_.RecipientTypeDetails)"
        TotalItemSizeGB = [math]::Round($stat.TotalItemSize.Value.ToBytes() / 1GB, 2)
        ProhibitSendQuotaGB = [math]::Round($_.ProhibitSendQuota.Value.ToBytes() / 1GB, 1)
        AccountEnabled = [bool]($u.AccountEnabled); Licenses = @($u.AssignedLicenses | ForEach-Object { $skuName[$_.SkuId] })
        LastLogonTime = $stat.LastLogonTime; ForwardingSmtpAddress = $_.ForwardingSmtpAddress }
}
$rules = Get-EXOMailbox -ResultSize Unlimited | ForEach-Object { $m = $_.UserPrincipalName; Get-InboxRule -Mailbox $m | Where-Object { $_.ForwardTo -or $_.ForwardAsAttachmentTo -or $_.RedirectTo } |
        ForEach-Object { [pscustomobject]@{ Mailbox = $m; Name = $_.Name; ForwardTo = @($_.ForwardTo + $_.ForwardAsAttachmentTo + $_.RedirectTo)[0] } } }
$sk = $skus | ForEach-Object { [pscustomobject]@{ SkuPartNumber = $_.SkuPartNumber; Purchased = $_.PrepaidUnits.Enabled; Assigned = $_.ConsumedUnits } }
[pscustomobject]@{ mailboxes = $mbx; inboxRules = $rules; skus = $sk } | ConvertTo-Json -Depth 5 | Set-Content $OutFile -Encoding utf8
