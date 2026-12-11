<#
.SYNOPSIS
	Builds the debug APK and installs it on the NVIDIA Shield over the network with adb.

.DESCRIPTION
	One-time setup on the Shield:
	1. Settings > Device Preferences > About: select "Build" 7 times to unlock Developer options.
	2. Settings > Device Preferences > Developer options: turn on "Network debugging".
	3. Note the IP address under Settings > Device Preferences > About > Status.

	One-time setup on this PC: adb (Android SDK platform-tools) on PATH and JDK 21 at -JavaHome.

	On the first run the Shield asks "Allow network debugging?": tick "Always allow from this computer" and select OK.
	If adb reports "unauthorized" or "failed to authenticate", accept that prompt and run the script again.

	The app installs as "Jellyfin Debug" (org.jellyfin.androidtv.debug), next to the store app, with its own settings and login.

.PARAMETER Device
	The Shield's address with the network debugging port, e.g. 192.168.1.50:5555.

.PARAMETER JavaHome
	The JDK 21 that runs the Gradle build.

.EXAMPLE
	.\build-and-deploy.ps1 -Device 192.168.1.50:5555
#>
param(
	[Parameter(Mandatory)][string]$Device,
	[string]$JavaHome = 'C:\Program Files\Eclipse Adoptium\jdk-21.0.13.9-hotspot'
)

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$env:JAVA_HOME = $JavaHome

function Invoke-Native([scriptblock]$Command) {
	& $Command
	if ($LASTEXITCODE -ne 0) { throw "Command failed with exit code ${LASTEXITCODE}: $Command" }
}

Invoke-Native { .\gradlew.bat assembleDebug }

$apk = Get-ChildItem app\build\outputs\apk\debug\*.apk | Select-Object -First 1
if (-not $apk) { throw 'No debug APK found.' }

Invoke-Native { adb connect $Device }
Invoke-Native { adb -s $Device install -r $apk.FullName }
