# Wedding Song Mashup

A PowerShell script that builds one MP3 per slot from a set of songs: it cuts each song to the chosen start and end times, evens out the loudness, and joins the pieces with a crossfade.

Requires `ffmpeg` on your PATH. Put your own audio files in a `songs/` folder, adjust the start and end times at the top of `make_mashup.ps1`, then run the script. Output goes to `output/`.

The audio files are not included in this repository.
