// SPDX-License-Identifier: LGPL-2.1-or-later
//! Container and I/O contracts for the OpenPEG migration.

const avutil = @import("libavutil.zig");

pub const adts = @import("libavformat/adts.zig");

pub const Stream = struct {
    index: u32,
    media_type: avutil.MediaType,
    time_base: avutil.TimeBase,
};

/// Input and output format implementations will provide a manifest of streams
/// and exchange `avutil.Packet` values.  Network protocol support remains an
/// opt-in later phase, so this base module performs no I/O.
pub const FormatContext = struct {
    streams: []const Stream,
};
