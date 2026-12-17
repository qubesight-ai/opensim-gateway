package io.github.sparkcyf.voicesipagent.telephony

/** How the physical handset microphone is suppressed during bridged cellular calls. */
enum class MicMuteMode(val id: String) {
    /** Default: keep Telecom InCallService.setMuted(true) active for the whole call. */
    TELECOM("telecom"),

    /**
     * Latch hardware uplink mute (e.g. Unisoc VBC_UL_MUTE) via Telecom setMuted(true) in
     * MODE_IN_CALL, then clear Telecom/HAL mic_mute during a brief MODE_CALL_REDIRECT hold so
     * HALs that zero VOICE_DOWNLINK while mic_mute=1 still deliver downlink audio.
     */
    HARDWARE("hardware"),

    /** Do not call Telecom setMuted(true); rely solely on telephony TX audio injection. */
    OFF("off"),
    ;

    companion object {
        fun of(id: String?): MicMuteMode? = entries.firstOrNull { it.id == id?.trim()?.lowercase() }
    }
}
