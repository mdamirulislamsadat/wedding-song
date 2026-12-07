# Builds one MP3 per slot: cuts each song, evens out the loudness, then joins them with a crossfade.
# Times are m:ss. Leave End empty to play to the end of the song.
$fade = 2      # seconds of crossfade between songs
$fadeOut = 1  # seconds of fade-out at the end of each slot

$songs = @{
  1  = @{ Start = '0:25'; End = '1:25' }   # Tenu Leke
  2  = @{ Start = '0:00'; End = '1:37' }   # Main Agar Kahoon (only 1:37 given, assumed from the start)
  3  = @{ Start = '0:24'; End = '1:02' }   # Dreamum Wakeupum
  4  = @{ Start = '0:00'; End = '1:19' }   # Rangilo Maro Dholna (only 1:19 given, assumed from the start)
  5  = @{ Start = '1:50'; End = '2:10' }   # Swag Se Swagat
  6  = @{ Start = '0:00'; End = '' }       # Tum Tum short (whole)
  7  = @{ Start = '0:00'; End = '1:50' }   # Rupbane Nache (only 1:50 given, assumed from the start)
  8  = @{ Start = '0:00'; End = '' }       # Remix Qawwali (full)
  9  = @{ Start = '0:00'; End = '' }       # Chammak Challo (full)
  10 = @{ Start = '0:00'; End = '' }       # Saree Ke Fall Sa (full)
}

$slots = [ordered]@{
  'Slot 1' = 1, 2, 10
  'Slot 2' = 3, 4, 5
  'Slot 3' = 7, 8
  'Slot 4' = 6, 9
}

$out = Join-Path $PSScriptRoot 'output'
New-Item -ItemType Directory -Force $out | Out-Null

foreach ($slot in $slots.Keys) {
  $ids = $slots[$slot]
  $inputs = @(); $filter = @()
  for ($i = 0; $i -lt $ids.Count; $i++) {
    $s = $songs[$ids[$i]]
    $inputs += '-ss', $s.Start
    if ($s.End) { $inputs += '-to', $s.End }
    $src = Join-Path $PSScriptRoot ('songs\{0:D2}.webm' -f $ids[$i])
    $inputs += '-i', $src
    $chain = 'loudnorm=I=-14:TP=-1.5,aresample=44100'
    if ($i -eq $ids.Count - 1) {
      # fade the last song's own end, so the crossfades before it are untouched
      $end = if ($s.End) { [timespan]::ParseExact($s.End, 'm\:ss', $null).TotalSeconds } else { [double](ffprobe -v error -show_entries format=duration -of csv=p=0 $src) }
      $clipLen = $end - [timespan]::ParseExact($s.Start, 'm\:ss', $null).TotalSeconds
      $chain += ",afade=t=out:st=$([math]::Round($clipLen - $fadeOut, 2)):d=$fadeOut"
    }
    $filter += "[${i}:a]$chain[c$i]"
  }
  $prev = 'c0'
  for ($i = 1; $i -lt $ids.Count; $i++) {
    $filter += "[$prev][c$i]acrossfade=d=$fade[x$i]"
    $prev = "x$i"
  }
  $file = Join-Path $out "$slot.mp3"
  ffmpeg -hide_banner -loglevel error -y @inputs -filter_complex ($filter -join ';') -map "[$prev]" -c:a libmp3lame -q:a 2 $file
  if ($LASTEXITCODE) { throw "ffmpeg failed on $slot" }
  $len = [double](ffprobe -v error -show_entries format=duration -of csv=p=0 $file)
  '{0}: {1:m\:ss}' -f $slot, [timespan]::FromSeconds($len)
}
