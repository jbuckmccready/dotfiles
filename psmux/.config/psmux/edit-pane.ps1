# Invoked from the psmux binding with the original numeric pane ID.
# Feed the snapshot through stdin. Do not put scrollback in a shared file.
param([Parameter(Mandatory,Position=0)][ValidatePattern('^%[0-9]+$')][string]$Pane)
$ErrorActionPreference = 'Stop'
foreach ($tool in 'pwsh.exe','nvim.exe') {
    if (-not (Get-Command $tool -CommandType Application -ErrorAction SilentlyContinue)) {
        & psmux display-message "Missing $tool on the psmux server PATH"
        exit 1
    }
}
# The only dynamic value is a validated %N identifier. Keep the source pane open.
$pipeline = "psmux capture-pane -p -S - -t $Pane | nvim -n -i NONE -"
& psmux split-window -v -t $Pane -- pwsh -NoLogo -NoProfile -Command $pipeline
if ($LASTEXITCODE -ne 0) { throw "Could not open the capture from $Pane." }
