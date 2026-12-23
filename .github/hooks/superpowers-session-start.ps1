# Injects the local using-superpowers skill at session start, replacing the
# superpowers plugin's bash SessionStart hook.
$skill = Join-Path $PSScriptRoot '..\skills\superpowers\using-superpowers\SKILL.md'
$content = 'Error reading using-superpowers skill'
if (Test-Path -LiteralPath $skill) {
    $content = (Get-Content -LiteralPath $skill -Raw).TrimEnd("`r", "`n")
}

$context = "<EXTREMELY_IMPORTANT>`nYou have superpowers.`n`n" +
    "**Below is the full content of your 'superpowers:using-superpowers' skill - your introduction to using skills. For all other skills, use the 'Skill' tool:**`n`n" +
    "$content`n</EXTREMELY_IMPORTANT>"

@{ additionalContext = $context } | ConvertTo-Json -Compress
exit 0
