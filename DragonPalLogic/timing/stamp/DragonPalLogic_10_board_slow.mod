/*
 Copyright (C) 1991-2013 Altera Corporation
 Your use of Altera Corporation's design tools, logic functions 
 and other software and tools, and its AMPP partner logic 
 functions, and any output files from any of the foregoing 
 (including device programming or simulation files), and any 
 associated documentation or information are expressly subject 
 to the terms and conditions of the Altera Program License 
 Subscription Agreement, Altera MegaCore Function License 
 Agreement, or other applicable license agreement, including, 
 without limitation, that your use is for the sole purpose of 
 programming logic devices manufactured by Altera and sold by 
 Altera or its authorized distributors.  Please refer to the 
 applicable agreement for further details.
*/
MODEL
/*MODEL HEADER*/
/*
 This file contains Slow Corner delays for the design using part EPM7064STC44-10
 with speed grade 10, core voltage Auto, and temperature 2147483647 Celsius

*/
MODEL_VERSION "1.0";
DESIGN "DragonPalLogic";
DATE "12/21/2026 13:36:33";
PROGRAM "Quartus II 64-Bit";



INPUT Format;
INPUT VClk;
INPUT FSn;
INPUT HSn;
INPUT PALClock;
OUTPUT CHROMA_CONTROL;
OUTPUT SYNC_CONTROL;
OUTPUT FrmFormat;
OUTPUT FormatClock;
OUTPUT VSYNC_n;
OUTPUT LUMA_CONTROL;
OUTPUT CLK;
OUTPUT PAD_LUMA;
OUTPUT LINE_PULSE;
OUTPUT HS;
OUTPUT CSYNC_n;

/*Arc definitions start here*/
pos_FSn__VClk__setup:		SETUP (POSEDGE) FSn VClk ;
pos_Format__VClk__setup:		SETUP (POSEDGE) Format VClk ;
pos_HSn__VClk__setup:		SETUP (POSEDGE) HSn VClk ;
pos_FSn__VClk__hold:		HOLD (POSEDGE) FSn VClk ;
pos_Format__VClk__hold:		HOLD (POSEDGE) Format VClk ;
pos_HSn__VClk__hold:		HOLD (POSEDGE) HSn VClk ;
pos_VClk__CLK__delay:		DELAY (POSEDGE) VClk CLK ;
pos_VClk__CLK__delay:		DELAY (POSEDGE) VClk CLK ;
pos_VClk__CSYNC_n__delay:		DELAY (POSEDGE) VClk CSYNC_n ;
pos_VClk__FormatClock__delay:		DELAY (POSEDGE) VClk FormatClock ;
pos_VClk__FormatClock__delay:		DELAY (POSEDGE) VClk FormatClock ;
pos_VClk__FrmFormat__delay:		DELAY (POSEDGE) VClk FrmFormat ;
pos_VClk__HS__delay:		DELAY (POSEDGE) VClk HS ;
pos_VClk__LINE_PULSE__delay:		DELAY (POSEDGE) VClk LINE_PULSE ;
pos_VClk__LUMA_CONTROL__delay:		DELAY (POSEDGE) VClk LUMA_CONTROL ;
pos_VClk__PAD_LUMA__delay:		DELAY (POSEDGE) VClk PAD_LUMA ;
pos_VClk__VSYNC_n__delay:		DELAY (POSEDGE) VClk VSYNC_n ;
_10.000__delay:		DELAY 10.000  ;
_10.000__delay:		DELAY 10.000  ;
___10.000__delay:		DELAY  10.000 ;

ENDMODEL
