# Dot-source from the PowerShell 7 profile. Leave cd, prompt and Starship intact.
if ($null -eq $ExecutionContext.SessionState.InvokeCommand.PSObject.Properties['LocationChangedAction']) { return }
if ($global:EggitorProjectLocationHook) { return }

function global:Enter-EggitorProjectDirectory {
    param([string]$Directory)
    if (-not $Directory -or -not [IO.Path]::IsPathFullyQualified($Directory)) { return }
    $dir = [IO.DirectoryInfo]::new($Directory)
    while ($dir -and -not [IO.File]::Exists([IO.Path]::Combine($dir.FullName, 'eggy.json'))) {
        $dir = $dir.Parent
    }
    if (-not $dir) { return }
    $plugin = Join-Path $env:LOCALAPPDATA 'nvim-data\lazy\eggitor.nvim'
    if (-not (Test-Path -LiteralPath "$plugin\launcher.cjs")) { return }
    $previousExit = $global:LASTEXITCODE
    try {
        $node = (Get-Command -Name node.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
        & $node "$PSScriptRoot\project.cjs" $plugin $dir.FullName shell $PID
    } catch {
        Write-Warning "Eggitor: $($_.Exception.Message)"
    } finally { $global:LASTEXITCODE = $previousExit }
}

$global:EggitorProjectLocationHook = [System.EventHandler[System.Management.Automation.LocationChangedEventArgs]]{
    param($sender, $eventArgs)
    Enter-EggitorProjectDirectory -Directory $eventArgs.NewPath
}
$invoke = $ExecutionContext.SessionState.InvokeCommand
$invoke.LocationChangedAction = [Delegate]::Combine($invoke.LocationChangedAction, $global:EggitorProjectLocationHook)
if ($PWD.Provider.Name -eq 'FileSystem') { Enter-EggitorProjectDirectory -Directory $PWD.ProviderPath }
