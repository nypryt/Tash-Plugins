
# TASH WEATHER PLUGIN
# Open-Meteo API - No API key required

$ErrorActionPreference = "Stop"

function Get-WeatherDescription([int]$code) {
    switch ($code) {
        0 { "Clear sky" }
        1 { "Mainly clear" }
        2 { "Partly cloudy" }
        3 { "Overcast" }
        45 { "Fog" }
        48 { "Rime fog" }
        51 { "Light drizzle" }
        53 { "Moderate drizzle" }
        55 { "Heavy drizzle" }
        61 { "Light rain" }
        63 { "Moderate rain" }
        65 { "Heavy rain" }
        71 { "Light snow" }
        73 { "Moderate snow" }
        75 { "Heavy snow" }
        80 { "Rain showers" }
        81 { "Moderate rain showers" }
        82 { "Heavy rain showers" }
        95 { "Thunderstorm" }
        96 { "Thunderstorm with hail" }
        99 { "Severe thunderstorm with hail" }
        default { "Unknown conditions" }
    }
}

function Get-WindDirection([double]$degrees) {
    $directions = @(
        "N", "NE", "E", "SE",
        "S", "SW", "W", "NW"
    )

    $index = [math]::Round($degrees / 45) % 8
    return $directions[$index]
}

try {
    # Read Tash plugin context
    $raw = [Console]::In.ReadToEnd()
    $ctx = $raw | ConvertFrom-Json

    # Plugin configuration
    $location = "Mae Sariang"

    if ($ctx.config.location) {
        $location = [string]$ctx.config.location
    }

    # Resolve location
    $encodedLocation = [uri]::EscapeDataString($location)

    $geoUrl = "https://geocoding-api.open-meteo.com/v1/search?name=$encodedLocation&count=1&language=en&format=json"

    $geo = Invoke-RestMethod `
        -Uri $geoUrl `
        -TimeoutSec 12

    if (!$geo.results -or $geo.results.Count -eq 0) {
        throw "Location not found: $location"
    }

    $place = $geo.results[0]

    $lat = $place.latitude
    $lon = $place.longitude

    # Fetch weather
    $weatherUrl = "https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current=temperature_2m,relative_humidity_2m,apparent_temperature,precipitation,weather_code,wind_speed_10m,wind_direction_10m&hourly=temperature_2m,precipitation_probability&forecast_days=1&timezone=auto"

    $weather = Invoke-RestMethod `
        -Uri $weatherUrl `
        -TimeoutSec 12

    $current = $weather.current
    $hourly = $weather.hourly

    # Find the current hour in the forecast
    $hourPrefix = $current.time.Substring(0, 13)
    $hourIndex = 0

    for ($i = 0; $i -lt $hourly.time.Count; $i++) {
        if ($hourly.time[$i].StartsWith($hourPrefix)) {
            $hourIndex = $i
            break
        }
    }

    $rainChance = $hourly.precipitation_probability[$hourIndex]

    # Next 8 hourly temperatures
    $sparkline = @()

    for ($i = $hourIndex; $i -lt [math]::Min($hourIndex + 8, $hourly.temperature_2m.Count); $i++) {
        $sparkline += [double]$hourly.temperature_2m[$i]
    }

    $description = Get-WeatherDescription ([int]$current.weather_code)

    $windDirection = Get-WindDirection ([double]$current.wind_direction_10m)

    $status = "ok"

    if ($rainChance -ge 60 -or $current.weather_code -in @(95, 96, 99)) {
        $status = "warn"
    }

    # Build Tash widgets
    $widgets = @(
        @{
            title = "Weather - $($place.name)"
            value = "$($current.temperature_2m)°C"
            detail = "$description | Feels like $($current.apparent_temperature)°C"
            status = $status
            sparkline = $sparkline
        },
        @{
            title = "Rain Probability"
            value = "$rainChance%"
            detail = "Current hourly precipitation probability"
            status = if ($rainChance -ge 60) { "warn" } else { "ok" }
        },
        @{
            title = "Wind"
            value = "$($current.wind_speed_10m) km/h"
            detail = "Direction: $windDirection ($($current.wind_direction_10m)°)"
            status = "ok"
        },
        @{
            title = "Humidity"
            value = "$($current.relative_humidity_2m)%"
            detail = "Current relative humidity"
            status = "ok"
        }
    )

    # Output ONLY JSON to stdout
    @{
        widgets = $widgets
    } | ConvertTo-Json -Depth 8 -Compress

    exit 0
}
catch {
    [Console]::Error.WriteLine("Weather plugin error: $($_.Exception.Message)")
    exit 1
}
