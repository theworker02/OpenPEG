// SPDX-License-Identifier: LGPL-2.1-or-later
//! Codec registration contracts for the OpenPEG migration.

const avutil = @import("libavutil.zig");

pub const adts = @import("libavcodec/adts.zig");

pub const Direction = enum { decode, encode };

pub const Codec = struct {
    name: []const u8,
    media_type: avutil.MediaType,
    direction: Direction,
};

/// A deliberately narrow first abstraction.  Concrete codecs will own their
/// parsing and state while accepting and producing the shared packet/frame
/// values defined by `libavutil`.
pub const CodecContext = struct {
    codec: Codec,
    time_base: avutil.TimeBase,
};
