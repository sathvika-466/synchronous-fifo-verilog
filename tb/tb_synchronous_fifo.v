`timescale 1ns/1ps

module tb_synchronous_fifo;

    parameter DATA_WIDTH = 8;
    parameter DEPTH = 8;
    parameter ADDR_WIDTH = $clog2(DEPTH);

    reg clk = 0;
    reg rst;
    reg wr_en;
    reg rd_en;
    reg [DATA_WIDTH-1:0] din;
    wire [DATA_WIDTH-1:0] dout;
    wire full;
    wire empty;
    wire [ADDR_WIDTH:0] count;

    integer errors = 0;
    integer i;

    synchronous_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) dut (
        .clk(clk),
        .rst(rst),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .din(din),
        .dout(dout),
        .full(full),
        .empty(empty),
        .count(count)
    );

    always #5 clk = ~clk;

    task check;
        input condition;
        input [8*100-1:0] message;
        begin
            if (!condition) begin
                $display("FAIL: %0s at time %0t", message, $time);
                errors = errors + 1;
            end else begin
                $display("PASS: %0s", message);
            end
        end
    endtask

    task write_item;
        input [DATA_WIDTH-1:0] value;
        begin
            @(negedge clk);
            wr_en = 1;
            rd_en = 0;
            din = value;
            @(posedge clk);
            #1;
        end
    endtask

    task read_item;
        input [DATA_WIDTH-1:0] expected;
        begin
            @(negedge clk);
            wr_en = 0;
            rd_en = 1;
            @(posedge clk);
            #1;
            check(dout === expected, "Read data matches expected FIFO order");
        end
    endtask

    initial begin
        $dumpfile("fifo_waveform.vcd");
        $dumpvars(0, tb_synchronous_fifo);

        rst = 1;
        wr_en = 0;
        rd_en = 0;
        din = 0;
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 0;
        #1;

        check(empty && !full && count == 0, "Reset produces an empty FIFO");

        
        for (i = 0; i < DEPTH; i = i + 1)
            write_item(i + 8'h20);
        check(full && count == DEPTH, "FIFO asserts Full after DEPTH writes");

        
        @(negedge clk);
        wr_en = 1;
        rd_en = 0;
        din = 8'hEE;
        @(posedge clk);
        #1;
        check(full && count == DEPTH, "Overflow write is blocked");

        
        for (i = 0; i < DEPTH; i = i + 1)
            read_item(i + 8'h20);
        check(empty && count == 0, "FIFO asserts Empty after DEPTH reads");

        
        @(negedge clk);
        wr_en = 0;
        rd_en = 1;
        @(posedge clk);
        #1;
        check(empty && count == 0, "Underflow read is blocked");

        
        for (i = 0; i < (2*DEPTH + 3); i = i + 1) begin
            write_item(i[DATA_WIDTH-1:0]);
            read_item(i[DATA_WIDTH-1:0]);
        end
        check(empty && count == 0, "Repeated operations preserve pointer wraparound");

      
        write_item(8'hA5);
        @(negedge clk);
        wr_en = 1;
        rd_en = 1;
        din = 8'h5A;
        @(posedge clk);
        #1;
        check(count == 1 && !empty, "Simultaneous read/write keeps occupancy constant");
        read_item(8'h5A);
        check(empty, "Final read empties FIFO");

        @(negedge clk);
        wr_en = 0;
        rd_en = 0;
        if (errors == 0)
            $display("\nALL TESTS PASSED");
        else
            $display("\nTESTBENCH FAILED: %0d error(s)", errors);
        $finish;
    end

endmodule
