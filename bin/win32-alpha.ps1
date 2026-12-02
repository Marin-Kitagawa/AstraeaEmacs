# Set whole-window opacity for a native Windows frame.
#
# Emacs' `alpha' / `alpha-background' frame parameters are no-ops on w32,
# so Astraea uses the Win32 layered-window API instead.  The handle is the
# frame's `window-id' (a decimal HWND string) and the alpha is 0-255.
#
#   pwsh bin/win32-alpha.ps1 -Hwnd 2033296 -Alpha 235
#
# Prints "ok alpha=<n>" or "error: <message>" and exits non-zero on error.
param(
  [Parameter(Mandatory = $true)][long]$Hwnd,
  [Parameter(Mandatory = $true)][ValidateRange(0, 255)][int]$Alpha
)

$ErrorActionPreference = "Stop"

Add-Type -Namespace Astraea -Name Win32 -MemberDefinition @"
  [DllImport("user32.dll", SetLastError = true)]
  public static extern int GetWindowLong(IntPtr hWnd, int nIndex);
  [DllImport("user32.dll", SetLastError = true)]
  public static extern int SetWindowLong(IntPtr hWnd, int nIndex, int dwNewLong);
  [DllImport("user32.dll", SetLastError = true)]
  public static extern bool SetLayeredWindowAttributes(IntPtr hwnd, uint crKey, byte bAlpha, uint dwFlags);
  [DllImport("user32.dll", SetLastError = true)]
  public static extern bool GetLayeredWindowAttributes(IntPtr hwnd, out uint pcrKey, out byte pbAlpha, out uint pdwFlags);
  [DllImport("user32.dll")]
  public static extern bool IsWindow(IntPtr hwnd);
"@

$GWL_EXSTYLE = -20
$WS_EX_LAYERED = 0x00080000
$LWA_ALPHA = 0x00000002

$h = [IntPtr]$Hwnd
if (-not [Astraea.Win32]::IsWindow($h)) {
  Write-Output "error: not a window handle: $Hwnd"
  exit 2
}

$style = [Astraea.Win32]::GetWindowLong($h, $GWL_EXSTYLE)
[Astraea.Win32]::SetWindowLong($h, $GWL_EXSTYLE, ($style -bor $WS_EX_LAYERED)) | Out-Null

if (-not [Astraea.Win32]::SetLayeredWindowAttributes($h, 0, [byte]$Alpha, $LWA_ALPHA)) {
  Write-Output "error: SetLayeredWindowAttributes failed"
  exit 3
}

$key = 0; $out = 0; $flags = 0
[Astraea.Win32]::GetLayeredWindowAttributes($h, [ref]$key, [ref]$out, [ref]$flags) | Out-Null
Write-Output "ok alpha=$out"
