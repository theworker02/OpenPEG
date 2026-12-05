// SPDX-License-Identifier: LGPL-2.1-or-later
//! OpenPEG's public Zig module.
//!
//! The module names intentionally parallel the roles in FFmpeg's library
//! layout.  These implementations are original Zig code; source-level and ABI
//! compatibility are explicit future work, not an implied property.

pub const avutil = @import("libavutil.zig");
pub const avcodec = @import("libavcodec.zig");
pub const avformat = @import("libavformat.zig");

test {
    _ = @import("libavutil.zig");
    _ = @import("libavcodec/adts.zig");
    _ = @import("libavformat/adts.zig");
}

