#!/usr/bin/env pwsh

<#
.SYNOPSIS
    Deploy the current site folder to Netlify automatically.
.DESCRIPTION
    Zips the site files and deploys to Netlify via API using the configured token and site ID.
    Usage: .\deploy.ps1
#>

$ErrorActionPreference = 'Stop'

# Config
$Token = 'nfp_MVcnie6Px9jqgYzzZJYxQJ3bLWUJbgnNb66c'
$SiteId = 'ee42ff92-5916-4a1c-843a-627b58e80646'
$ApiBase = 'https://api.netlify.com/api/v1'

# Project root (same folder as this script)
$ProjectDir = $PSScriptRoot
$FolderName = Split-Path -Leaf $ProjectDir
$ZipPath = Join-Path $env:TEMP "$FolderName-deploy.zip"

# Files to include (all site assets)
$Include = @('index.html', 'Suzana.png', 'logo.png', 'tubos.png', 'Gerline.otf')

Write-Host "Creating deployment zip for $FolderName..." -ForegroundColor Cyan

# Remove old zip if exists
if (Test-Path $ZipPath) { Remove-Item $ZipPath -Force }

# Create zip with only required files
$CompressParams = @{
    Path = $Include | ForEach-Object { Join-Path $ProjectDir $_ } | Where-Object { Test-Path $_ }
    DestinationPath = $ZipPath
    CompressionLevel = 'Optimal'
}
Compress-Archive @CompressParams -Force

Write-Host "Deploying to Netlify (site: $SiteId)..." -ForegroundColor Cyan

$Headers = @{
    'Authorization' = "Bearer $Token"
    'Content-Type'  = 'application/zip'
}

try {
    $Response = Invoke-RestMethod -Uri "$ApiBase/sites/$SiteId/deploys" -Method Post -Headers $Headers -InFile $ZipPath -ContentType 'application/zip'
    Write-Host "Deploy initiated successfully!" -ForegroundColor Green
    Write-Host "Deploy ID : $($Response.id)" -ForegroundColor Gray
    Write-Host "State     : $($Response.state)" -ForegroundColor Gray
    Write-Host "URL       : $($Response.url)" -ForegroundColor Gray
    if ($Response.ssl_url) {
        Write-Host "SSL URL   : $($Response.ssl_url)" -ForegroundColor Gray
    }
} catch {
    Write-Host "Deploy failed!" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    if ($_.Exception.Response) {
        $reader = New-Object System.IO.StreamReader($_.Exception.Response.GetResponseStream())
        $reader.BaseStream.Position = 0
        $reader.DiscardBufferedData()
        $body = $reader.ReadToEnd()
        Write-Host "Response: $body" -ForegroundColor Red
    }
    exit 1
} finally {
    # Cleanup temp zip
    if (Test-Path $ZipPath) { Remove-Item $ZipPath -Force }
}

Write-Host "Done." -ForegroundColor Green
