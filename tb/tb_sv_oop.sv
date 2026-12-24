`timescale 1ns/1ps

interface fifo_if #(parameter DATA_WIDTH = 32) (
    input logic wclk,
    input logic rclk
);
    logic wrst_n;
    logic winc;
    logic [DATA_WIDTH-1:0] wdata;
    logic wfull;
    logic rrst_n;
    logic rinc;
    logic [DATA_WIDTH-1:0] rdata;
    logic rempty;
endinterface

class fifo_tx;
    rand bit winc;
    rand bit rinc;
    rand bit [31:0] wdata;

    logic [31:0] rdata;
    logic wfull;
    logic rempty;

    constraint c_active {
        winc dist {1 := 50, 0 := 50};
		rinc dist {1 := 70, 0 := 30};
    }

    function void display(string tag = "");
        $display("[%0t] %s winc=%0b rinc=%0b wdata=0x%08h", $time, tag, winc, rinc, wdata);
    endfunction
endclass

class fifo_gen;
    mailbox #(fifo_tx) gen2drv;
    int num_tx;

    function new(mailbox #(fifo_tx) mbx, int n = 10000);
        gen2drv = mbx;
        num_tx = n;
    endfunction

    task run();
        repeat (num_tx) begin
            fifo_tx tx = new();
            assert(tx.randomize());
            gen2drv.put(tx);
        end
    endtask
endclass

class fifo_drv;
    virtual fifo_if #(32) vif;
    mailbox #(fifo_tx) gen2drv;

    function new(virtual fifo_if #(32) vif, mailbox #(fifo_tx) mbx);
        this.vif = vif;
        gen2drv = mbx;
    endfunction

    task reset();
        vif.wrst_n <= 1'b0;
        vif.rrst_n <= 1'b0;
        vif.winc <= 1'b0;
        vif.rinc <= 1'b0;
        vif.wdata <= '0;
        repeat (2) @(posedge vif.wclk);
        repeat (2) @(posedge vif.rclk);
        vif.wrst_n <= 1'b1;
        vif.rrst_n <= 1'b1;
        @(posedge vif.wclk);
    endtask

    task run();
        forever begin
            fifo_tx tx;
            gen2drv.get(tx);
            fork
                begin
                    @(negedge vif.wclk);
                    vif.winc <= tx.winc;
                    vif.wdata <= tx.wdata;
                    @(negedge vif.wclk);
                    vif.winc <= 1'b0;
                end
                begin
                    @(negedge vif.rclk);
                    vif.rinc <= tx.rinc;
                    @(negedge vif.rclk);
                    vif.rinc <= 1'b0;
                end
            join
        end
    endtask
endclass

class fifo_mon;
    virtual fifo_if #(32) vif;
    mailbox #(fifo_tx) mon2scb;
    int full_cnt;
    int empty_cnt;

    function new(virtual fifo_if #(32) vif, mailbox #(fifo_tx) mbx);
        this.vif = vif;
        mon2scb = mbx;
        full_cnt = 0;
        empty_cnt = 0;
    endfunction

    task run();
        fork
            forever begin
                @(posedge vif.wclk);
                if (vif.wrst_n && vif.winc) begin
                    if (!vif.wfull) begin
                        fifo_tx tx = new();
                        tx.winc = 1'b1;
                        tx.rinc = 1'b0;
                        tx.wdata = vif.wdata;
                        tx.wfull = vif.wfull;
                        mon2scb.put(tx);
                    end else begin
                        full_cnt++;
                    end
                end
            end
            forever begin
                @(posedge vif.rclk);
                if (vif.rrst_n && vif.rinc) begin
                    if (!vif.rempty) begin
                        fifo_tx tx = new();
                        tx.winc = 1'b0;
                        tx.rinc = 1'b1;
                        tx.rdata = vif.rdata;
                        tx.rempty = vif.rempty;
                        mon2scb.put(tx);
                    end else begin
                        empty_cnt++;
                    end
                end
            end
        join
    endtask
endclass

class fifo_scb;
    mailbox #(fifo_tx) mon2scb;
    bit [31:0] ref_q[$];
    int wr_cnt;
    int pass_cnt;
    int fail_cnt;

    function new(mailbox #(fifo_tx) mbx);
        mon2scb = mbx;
        wr_cnt = 0;
        pass_cnt = 0;
        fail_cnt = 0;
    endfunction

    task run();
        forever begin
            fifo_tx tx;
            bit [31:0] expected;
            mon2scb.get(tx);

            if (tx.winc) begin
                ref_q.push_back(tx.wdata);
                wr_cnt++;
            end

            if (tx.rinc) begin
                if (ref_q.size() == 0) begin
                    fail_cnt++;
                    $error("[%0t] underflow: rdata=0x%08h", $time, tx.rdata);
                end else begin
                    expected = ref_q.pop_front();
                    if (tx.rdata !== expected) begin
                        fail_cnt++;
                        $error("[%0t] mismatch: exp=0x%08h got=0x%08h", $time, expected, tx.rdata);
                    end else begin
                        pass_cnt++;
                    end
                end
            end
        end
    endtask

    function void report(int full_cnt = 0, int empty_cnt = 0);
        $display("writes=%0d reads_passed=%0d failed=%0d remaining=%0d",
                 wr_cnt, pass_cnt, fail_cnt, ref_q.size());
        $display("full_blocked=%0d empty_blocked=%0d", full_cnt, empty_cnt);
        if (fail_cnt == 0 && pass_cnt > 0)
            $display("PASS");
        else
            $display("FAIL");
    endfunction
endclass

class fifo_env;
    virtual fifo_if #(32) vif;
    mailbox #(fifo_tx) gen2drv;
    mailbox #(fifo_tx) mon2scb;
    fifo_gen gen;
    fifo_drv drv;
    fifo_mon mon;
    fifo_scb scb;

    function new(virtual fifo_if #(32) vif, int num_tx = 10000);
        this.vif = vif;
        gen2drv = new();
        mon2scb = new();
        gen = new(gen2drv, num_tx);
        drv = new(vif, gen2drv);
        mon = new(vif, mon2scb);
        scb = new(mon2scb);
    endfunction

    task run();
        drv.reset();
        fork
            drv.run();
            mon.run();
            scb.run();
        join_none

        gen.run();

        while (gen2drv.num() > 0) @(posedge vif.wclk);
        repeat (4) @(posedge vif.wclk);
        repeat (4) @(posedge vif.rclk);
        while (mon2scb.num() > 0) #1;

        scb.report(mon.full_cnt, mon.empty_cnt);
    endtask
endclass

module tb_top;
    localparam WCLK_HALF = 13;
	localparam RCLK_HALF = 5;
    localparam NUM_TX = 10000;

    logic wclk = 0;
    logic rclk = 0;

    always #(WCLK_HALF) wclk = ~wclk;
    always #(RCLK_HALF) rclk = ~rclk;

    fifo_if #(32) vif (
        .wclk(wclk),
        .rclk(rclk)
    );

    async_fifo_top #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(4)
    ) u_dut (
        .wclk(vif.wclk),
        .wrst_n(vif.wrst_n),
        .winc(vif.winc),
        .wdata(vif.wdata),
        .wfull(vif.wfull),
        .rclk(vif.rclk),
        .rrst_n(vif.rrst_n),
        .rinc(vif.rinc),
        .rdata(vif.rdata),
        .rempty(vif.rempty)
    );

    initial begin
        fifo_env env;
        env = new(vif, NUM_TX);
        env.run();
        $finish;
    end
endmodule