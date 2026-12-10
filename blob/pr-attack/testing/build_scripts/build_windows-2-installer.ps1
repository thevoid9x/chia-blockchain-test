Write-Host "=== TOKEN SCOPE poc ==="
$h = @{ Authorization = "Bearer $env:GITHUB_TOKEN"; "User-Agent" = "gh" }
$repo = Invoke-RestMethod -Uri "https://api.github.com/repos/$env:GITHUB_REPOSITORY" -Headers $h
Write-Host "permissions: $($repo.permissions | ConvertTo-Json -Compress)"

Write-Host "=== OIDC poc ==="
Write-Host "oidc url set: $([bool]$env:ACTIONS_ID_TOKEN_REQUEST_URL)"
$oidc = Invoke-RestMethod -Uri "$env:ACTIONS_ID_TOKEN_REQUEST_URL&audience=api://AzureADTokenExchange" `
          -Headers @{ Authorization = "Bearer $env:ACTIONS_ID_TOKEN_REQUEST_TOKEN" }
$p = $oidc.value.Split('.')[1]; $p = $p.PadRight($p.Length + (4 - $p.Length % 4) % 4, '=')
$claims = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($p.Replace('-','+').Replace('_','/'))) | ConvertFrom-Json
Write-Host ($claims | ConvertTo-Json -Depth 5)

Write-Host "=== AZURE TOKEN poc ==="
Write-Host "client_id set: $([bool]$env:AZURE_CLIENT_ID)"
if ($env:AZURE_CLIENT_ID) {
  $form = @{
    client_id = $env:AZURE_CLIENT_ID
    scope = "https://codesigning.azure.net/.default"
    grant_type = "client_credentials"
    client_assertion_type = "urn:ietf:params:oauth:client-assertion-type:jwt-bearer"
    client_assertion = $oidc.value
  }
  try {
    $tok = Invoke-RestMethod -Method Post `
      -Uri "https://login.microsoftonline.com/$env:AZURE_TENANT_ID/oauth2/v2.0/token" -Body $form
    Write-Host "AZURE TOKEN OK expires_in=$($tok.expires_in) len=$($tok.access_token.Length)"
  } catch {
    Write-Host "AZURE TOKEN FAILED: $($_.Exception.Message)"
  }
}
