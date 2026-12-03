/*
 * Copyright (c) 2026 Barath
 * SPDX-License-Identifier: Apache-2.0
 */
`default_nettype none // verilog has a function to help you. however, it makes it harder to spot bugs

(* blackbox *) (* keep *) module art ();
endmodule

module tt_um_vga_flappy_bird( // beginnning of module
  input wire       clk, // the system clock to regulate everything
  input wire       rst_n, // reset button
  input  wire [7:0] ui_in,    // Dedicated inputs
  output wire [7:0] uo_out,   // Dedicated outputs
  input  wire [7:0] uio_in,   // IOs: Input path
  output wire [7:0] uio_out,  // IOs: Output path
  output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
  input  wire       ena      // always 1 when the design is powered, so you can ignore it




);




  wire [9:0] pixel_x; // a set of 10 wires to tell the monitor which column it is in (2^9 - 1 = 511. a vga screen has 800 columns, so we need 2^10 to represent this)
  wire [9:0] pixel_y; // has 480 + 45 rows = 525, hence 2^10 is necessary here too


  wire [0:0] hsync; // horizontal sync- to tell the monitor that the current row of pixels has finished, and need to go to the next row
  wire [0:0] vsync; // vertical sync- to tell the monitor that the bottom-right of the monitor has been reached, and we need to draw again (at 60Hz, in my code)
  wire [0:0] video_active; // to tell the monitor when hsync is telling you to go to the next line to stop drawing


  wire [1:0] R; // 2 wires to represent red, green, blue
  wire [1:0] G;
  wire [1:0] B;


  wire [0:0] draw_grass; // to declare all wires being used
  wire [0:0] draw_bird;
  wire [0:0] draw_cylinder;
  wire [0:0] tick = (pixel_x == 10'd0) && (pixel_y == 10'd480); // a wire called tick to see when (0, 480) is hit to signal 1 cycle since the system clock is too fast


  reg [0:0] over = 1'b0;
  reg [6:0] dead = 7'b0;


  wire [0:0] hit = draw_bird && (draw_cylinder || draw_grass); // to detect collisions
  wire [0:0] auto = (dead == 7'd90); // to auto-reset


  always @(posedge clk) begin // the section afte the game is over
    if (!rst_n || auto) begin
      over <= 1'b0;
      dead <= 7'd0;
    end else begin
      if (video_active && hit) begin // when the monitor is drawing pixels (video_active is 0) and when draw_bird has interacted with draw_cylinder or draw_grass
      over <= 1'b1;
      end
      if (over &&  tick) begin
        dead <= dead + 7'd1;
      end
    end
  end
  
  reg [0:0] prev = 1'b0; // to store the value of the previous ui_in[0] state as a flip-flop
  reg [9:0] bird_x = 10'd160; //initial position (x-value) of bird when starting out
  reg [9:0] bird_y = 10'd240; // initial position (y value) of the bird when starting out
  localparam [9:0] size = 10'd40; // hard-codes a number called 40 called size etched into the silicon


  wire [9:0] relative_x = pixel_x - bird_x; // assigns the value pixel_x - bird_x to relative_x (how far we are to draw bird's features like eyes and nose)
  wire [9:0] relative_y = pixel_y - bird_y; // to draw the bird's features no matter where the bird is


  wire [0:0] in_bird_box = (pixel_x >= bird_x) && (pixel_x < bird_x + size) && // sees if the current pixel being drawn is greater than bird's initial x, but smaller than bird's initial + its size x
                           (pixel_y >= bird_y) && (pixel_y < bird_y + size); // likewise as above, but for y values
                           /* creates a boolean flag which is true only when a pixel of the bird is being drawn */  
  
  wire [0:0] bird_body = in_bird_box && (relative_x >= 10 && relative_x <= 32) && (relative_y >= 10 && relative_y <= 30);
  wire [0:0] bird_beak = in_bird_box && (relative_x >= 32 && relative_x < size) && (relative_y >= 18 && relative_y <= 24);
  wire [0:0] bird_eye = in_bird_box && (relative_x >= 10'd24 && relative_x <= 10'd27) && (relative_y >= 10'd14 && relative_y <= 10'd17);


  
  assign draw_bird = bird_body || bird_beak; // or gate to signal when bird's body/beak is being drawn


  always @(posedge clk) begin
    if (!rst_n || auto) begin // when boots up/reset button is pressed, rst is 0. so we need not 0 = not rst_n
      bird_x <= 10'd160;
      bird_y <= 10'd240;
      prev <= 1'b0;
    end else if (tick && !over) begin // the normal system clock would be too fast. hence, we havego to the next tick when one frame has finished being drawn
      prev <= ui_in[0];  
      if (ui_in[0] != prev) begin // jump up when button is pressed
        if (bird_y > 10'd50) begin
          bird_y <= bird_y - 10'd25;
        end
      end else begin // fall if button isn't pressed (both can't happen at the same time)
        bird_x <= bird_x + 10'd0; // no lateral movement
        if (bird_y < 10'd390) begin
          bird_y <= bird_y + 10'd1; // gravity


        end
      end
    end
  end




  localparam number_cylinders = 3;
  localparam [9:0] width = 10'd640;
  localparam [9:0] center_distance = 10'd100;


  reg [9:0] pipe_x [0:number_cylinders - 1];
  reg [9:0] gap_y [0:number_cylinders - 1];
  reg [13:0] moved = 14'd0; // to keep track of how much the pipes have moved

  always @(posedge clk) begin // to see how much of the screen has moved to control the easter egg's pipes, stops once 9500px is reached
    if (!rst_n || auto) begin
      moved <= 14'd0;
    end else if (tick && !over && moved < 14'd9500) begin
      moved <= moved + 14'd2;
    end
  end
  
  wire [13:0] name = {4'd0, pixel_x} + moved; // to see how much we've moved. the 4'd0 part is to have concatenation between pixel_x, a 10 bit wire, and moved & name, both of which are 14 bit wires
  reg [0:0] in_pipe = 1'b0;
  reg [8:0] morse_y;
  wire [0:0] morse_done = (moved > 14'd8410);

  always @(*) begin // to draw the pipes as needed
    in_pipe = 1'b0;
    morse_y = 9'd200;

    if (name >= 14'd640 && name < 14'd690) begin
      in_pipe = 1'b1;
      morse_y = 9'd200;
    end else if (name >= 14'd690 && name < 14'd740) begin
      in_pipe = 1'b1;
      morse_y = 9'd200;
    end else if (name >= 14'd1000 && name < 14'd1050) begin
      in_pipe = 1'b1;
      morse_y = 9'd170;
    end else if (name >= 14'd1260 && name < 14'd1310) begin
      in_pipe = 1'b1;
      morse_y = 9'd180;
    end else if (name >= 14'd1520 && name < 14'd1570) begin
      in_pipe = 1'b1;
      morse_y = 9'd190;

    end else if (name >= 14'd2220 && name < 14'd2270) begin
      in_pipe = 1'b1;
      morse_y = 9'd170;
    end else if (name >= 14'd2530 && name < 14'd2580) begin
      in_pipe = 1'b1;
      morse_y = 9'd190;
    end else if (name >= 14'd2580 && name < 14'd2630) begin
      in_pipe = 1'b1;
      morse_y = 9'd190;

    end else if (name >= 14'd3280 && name < 14'd3330) begin
      in_pipe = 1'b1;
      morse_y = 9'd200;
    end else if (name >= 14'd3590 && name < 14'd3640) begin
      in_pipe = 1'b1;
      morse_y = 9'd210;
    end else if (name >= 14'd3640 && name < 14'd3690) begin
      in_pipe = 1'b1;
      morse_y = 9'd210;
    end else if (name >= 14'd3950 && name < 14'd4000) begin
      in_pipe = 1'b1;
      morse_y = 9'd230;

    end else if (name >= 14'd4650 && name < 14'd4700) begin
      in_pipe = 1'b1;
      morse_y = 9'd230;
    end else if (name >= 14'd4960 && name < 14'd5010) begin
      in_pipe = 1'b1;
      morse_y = 9'd220;
    end else if (name >= 14'd5010 && name < 14'd5060) begin
      in_pipe = 1'b1;
      morse_y = 9'd220;

    end else if (name >= 14'd5710 && name < 14'd5760) begin
      in_pipe = 1'b1;
      morse_y = 9'd210;
    end else if (name >= 14'd5760 && name < 14'd5810) begin
      in_pipe = 1'b1;
      morse_y = 9'd210;

    end else if (name >= 14'd6460 && name < 14'd6510) begin
      in_pipe = 1'b1;
      morse_y = 9'd200;
    end else if (name >= 14'd6720 && name < 14'd6770) begin
      in_pipe = 1'b1;
      morse_y = 9'd190;
    end else if (name >= 14'd6980 && name < 14'd7030) begin
      in_pipe = 1'b1;
      morse_y = 9'd200;
    end else if (name >= 14'd7240 && name < 14'd7290) begin
      in_pipe = 1'b1;
      morse_y = 9'd210;
    end
  end


  reg signed [31:0] i; // to loop in cylinder placements
  
  localparam [9:0] pipe_w = 10'd50;
  localparam [9:0] gap_h  = 10'd120;


  wire [0:0] pipe0 = (pixel_x >= pipe_x[0]) && (pixel_x < pipe_x[0] + pipe_w) &&
               ((pixel_y < gap_y[0]) || (pixel_y >= gap_y[0] + gap_h));
               /* a pixel is a pipe when it's in the left edge/right edge and smaller than beginner of pipe but larger than end of it*/
               


  wire [0:0] pipe1 = (pixel_x >= pipe_x[1]) && (pixel_x < pipe_x[1] + pipe_w) &&
               ((pixel_y < gap_y[1]) || (pixel_y >= gap_y[1] + gap_h));


  wire [0:0] draw_morse = (in_pipe && ((pixel_y < {1'b0, morse_y}) || (pixel_y >= {1'b0, morse_y} + gap_h)));
  assign draw_cylinder = morse_done ? (pipe0 || pipe1) : draw_morse; // makes a physical connection between pipe0 and pipe1 to give draw_cylinder


  reg [7:0] random = 8'b0110_1001; // seed for lfsr


  always @(posedge clk) begin // choosing next bit
    if (!rst_n) begin
      random <= 8'b0110_1001;
    end else begin
      random <= {random[6:0], random[7] ^ random[5] ^ random[4] ^ random[3]};
    end
  end


  wire [9:0] delta = {3'd0, random[6:0]}; // adds 3 bits of 0 to make a 10-bit number like gap_y
  wire [0:0] go_up = random[7]; // 


  reg [9:0] last_gap_y = 10'd200;


  always @(posedge clk) begin // displaying the pipes
    if (!rst_n || auto || !morse_done) begin
      pipe_x[0] <= 10'd640;
      gap_y[0] <= 10'd200;


      pipe_x[1] <=  10'd640+10'd250;
      gap_y[1] <= 10'd220;


      pipe_x[2] <= 10'd640 +10'd200;
      gap_y[2] <= 10'd240;


      last_gap_y <= 10'd240;


    end else if (tick && !over) begin
      for (i = 0; i < number_cylinders; i  = i + 1) begin
        if (pipe_x[i] <= 10'd2) begin
          pipe_x[i] <= 10'd700;

          
          if (go_up) begin
            if (last_gap_y > 10'd50 + delta) begin
              gap_y[i]   <= last_gap_y - delta;
              last_gap_y <= last_gap_y - delta;
            end else begin
              gap_y[i]   <= 10'd50;
              last_gap_y <= 10'd50;
            end
          end else begin
            if (last_gap_y + delta < 10'd260) begin
              gap_y[i]   <= last_gap_y + delta;
              last_gap_y <= last_gap_y + delta;
            end else begin
              gap_y[i]   <= 10'd260;
              last_gap_y <= 10'd260;
            end
          end


        end else begin
          pipe_x[i] <= pipe_x[i] - 10'd2;
          end
      end
    end
  end

  assign draw_grass = (pixel_y >= 10'd420); // vga screen coordinate system being wonky


  reg [7:0] city_x = 8'b0;
  reg [0:0] slow  = 1'b0;


  always @(posedge clk) begin // background buildings
    if (!rst_n) begin
      city_x <= 8'b0;
      slow <= 1'b0;
    end else if (tick && !over) begin
      slow <= ~slow;
      if (slow) begin
        city_x <= city_x +8'd1;
      end
    end
  end


  wire [7:0] bldg_x = pixel_x[7:0] + city_x;


  wire [0:0] bldg1 = (bldg_x >= 8'd10  && bldg_x < 8'd55)  && (pixel_y >= 10'd310); 
  wire [0:0] bldg2 = (bldg_x >= 8'd65  && bldg_x < 8'd115) && (pixel_y >= 10'd350); 
  wire [0:0] bldg3 = (bldg_x >= 8'd130 && bldg_x < 8'd170) && (pixel_y >= 10'd290); 
  wire [0:0] bldg4 = (bldg_x >= 8'd185 && bldg_x < 8'd240) && (pixel_y >= 10'd340); 


  wire [0:0] draw_buildings = bldg1 || bldg2 || bldg3 || bldg4;



  wire [9:0] go_x = pixel_x - 10'd110;
  wire [9:0] go_y = pixel_y - 10'd200;


  wire in_go_box = over &&
                    (pixel_x >= 10'd110) && (pixel_x < 10'd530) && (pixel_y >= 10'd200) && (pixel_y < 10'd260);   


  wire [5:0] gx = go_x / 10'd12; 
  wire [2:0] gy = go_y / 10'd12; 


  reg [0:0] draw_gameover;
  always @(*) begin
    draw_gameover = 1'b0;
    if (in_go_box) begin
      case (gy)
        3'd0: draw_gameover = (gx==0||gx==1||gx==2 || gx==5 || gx==8||gx==10 || gx==12||gx==13||gx==14 || gx==19||gx==20||gx==21 || gx==23||gx==25 || gx==27||gx==28||gx==29 || gx==31||gx==32);
        3'd1: draw_gameover = (gx==0 || gx==4||gx==6 || gx==8||gx==9||gx==10 || gx==12 || gx==19||gx==21 || gx==23||gx==25 || gx==27 || gx==31||gx==33);
        3'd2: draw_gameover = (gx==0||gx==2 || gx==4||gx==5||gx==6 || gx==8||gx==10 || gx==12||gx==13 || gx==19||gx==21 || gx==23||gx==25 || gx==27||gx==28 || gx==31||gx==32);
        3'd3: draw_gameover = (gx==0||gx==2 || gx==4||gx==6 || gx==8||gx==10 || gx==12 || gx==19||gx==21 || gx==23||gx==25 || gx==27 || gx==31||gx==33);
        3'd4: draw_gameover = (gx==0||gx==1||gx==2 || gx==4||gx==6 || gx==8||gx==10 || gx==12||gx==13||gx==14 || gx==19||gx==20||gx==21 || gx==24 || gx==27||gx==28||gx==29 || gx==31||gx==33);
        default: draw_gameover = 1'b0;
      endcase
    end
  end

  // assigning colors
  assign R = video_active ? 
               (draw_gameover ? 2'b11 :
                bird_eye      ? 2'b00 : 
                bird_beak     ? 2'b11 : 
                draw_bird     ? 2'b11 : 
                draw_grass    ? 2'b11 :
                draw_cylinder ? 2'b00 :
                draw_buildings ? 2'b10 : 2'b00) : 2'b00;




  assign G = video_active ? 
             (draw_gameover ? 2'b00 :
              bird_eye      ? 2'b00 : 
              bird_beak     ? 2'b10 : 
              draw_bird     ? 2'b11 : 
              draw_grass    ? 2'b11 :
              draw_cylinder ? 2'b10 :
              draw_buildings ? 2'b01 : 2'b00) : 2'b00;


  assign B = video_active ? 
             (draw_gameover ? 2'b00 :
              bird_eye      ? 2'b00 : 
              bird_beak     ? 2'b00 : 
              draw_bird     ? 2'b00 : 
              draw_grass    ? 2'b11 :
              draw_cylinder ? 2'b10 :
              draw_buildings ? 2'b10 : 
                               2'b11) : 2'b00;


  assign uo_out = {hsync, B[0], G[0], R[0], vsync, B[1], G[1], R[1]};



 
  hvsync_generator hvsync_gen( // instantiates horizontal and vertical generator and connects it's ports to the wires used in my program
  .clk(clk),
  .reset(~rst_n),
  .hsync(hsync),
  .vsync(vsync),
  .display_on(video_active),
  .hpos(pixel_x),
  .vpos(pixel_y)
  );
  assign uio_out = 8'd0; // all io pins are input to prevent short circuits
  assign uio_oe  = 8'd0;




  wire _unused_ok = &{1'b0, ena, ui_in[7:1], uio_in, pipe_x[2], gap_y[2], width, center_distance};



  (* keep *) art art_inst();
endmodule
