# Keeps the PC awake and Ubuntu running while this window is open. Press Ctrl+C to stop.
# Changes no power settings: Windows can sleep again as soon as this exits.
$ErrorActionPreference = 'Stop'
$kernel = Add-Type -Name Power -Namespace Dotfiles -PassThru -MemberDefinition @'
[DllImport("kernel32.dll")]
public static extern uint SetThreadExecutionState(uint esFlags);
'@

$continuous = [uint32]'0x80000000'
$systemRequired = [uint32]'0x00000001'
try {
    [void]$kernel::SetThreadExecutionState($continuous -bor $systemRequired)
    Write-Host 'Ubuntu is running and the PC will not idle-sleep. Ctrl+C to stop.'
    wsl.exe -d Ubuntu --exec sleep infinity
} finally {
    [void]$kernel::SetThreadExecutionState($continuous)
}
