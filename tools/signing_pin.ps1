# The APK signing-certificate pin, in one place, so the build step and its self-test cannot drift apart.
#
# WHY THIS FILE EXISTS (2026-12-13): the pin used to live only inside build-android.yml, and the branch that used the
# keystore SECRET cleared the expected hash (`$expectedSha = ''`), which skipped the comparison entirely - a secret
# holding a different key would have signed a build and printed no error. The pin now holds whatever the keystore's
# source, and signing with a different key needs an explicit, logged override.
#
# A GUARD NOBODY HAS SEEN FIRE IS NOT A GUARD, so `-SelfTest` runs the same function through all four branches and
# fails the job if any of them behaves wrongly. The build step dot-sources this file and calls Assert-SigningPin.

param(
  [string]$Expected = '',
  [string]$Actual = '',
  [switch]$AllowOverride,
  [switch]$SelfTest
)

function Assert-SigningPin {
  param(
    [string]$Expected,
    [string]$Actual,
    [switch]$AllowOverride
  )
  if ([string]::IsNullOrWhiteSpace($Expected)) {
    throw "signing pin is empty: refusing to accept a build with no known signing certificate"
  }
  if ($Actual -eq $Expected) {
    Write-Host "Signing pin OK: $Actual"
    return
  }
  if ($AllowOverride) {
    Write-Host "!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!"
    Write-Host "SIGNING KEY PIN OVERRIDDEN ON PURPOSE (ALLOW_SIGNING_KEY_OVERRIDE=1)"
    Write-Host "  expected: $Expected"
    Write-Host "  actual  : $Actual"
    Write-Host "  every tester holding an install signed with the expected key will get"
    Write-Host "  'package appears invalid' until they uninstall once."
    Write-Host "!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!"
    return
  }
  throw "Unexpected APK signing certificate: $Actual != $Expected"
}

if ($SelfTest) {
  $good = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
  $bad  = 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb'
  $failed = 0

  # 1. a matching hash must pass silently
  try { Assert-SigningPin -Expected $good -Actual $good } catch { Write-Host "SELFTEST FAIL 1: match threw: $_"; $failed++ }

  # 2. a different hash must THROW - this is the case the old code could not reach when the secret was set
  $threw = $false
  try { Assert-SigningPin -Expected $good -Actual $bad } catch { $threw = $true }
  if (-not $threw) { Write-Host "SELFTEST FAIL 2: a mismatched hash did NOT throw"; $failed++ }

  # 3. an explicit override must NOT throw, and must say so out loud
  $loud = ''
  try { $loud = (Assert-SigningPin -Expected $good -Actual $bad -AllowOverride *>&1 | Out-String) }
  catch { Write-Host "SELFTEST FAIL 3: the override threw: $_"; $failed++ }
  if ($loud -notmatch 'OVERRIDDEN ON PURPOSE') { Write-Host "SELFTEST FAIL 3b: the override was not loud"; $failed++ }

  # 4. an empty pin must THROW, never skip the comparison
  $threw2 = $false
  try { Assert-SigningPin -Expected '' -Actual $bad } catch { $threw2 = $true }
  if (-not $threw2) { Write-Host "SELFTEST FAIL 4: an empty pin did NOT throw"; $failed++ }

  if ($failed -gt 0) {
    Write-Error "signing pin self-test: $failed failure(s)"
    exit 1
  }
  Write-Host "Signing pin self-test: 4/4 OK (match quiet, mismatch throws, override loud, empty pin throws)"
  exit 0
}
