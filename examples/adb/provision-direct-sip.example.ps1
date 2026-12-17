# Sanitized Windows PowerShell provisioning example for OpenSIM Gateway
# Provide credentials via environment variables â€” never hard-code secrets in scripts.
param(
    [string]$DeviceSerial = "",
    [string]$SipServer = $env:SIP_SERVER,
    [int]$SipPort = 5061,
    [string]$SipDomain = $env:SIP_DOMAIN,
    [string]$SipUser = $env:SIP_USER,
    [string]$SipPassword = $env:SIP_PASSWORD,
    [string]$SipTarget = "sim-gateway-inbound",
    [string]$AllowedPrefixes = "+1",
    [int]$AudioMethod = 2,             # 0=auto, 1=redirection, 2=direct
    [string]$MicMute = "hardware"      # telecom | hardware | off
)

$ErrorActionPreference = "Stop"
if (-not $SipServer -or -not $SipUser -or -not $SipPassword) {
    throw "Set -SipServer, -SipUser, and -SipPassword (or SIP_SERVER/SIP_USER/SIP_PASSWORD env vars)."
}
if (-not $SipDomain) { $SipDomain = $SipServer }

$adbArgs = @()
if ($DeviceSerial) { $adbArgs += @("-s", $DeviceSerial) }
$receiver = "io.github.sparkcyf.voicesipagent/io.github.sparkcyf.voicesipagent.app.AdbControlReceiver"

& adb @adbArgs shell am broadcast -n $receiver `
    --es op provision `
    --es server $SipServer `
    --ei port $SipPort `
    --es transport tls `
    --es srtp mandatory `
    --ez tls_verify true `
    --es tls_ca system `
    --es domain $SipDomain `
    --es user $SipUser `
    --es password $SipPassword `
    --es target $SipTarget `
    --es prefixes $AllowedPrefixes `
    --ei audio_method $AudioMethod `
    --ez register false `
    --ez hold_sip false `
    --es mic_mute $MicMute

& adb @adbArgs shell am broadcast -n $receiver --es op earpiece-mute --ez on true
& adb @adbArgs shell am broadcast -n $receiver --es op loopback --ez on false
& adb @adbArgs shell am broadcast -n $receiver --es op status
