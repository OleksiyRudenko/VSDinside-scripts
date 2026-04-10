# In VSD craft:
# - use the open command 
# - use the select file option
# - select C:/Windows/System32/WindowsPowerShell/v1.0/powershell.exe
# - set argument:
#   -ExecutionPolicy Bypass -File "C:\<path to script>\OpenOrFocusOutlook.ps1"

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Win32 {
  public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")]
  public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);
  [DllImport("user32.dll")]
  public static extern int GetWindowText(IntPtr hWnd, System.Text.StringBuilder text, int count);
  [DllImport("user32.dll")]
  public static extern int GetClassName(IntPtr hWnd, System.Text.StringBuilder text, int count);
  [DllImport("user32.dll")]
  public static extern bool IsWindowVisible(IntPtr hWnd);
  [DllImport("user32.dll")]
  public static extern bool SetForegroundWindow(IntPtr hWnd);
}
"@

function Get-OutlookMainWindow {
  $mainWindow = 0
  $callback = {
    param($hWnd, $lParam)
    # Only consider visible windows
    if (-not [Win32]::IsWindowVisible($hWnd)) { return $true }
    # Get window class name
    $class = New-Object System.Text.StringBuilder 256
    [Win32]::GetClassName($hWnd, $class, 256) | Out-Null
    # Outlook main window class is rctrl_renwnd32
    if ($class.ToString() -eq "rctrl_renwnd32") {
      $script:mainWindow = $hWnd
      return $false # stop enumeration
    }
   return $true
  }
  [Win32]::EnumWindows($callback, [IntPtr]::Zero) | Out-Null
  return $mainWindow
}

# Check if Outlook is running
$process = Get-Process -Name OUTLOOK -ErrorAction SilentlyContinue
if ($process) {
  # Try to find the real main window
  $hwnd = Get-OutlookMainWindow
  if ($hwnd -ne 0) {
    [Win32]::SetForegroundWindow($hwnd) | Out-Null
  }
  else {
    # Fallback: start Outlook if something weird happened
    Start-Process "outlook.exe"
  }
}
else {
  Start-Process "outlook.exe"
}
