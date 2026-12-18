
.pragma library

// ========================================
// CONNECTIVITY UTILITIES
// Pure data transformation and formatting
// ========================================

function sortWifiNetworks(networks) {
    return (networks || []).slice().sort((a, b) => {

        // Connected networks first.
        if (a.connected !== b.connected)
            return a.connected ? -1 : 1

        // Saved networks second.
        if (a.known !== b.known)
            return a.known ? -1 : 1

        // Strongest signal first.
        return b.signalStrength - a.signalStrength
    })
}

function sortBluetoothDevices(devices) {
    return (devices || []).slice().sort((a, b) => {

        // Connected devices first.
        if (a.connected !== b.connected)
            return a.connected ? -1 : 1

        // Paired devices second.
        if (a.paired !== b.paired)
            return a.paired ? -1 : 1

        // Remaining devices alphabetically.
        return String(a.name || "").localeCompare(
            String(b.name || "")
        )
    })
}

// ========================================
// WI-FI SECURITY LABEL
// ========================================

function wifiSecurityLabel(security, types) {

    if (security === types.Open)
        return "Open"

    if (security === types.WpaPsk)
        return "WPA"

    if (security === types.Wpa2Psk)
        return "WPA2"

    if (security === types.Sae)
        return "WPA3"

    if (security === types.WpaEap)
        return "WPA Enterprise"

    if (security === types.Wpa2Eap)
        return "WPA2 Enterprise"

    if (security === types.Wpa3SuiteB192)
        return "WPA3 Enterprise"

    if (security === types.Owe)
        return "Enhanced Open"

    if (
        security === types.StaticWep
        || security === types.DynamicWep
    )
        return "WEP"

    if (security === types.Leap)
        return "LEAP"

    return "Unknown security"
}

// ========================================
// WI-FI FAILURE LABEL
// ========================================

function wifiFailureLabel(reason, reasons) {

    if (reason === reasons.WifiAuthTimeout)
        return "Authentication timed out"

    if (reason === reasons.WifiClientDisconnected)
        return "Device disconnected"

    if (reason === reasons.WifiClientFailed)
        return "Connection failed"

    if (reason === reasons.WifiNetworkLost)
        return "Network lost"

    return "Unable to connect"
}

// ========================================
// WI-FI NETWORK STATUS
// ========================================

function wifiNetworkStatus(
    network,
    states,
    securityTypes,
    failedNetwork,
    failureText
) {
    const security = wifiSecurityLabel(
        network.security,
        securityTypes
    )

    const signal = Math.round(
        Math.max(
            0,
            Math.min(1, network.signalStrength)
        ) * 100
    )

    if (
        failedNetwork === network
        && failureText.length > 0
    ) {
        return `${failureText} · ${security} · ${signal}%`
    }

    if (network.state === states.Connecting)
        return `Connecting · ${security} · ${signal}%`

    if (network.state === states.Disconnecting)
        return `Disconnecting · ${security} · ${signal}%`

    if (network.state === states.Connected)
        return `Connected · ${security} · ${signal}%`

    return network.known
        ? `Saved · ${security} · ${signal}%`
        : `Available · ${security} · ${signal}%`
}
