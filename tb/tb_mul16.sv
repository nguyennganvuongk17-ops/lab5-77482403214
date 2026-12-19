`timescale 1ns/1ps
// =============================================================
// Testbench Lab 5 cho mul16 - KHUNG. Sinh vien viet cac phan TODO
// theo tung buoc cua tai lieu Lab 5. Chay: make sim TB_TOP=tb_mul16
// =============================================================
module tb_mul16;
    localparam int W    = 16;
    localparam int N    = 300;   // so phep nhan ngau nhien
    localparam int MAXQ = 16;    // so o cua hang doi ket qua mong doi

    logic           clk = 0;
    logic           rst;
    logic           req_valid, req_ready;
    logic [W-1:0]   a, b;
    logic           resp_valid, resp_ready;
    logic [2*W-1:0] p;

    int          errors = 0;
    int          n_gui  = 0;     // so yeu cau da duoc nhan (driver dem)
    int          n_nhan = 0;     // so ket qua da nhan (scoreboard dem)
    int unsigned r;

    mul16 #(.W(W)) dut (
        .clk(clk), .rst(rst),
        .req_valid(req_valid), .req_ready(req_ready), .a(a), .b(b),
        .resp_valid(resp_valid), .resp_ready(resp_ready), .p(p)
    );

    always #5 clk = ~clk;   // chu ky 10 ns

    // ---------- Driver ----------
    // Dat a, b, req_valid = 1 roi giu nguyen den canh len co req_ready = 1.
    task automatic gui(input logic [W-1:0] x, input logic [W-1:0] y);
        a = x;
b = y;
req_valid = 1'b1;
@(posedge clk);
while (!req_ready) @(posedge clk);
#1;
req_valid = 1'b0;
r = $urandom;
a = r[15:0];
b = r[31:16];
n_gui = n_gui + 1;
    endtask

    task automatic nghi(input int k);
        repeat (k) @(posedge clk);
        if (k > 0) #1;
    endtask

    // ---------- Backpressure ----------
    int unsigned r_bp;
always @(negedge clk) begin
  r_bp = $urandom;
  resp_ready = (r_bp[1:0] != 2'b00); // 3/4 so chu ky san sang
end

    // ---------- Scoreboard, kiem tra giao thuc, do phu ----------
    logic [2*W-1:0] exp_q [0:MAXQ-1];   // hang doi vong: ket qua mong doi
    int             wr = 0, rd = 0;     // vi tri ghi, vi tri doc

    always @(posedge clk) begin
        int cov_bp   = 0; // chu ky backpressure
int cov_zero = 0; // nhan voi 0
int cov_max  = 0; // nhan voi 16'hFFFF
        logic           prev_resp_valid = 1'b0;
logic           prev_resp_ready = 1'b0;
logic [2*W-1:0] prev_p          = '0;
  if (!rst) begin
    if (resp_valid && resp_ready) begin
      if (rd == wr) begin
        errors = errors + 1;
        if (errors <= 10)
          $display("LOI t=%0t: nhan ket qua thua khi hang doi rong", $time);
      end else begin
        if (p !== exp_q[rd % MAXQ]) begin
          errors = errors + 1;
          if (errors <= 10)
            $display("LOI t=%0t: ket qua thu %0d p=0x%h, mong doi 0x%h", $time, rd + 1, p, exp_q[rd % MAXQ]);
        end
        rd = rd + 1;
      end
      n_nhan = n_nhan + 1;
    end

    if (req_valid && req_ready) begin
      exp_q[wr % MAXQ] = {{W{1'b0}}, a} * {{W{1'b0}}, b};
      wr = wr + 1;
    end
  end
  // A1: resp_valid = 1 va resp_ready = 0 o chu ky truoc thi giu nguyen resp_valid va p
if (prev_resp_valid && !prev_resp_ready) begin
  if (!resp_valid) begin
    errors = errors + 1;
    if (errors <= 10)
      $display("LOI A1 t=%0t: resp_valid bi ha khi resp_ready=0", $time);
  end
  if (p !== prev_p) begin
    errors = errors + 1;
    if (errors <= 10)
      $display("LOI A1 t=%0t: p bi doi tu 0x%h sang 0x%h khi resp_ready=0", $time, prev_p, p);
  end
end

// A2: req_ready va resp_valid khong duoc cung bang 1
if (req_ready && resp_valid) begin
  errors = errors + 1;
  if (errors <= 10)
    $display("LOI A2 t=%0t: req_ready va resp_valid cung bang 1", $time);
end

// Cap nhat trang thai cho chu ky sau
prev_resp_valid <= resp_valid;
prev_resp_ready <= resp_ready;
prev_p          <= p;
// Buoc 5: Dem do phu
if (resp_valid && !resp_ready) cov_bp = cov_bp + 1;
if (req_valid && req_ready) begin
  if (a == 16'd0 || b == 16'd0)       cov_zero = cov_zero + 1;
  if (a == 16'hFFFF || b == 16'hFFFF) cov_max  = cov_max + 1;
end
end     
    // TODO (buoc 4): kiem tra giao thuc A1-A4 (trong cung khoi always)
    // TODO (buoc 5): dem do phu (trong cung khoi always)

    // ---------- Chuong trinh chinh ----------
    int t;
    initial begin
        $dumpfile("sim/dump.vcd");
        $dumpvars(0, tb_mul16);
        rst = 1; req_valid = 0; a = '0; b = '0;
        repeat (3) @(posedge clk);
        #1;
        rst = 0;

        gui(16'd13,    16'd11);
        gui(16'd0,     16'd0);
        gui(16'd1,     16'd1);
        gui(16'hFFFF,  16'hFFFF);
        gui(16'h8000,  16'd2);
        gui(16'd3,     16'h8001);
        gui(16'd12345, 16'd0);
        gui(16'd0,     16'hFFFF);
        repeat (N) begin
            r = $urandom;
            if (r[1:0] == 2'b00) nghi(r[3:2]);   // 1/4 so lan nghi 0..3 chu ky
            r = $urandom;
            gui(r[15:0], r[31:16]);
        end

        // cho nhan het ket qua, toi da 2000 chu ky
        t = 0;
        while (n_nhan < n_gui && t < 2000) begin
            @(posedge clk);
            t = t + 1;
        end

        // TODO (buoc 5): in do phu va bao loi neu thieu

        if (n_gui != N + 8) begin
            errors = errors + 1;
            $display("LOI: driver moi gui %0d/%0d yeu cau", n_gui, N + 8);
        end
        if (n_nhan != n_gui) begin
            errors = errors + 1;
            $display("LOI: gui %0d yeu cau, nhan %0d ket qua", n_gui, n_nhan);
        end
        if (errors == 0) $display("PASS: tb_mul16 %0d/%0d phep nhan dung", n_nhan, n_gui);
        else             $display("FAIL: tb_mul16 co %0d loi", errors);
        $finish;
    end

    // Chong treo
    initial begin
        #2000000;
        $display("FAIL: het thoi gian (gui %0d, nhan %0d)", n_gui, n_nhan);
        $finish;
        $display("---- DO PHU (COVERAGE) ----");
$display("Backpressure cycles : %0d", cov_bp);
$display("Zero operand mults  : %0d", cov_zero);
$display("Max operand mults   : %0d", cov_max);

    end
endmodule
