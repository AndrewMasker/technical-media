"""Finish a rendered animation for the web: copy the video with its index moved to
the front (so a browser can start playing before it has the whole file), and save
its last frame as a PNG poster.

    uv run python scripts/finish-video.py rendered.mp4 out.mp4 out.png

Uses PyAV, which Manim already installs, so the build needs no ffmpeg of its own.
The video is remuxed, not re-encoded: same frames, same quality.
"""

import sys

import av

src, dst, poster = sys.argv[1:4]

with av.open(src) as inp, av.open(dst, "w", options={"movflags": "+faststart"}) as out:
    stream = inp.streams.video[0]
    out_stream = out.add_stream_from_template(stream)
    for packet in inp.demux(stream):
        if packet.dts is None:  # the demuxer's empty end-of-stream packet
            continue
        packet.stream = out_stream
        out.mux(packet)

last = None
with av.open(dst) as container:
    for frame in container.decode(video=0):
        last = frame
if last is None:
    sys.exit(f"{src}: no video frames")
last.to_image().save(poster)
