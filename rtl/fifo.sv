`timescale 1ns/1ps
// Four-entry synchronous FIFO. No bypass on empty.
// A pop frees a full slot for a simultaneous write.
module fifo(input logic clk, rst, push, pop, input logic [7:0] din,
            output logic [7:0] dout, output logic [2:0] level,
            output logic wrote, read_ok);
    logic [7:0] mem [0:3];
    logic [1:0] rd, wr;
    always_comb begin
        read_ok = !rst && pop && level != 0;
        wrote = !rst && push && ((level < 4) || read_ok);
    end
    always_ff @(posedge clk) begin
        if (rst) begin
            rd <= 0;
            wr <= 0;
            dout <= 0;
            level <= 0;
        end else begin
            if (read_ok) begin
                dout <= mem[rd];
                rd <= rd + 1'b1;
            end
            if (wrote) begin
                mem[wr] <= din;
                wr <= wr + 1'b1;
            end
            case ({wrote,read_ok})
                2'b10: level <= level + 1'b1;
                2'b01: level <= level - 1'b1;
                default: level <= level;
            endcase
        end
    end
endmodule
