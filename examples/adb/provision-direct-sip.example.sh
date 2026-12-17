#!/usr/bin/env bash
# Sanitized provisioning example for OpenSIM Gateway (direct noRegister TLS + SRTP)
# Usage:
#   SIP_SERVER=sip.example.com SIP_USER=user SIP_PASSWORD=secret ./provision-direct-sip.example.sh
set -euo pipefail

ADB_SERIAL="${ADB_SERIAL:-}"
SIP_SERVER="${SIP_SERVER:?Set SIP_SERVER (e.g. sip.example.com)}"
SIP_PORT="${SIP_PORT:-5061}"
SIP_DOMAIN="${SIP_DOMAIN:-$SIP_SERVER}"
SIP_USER="${SIP_USER:?Set SIP_USER}"
SIP_PASSWORD="${SIP_PASSWORD:?Set SIP_PASSWORD}"
SIP_TARGET="${SIP_TARGET:-sim-gateway-inbound}"
ALLOWED_PREFIXES="${ALLOWED_PREFIXES:-+1}"
AUDIO_METHOD="${AUDIO_METHOD:-2}"       # 0=auto, 1=redirection, 2=direct
MIC_MUTE="${MIC_MUTE:-hardware}"        # telecom | hardware | off

ADB=(adb)
if [[ -n "$ADB_SERIAL" ]]; then
  ADB+=( -s "$ADB_SERIAL" )
fi

RECEIVER="io.github.sparkcyf.voicesipagent/io.github.sparkcyf.voicesipagent.app.AdbControlReceiver"

"${ADB[@]}" shell am broadcast -n "$RECEIVER" \
  --es op provision \
  --es server "$SIP_SERVER" \
  --ei port "$SIP_PORT" \
  --es transport tls \
  --es srtp mandatory \
  --ez tls_verify true \
  --es tls_ca system \
  --es domain "$SIP_DOMAIN" \
  --es user "$SIP_USER" \
  --es password "$SIP_PASSWORD" \
  --es target "$SIP_TARGET" \
  --es prefixes "$ALLOWED_PREFIXES" \
  --ei audio_method "$AUDIO_METHOD" \
  --ez register false \
  --ez hold_sip false \
  --es mic_mute "$MIC_MUTE"

"${ADB[@]}" shell am broadcast -n "$RECEIVER" --es op earpiece-mute --ez on true
"${ADB[@]}" shell am broadcast -n "$RECEIVER" --es op loopback --ez on false
"${ADB[@]}" shell am broadcast -n "$RECEIVER" --es op status
