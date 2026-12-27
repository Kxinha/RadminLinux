' Copyright (C) 2026 Kxinha. This credit must be kept, see the end of LICENSE.
' SPDX-License-Identifier: GPL-3.0-or-later
'
' starts gui-reader.ps1 with no console window flashing on the VM screen
CreateObject("WScript.Shell").Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File C:\radmin-agent\gui-reader.ps1", 0, False
