
$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.Net.Http
Add-Type -AssemblyName System.Net.NetworkInformation

$client = [System.Net.Http.HttpClient]::new()
$client.Timeout = [TimeSpan]::FromSeconds(25)

function Get-IPStatus {
    param([string]$Address)

    if (
        [string]::IsNullOrWhiteSpace($Address) -or
        $Address -eq "Unavailable"
    ) {
        return "err"
    }

    return "ok"
}

function Get-PublicAddress {
    param([string]$Url)

    try {
        $uri = [System.Uri]::new($Url)

        $address = $client.GetStringAsync(
            $uri
        ).GetAwaiter().GetResult().Trim()

        if ([string]::IsNullOrWhiteSpace($address)) {
            return "Unavailable"
        }

        return $address
    }
    catch {
        return "Unavailable"
    }
}

function Get-LocalAddresses {
    param(
        [System.Net.Sockets.AddressFamily]$Family
    )

    $addresses = @()

    try {
        foreach ($adapter in [System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()) {

            if ($adapter.OperationalStatus -ne "Up") {
                continue
            }

            if ($adapter.NetworkInterfaceType -eq "Loopback") {
                continue
            }

            $properties = $adapter.GetIPProperties()

            foreach ($entry in $properties.UnicastAddresses) {
                $address = $entry.Address

                if ($address.AddressFamily -ne $Family) {
                    continue
                }

                if ([System.Net.IPAddress]::IsLoopback($address)) {
                    continue
                }

                if ($Family -eq [System.Net.Sockets.AddressFamily]::InterNetwork) {
                    if ($address.ToString().StartsWith("169.254.")) {
                        continue
                    }
                }

                if ($Family -eq [System.Net.Sockets.AddressFamily]::InterNetworkV6) {
                    if ($address.IsIPv6LinkLocal -or $address.IsIPv6Loopback) {
                        continue
                    }
                }

                $addresses += $address.ToString()
            }
        }
    }
    catch {
        return "Unavailable"
    }

    if ($addresses.Count -eq 0) {
        return "Unavailable"
    }

    return ($addresses | Select-Object -Unique) -join ", "
}

function Get-Latency {
    $times = @()

    $uri = [System.Uri]::new(
        "https://www.cloudflare.com/cdn-cgi/trace"
    )

    for ($i = 0; $i -lt 3; $i++) {
        $watch = [System.Diagnostics.Stopwatch]::StartNew()

        $response = $client.GetAsync(
            $uri
        ).GetAwaiter().GetResult()

        $watch.Stop()

        [void]$response.EnsureSuccessStatusCode()

        $times += $watch.Elapsed.TotalMilliseconds
        $response.Dispose()
    }

    return [math]::Round(
        ($times | Measure-Object -Average).Average
    )
}

function Get-Speed {
    param(
        [string]$Url,
        [int]$Bytes,
        [bool]$Upload = $false
    )

    $watch = [System.Diagnostics.Stopwatch]::StartNew()
    $response = $null
    $content = $null

    try {
        if ($Upload) {
            $uri = [System.Uri]::new($Url)

            $data = [byte[]]::new($Bytes)
            $content = [System.Net.Http.ByteArrayContent]::new($data)

            $response = $client.PostAsync(
                $uri,
                $content
            ).GetAwaiter().GetResult()
        }
        else {
            $uri = [System.Uri]::new("$Url`?bytes=$Bytes")

            $response = $client.GetAsync(
                $uri,
                [System.Net.Http.HttpCompletionOption]::ResponseContentRead
            ).GetAwaiter().GetResult()
        }

        [void]$response.EnsureSuccessStatusCode()
    }
    finally {
        if ($null -ne $response) {
            $response.Dispose()
        }

        if ($null -ne $content) {
            $content.Dispose()
        }
    }

    $watch.Stop()

    $seconds = $watch.Elapsed.TotalSeconds

    if ($seconds -le 0) {
        throw "Invalid measurement duration"
    }

    return [math]::Round(
        ($Bytes * 8 / $seconds) / 1000000,
        2
    )
}

try {
    # Internet measurements
    $latency = Get-Latency

    $download = Get-Speed `
        -Url "https://speed.cloudflare.com/__down" `
        -Bytes 5000000

    $upload = Get-Speed `
        -Url "https://speed.cloudflare.com/__up" `
        -Bytes 2000000 `
        -Upload $true

    # Public IP addresses
    $publicIPv4 = Get-PublicAddress `
        -Url "https://api4.ipify.org"

    $publicIPv6 = Get-PublicAddress `
        -Url "https://api6.ipify.org"

    # Local IP addresses
    $localIPv4 = Get-LocalAddresses `
        -Family ([System.Net.Sockets.AddressFamily]::InterNetwork)

    $localIPv6 = Get-LocalAddresses `
        -Family ([System.Net.Sockets.AddressFamily]::InterNetworkV6)

    # Latency status
    $latencyStatus = "ok"

    if ($latency -ge 150) {
        $latencyStatus = "warn"
    }

    # Build widgets
    $widgets = @(
        @{
            title = "Download Speed"
            value = "$download Mbps"
            detail = "Cloudflare speed test"
            status = "ok"
        },
        @{
            title = "Upload Speed"
            value = "$upload Mbps"
            detail = "Cloudflare speed test"
            status = "ok"
        },
        @{
            title = "Network Latency"
            value = "$latency ms"
            detail = "Average of 3 HTTP requests"
            status = $latencyStatus
        },
        @{
            title = "Public IPv4"
            value = $publicIPv4
            detail = "External IPv4 address"
            status = Get-IPStatus $publicIPv4
        },
        @{
            title = "Public IPv6"
            value = $publicIPv6
            detail = "External IPv6 address"
            status = Get-IPStatus $publicIPv6
        },
        @{
            title = "Local IPv4"
            value = $localIPv4
            detail = "Active network interfaces"
            status = Get-IPStatus $localIPv4
        },
        @{
            title = "Local IPv6"
            value = $localIPv6
            detail = "Active network interfaces"
            status = Get-IPStatus $localIPv6
        }
    )

    @{ widgets = $widgets } |
        ConvertTo-Json -Depth 8 -Compress

    exit 0
}
catch {
    [Console]::Error.WriteLine(
        "Network Monitor: $($_.Exception.Message)"
    )

    exit 1
}
finally {
    $client.Dispose()
}
