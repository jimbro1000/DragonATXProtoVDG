`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 		 Julian Brown
// 
// Create Date:    16:65:19 06/02/2025 
// Design Name: 	 PAL conversion logic
// Module Name:    DragonPalLogic 
// Project Name: 
// Target Devices: ATF1504ASL-44 (via EPM7064S + POF2JED)
// Tool versions: 
// Description: 
//
// Dependencies: 
//
// Revision: 
// Revision 0.01 - File Created
// Revision 1.00 - Tested and amended to operate with prototype hardware
//
// Additional Comments: 
//
// Converts the 262 line / 60 Hz MC6847 frame into a 312 line / 50 Hz frame by
// stopping the VDG clock for two blocks of 25 lines and generating blank lines
// (sync + blanking level) in their place.
//
// All sequential logic runs from the host video clock VClk, which never stops.
// That makes it impossible for the logic to lock itself up: the VDG clock is
// only ever stopped for a counted number of VClk cycles.
//
// Frame structure (VDG lines counted from the HS edges that follow FS):
//
//   FS falls (end of active area)
//     ... PADA_LINE lines of bottom border ...
//     [ 25 padding lines (VDG stopped) ]                      PAL only
//     ... VDG continues: rest of border, vertical retrace ...
//     VSYNC_n low for VS_LEN lines starting at line VS_LINE
//   FS rises (start of vertical blank)
//     ... PADB_LINE lines ...
//     [ 25 padding lines (VDG stopped) ]                      PAL only
//     ... vertical blank, top border, active area ...
//
// PAL frame = 262 + 50 lines = 312 lines of 227.5 VClk cycles = 50.4 Hz
//           (with a 14.31818 MHz host crystal).
//
// The VDG is stopped STOP_POS cycles after its HS falls, i.e. inside its own
// horizontal sync pulse and before the colour burst, so its Y output is frozen
// at sync level and its chroma outputs at the bias level.  While stopped,
// LUMA_CONTROL switches IC3 to PadLuma and PAD_LUMA generates the sync pulses
// of the padding lines (high = sync level, matching the VDG's inverted Y).
//////////////////////////////////////////////////////////////////////////////////
module DragonPalLogic #(
	parameter PAD_LINES     = 25,  // lines inserted per padding block
	parameter PADA_LINE     = 24,  // first padding block: HS count after FS falls
	parameter PADB_LINE     = 1,   // second padding block: HS count after FS rises
	parameter VS_LINE       = 26,  // vertical sync start: HS count after FS falls
	parameter VS_LEN        = 3,   // vertical sync length in lines
	parameter STOP_POS      = 6,   // hpos at which the VDG clock is stopped/restarted
	parameter SYNC_LAT      = 3,   // hpos value on the cycle a VDG HS fall is seen
	parameter HSYNC_W       = 17,  // generated sync width in VClk cycles (4.75 us)
	parameter CLK_HOLD_HIGH = 1    // 1: hold VDG CLK high while stopped, 0: hold low
)(
	input  HSn,             // MC6847 ~HS
	input  FSn,             // MC6847 ~FS
	input  VClk,            // host video clock, 3.579545 MHz
	input  Format,          // JP1: 0 = PAL, 1 = NTSC
	input  E,               // host E clock (unused)
	input  PALClock,        // 4.433619 MHz oscillator (Y2)
	output CLK,             // clock to MC6847
	output HS,              // horizontal sync to host and AD724 HSYNC
	output VSYNC_n,         // vertical sync for AD724 VSYNC (needs board change)
	output CSYNC_n,         // composite sync alternative for AD724 HSYNC (needs board change)
	output PAD_LUMA,        // drives R24: high = sync level during padding
	output LUMA_CONTROL,    // IC3 B: 0 = VDG luma, 1 = PadLuma
	output CHROMA_CONTROL,  // IC3 C: unused (both inputs are phiB)
	output SYNC_CONTROL,    // IC3 A: unused (both inputs are phiA)
	output LINE_PULSE,      // debug: high while padding
	output FrmFormat,       // AD724 STND: 1 = NTSC, 0 = PAL
	output FormatClock      // AD724 FIN via JP2
);

	// ------------------------------------------------------------------
	// Synchronise the VDG outputs into the VClk domain.
	// The VDG's HS/FS delays (up to 740 ns) exceed one VClk period.
	// ------------------------------------------------------------------
	reg [2:0] hs_sr = 3'b111;
	reg [2:0] fs_sr = 3'b111;
	reg       fmt_sr = 1'b0;

	always @(posedge VClk) begin
		hs_sr  <= {hs_sr[1:0], HSn};
		fs_sr  <= {fs_sr[1:0], FSn};
		fmt_sr <= Format;
	end

	wire hs_fall = hs_sr[2] & ~hs_sr[1];
	wire fs_fall = fs_sr[2] & ~fs_sr[1];
	wire fs_rise = ~fs_sr[2] & fs_sr[1];
	wire fs_low  = ~fs_sr[1];

	// ------------------------------------------------------------------
	// State
	// ------------------------------------------------------------------
	reg [7:0] hpos  = 8'd0;   // position in line, VClk cycles from HS fall (saturates at 255)
	reg       half  = 1'b0;   // alternates padding lines between 227 and 228 cycles
	reg       stop  = 1'b0;   // VDG clock stopped / padding in progress
	reg [4:0] pcnt  = 5'd0;   // padding lines completed
	reg [5:0] vline = 6'd0;   // VDG lines since the last FS edge (saturates at 63)
	reg       fmt   = 1'b0;   // latched format, 1 = NTSC
	reg       vs_n  = 1'b1;

	wire pal    = ~fmt;
	wire [7:0] line_end = half ? 8'd227 : 8'd226;
	wire wrap   = stop & (hpos == line_end);

	wire pad_start = ~stop & pal & (hpos == STOP_POS) &
	                 ((fs_low  & (vline == PADA_LINE)) |
	                  (~fs_low & (vline == PADB_LINE)));
	wire pad_end   = stop & (pcnt == PAD_LINES) & (hpos == STOP_POS);

	always @(posedge VClk) begin
		// horizontal position
		if (stop)
			hpos <= wrap ? 8'd0 : hpos + 8'd1;
		else if (hs_fall)
			hpos <= SYNC_LAT[7:0];
		else if (hpos != 8'hFF)
			hpos <= hpos + 8'd1;

		if (wrap)
			half <= ~half;

		// padding line counter
		if (pad_start)
			pcnt <= 5'd0;
		else if (wrap)
			pcnt <= pcnt + 5'd1;

		// VDG clock stop
		if (pad_start)
			stop <= 1'b1;
		else if (pad_end)
			stop <= 1'b0;

		// VDG line counter (no HS or FS edges arrive while stopped)
		if (fs_fall | fs_rise)
			vline <= 6'd0;
		else if (hs_fall && vline != 6'h3F)
			vline <= vline + 6'd1;

		// format changes only take effect at the start of a frame
		if (fs_rise & ~stop)
			fmt <= fmt_sr;

		// vertical sync, registered so it cannot glitch
		vs_n <= ~(fs_low & (vline >= VS_LINE) & (vline < VS_LINE + VS_LEN));
	end

	// ------------------------------------------------------------------
	// VDG clock gating.  The enable only changes while VClk is at the
	// hold level, so CLK never produces a runt pulse.
	// ------------------------------------------------------------------
	generate
		if (CLK_HOLD_HIGH) begin : g_hold_high
			// stop changes on the rising edge, while VClk is high
			assign CLK = VClk | stop;
		end else begin : g_hold_low
			reg stop_n = 1'b0;
			always @(negedge VClk)
				stop_n <= stop;
			assign CLK = VClk & ~stop_n;
		end
	endgenerate

	// ------------------------------------------------------------------
	// Sync and video switching
	// ------------------------------------------------------------------
	wire hs_gen = ~(hpos < HSYNC_W);      // generated HS for padding lines (active low)

	assign HS             = stop ? hs_gen : HSn;
	assign VSYNC_n        = vs_n;
	assign CSYNC_n        = ~(HS ^ vs_n);  // same XNOR as inside the AD724
	assign PAD_LUMA       = stop & ~hs_gen;
	assign LUMA_CONTROL   = stop;
	assign CHROMA_CONTROL = 1'b0;
	assign SYNC_CONTROL   = 1'b0;
	assign LINE_PULSE     = stop;

	// ------------------------------------------------------------------
	// Format outputs.  The AD724 inverts the PAL V phase itself, so no
	// line-by-line phase switching is needed here.
	// ------------------------------------------------------------------
	assign FrmFormat   = fmt;
	assign FormatClock = fmt ? VClk : PALClock;

endmodule