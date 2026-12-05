# OpenPEG Zig Migration

## Status

`zig-rewrite-foundation` is the first incremental migration branch. It retains
the inherited FFmpeg source tree, Git history, notices, and license files while
adding original Zig sources under `zig/`. Nothing in this branch claims ABI,
bitstream, command-line, or feature parity with FFmpeg.

## Upstream relationship

OpenPEG is a GitHub fork of [`FFmpeg/FFmpeg`](https://github.com/FFmpeg/FFmpeg).
The fork relationship and upstream history are intentionally retained for
traceability. The Zig modules are original work, not translated or copied
implementations. Existing FFmpeg files remain subject to their existing
licenses; newly authored Zig files are marked `LGPL-2.1-or-later` so they can
participate in a coherent future library distribution.

## Architectural correspondence

| FFmpeg subsystem | OpenPEG migration module | Initial responsibility |
| --- | --- | --- |
| `libavutil` | `zig/libavutil.zig` | Time bases, packets, frames, and shared media types |
| `libavcodec` | `zig/libavcodec.zig` and `zig/libavcodec/` | Codec descriptors, codec-context contracts, and initial ADTS parsing |
| `libavformat` | `zig/libavformat.zig` and `zig/libavformat/` | Streams and an in-memory ADTS demuxer with packet timestamps |
| `libavfilter` | planned `zig/libavfilter.zig` | Typed frame-graph execution |
| `libavdevice` | planned `zig/libavdevice.zig` | Explicit capture/playback adapters |
| `libswresample` | planned `zig/libswresample.zig` | Audio conversion, mixing, and resampling |
| `libswscale` | planned `zig/libswscale.zig` | Pixel conversion and scaling |
| `fftools` | planned `zig/tools/` | `openpeg`, `openprobe`, and player tooling |

## Build surface

`build.zig` is the migration entry point. Use Zig 0.15.1 for the currently verified build:

```sh
zig build test
```

GitHub Actions runs the Zig tests on an Ubuntu runner. The ADTS parser tests,
libavutil tests, ADTS stream reader tests, and `zig build test` passed in run 47552759002. Local Windows
test execution remains unavailable within the Codex sandbox.

## Next implementation slice

1. Add checked timestamp rescaling and buffer ownership to `libavutil`.
2. Build an ADTS container reader that iterates validated AAC access units.
3. Add a streaming input adapter and an ADTS writer for bounded-memory I/O.
4. Introduce compatibility tests that compare selected observable behavior
   without copying FFmpeg source into the Zig implementation.
