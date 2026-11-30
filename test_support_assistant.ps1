$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$html = Get-Content (Join-Path $root "support.html") -Raw
$lowerHtml = $html.ToLowerInvariant()

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) {
        throw $Message
    }
}

$disclosures = [regex]::Matches($html, '(?s)<details\b[^>]*>.*?<summary\b[^>]*>(.*?)</summary>(.*?)</details>')
$summaries = @($disclosures | ForEach-Object { $_.Groups[1].Value.ToLowerInvariant() })
Assert-True ($disclosures.Count -eq 5) "Expected five topic disclosures."
foreach ($topic in @("hearing loss", "tinnitus", "hearing tests", "hearing aids", "finding your way around")) {
    Assert-True (@($summaries | Where-Object { $_ -like "*$topic*" }).Count -gt 0) "Missing topic: $topic"
}
foreach ($disclosure in $disclosures) {
    Assert-True (-not [string]::IsNullOrWhiteSpace($disclosure.Groups[2].Value)) "A topic is missing its answer."
}
Assert-True ($lowerHtml -notmatch '<\s*(script|form|input)\b') "The assistant must not add scripts, forms, or input fields."

foreach ($message in @("not medical advice or a diagnosis", "drops suddenly", "severe dizziness", "seek urgent medical advice", "cannot recommend or adjust a device")) {
    Assert-True ($lowerHtml.Contains($message)) "Missing safety message: $message"
}
Assert-True ($lowerHtml -match 'href="tel:111"') "The urgent NHS 111 contact link is missing."

foreach ($link in @(
    'href="faq.html#tests"',
    'href="faq.html#tinnitus"',
    'href="useful-links.html"',
    'href="communication-tips.html"',
    'href="get-in-touch.html"',
    'href="https://www.nhs.uk/conditions/hearing-loss/"',
    'href="https://www.iow.nhs.uk/services-and-departments/audiology"'
)) {
    Assert-True ($lowerHtml.Contains($link)) "Missing curated source or internal route: $link"
}
$faq = Get-Content (Join-Path $root "faq.html") -Raw
Assert-True ($faq -match 'id="tests"') "The hearing tests FAQ destination is missing."
Assert-True ($faq -match 'id="tinnitus"') "The tinnitus FAQ destination is missing."
$sitemap = [xml](Get-Content (Join-Path $root "sitemap.xml") -Raw)
Assert-True (@($sitemap.urlset.url.loc | Where-Object { $_ -like "*/support.html" }).Count -eq 1) "The support page is missing from the sitemap."
Get-ChildItem $root -Filter "*.html" | Where-Object { $_.Name -ne "support.html" } | ForEach-Object {
    $page = Get-Content $_.FullName -Raw
    Assert-True ($page -match 'href="support\.html"') "Support assistant is not in the navigation on $($_.Name)."
}

Assert-True ($lowerHtml -match 'content-security-policy') "The page CSP is missing."
Assert-True ($lowerHtml -match 'aria-labelledby="support-topics-heading"') "The support panel needs an accessible label."
Assert-True ($lowerHtml -match 'href="#main">skip to main content</a>') "The skip link is missing."
Assert-True ($lowerHtml.Contains("does not collect messages or personal information")) "The privacy explanation is missing."

Write-Output "Passed: five accessible topic answers, safety escalation, source/navigation links, and static privacy features."
