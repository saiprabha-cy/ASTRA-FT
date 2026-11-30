module formal_tmr_single_fault;

    localparam integer WIDTH = 32;

    (* anyconst *) logic [2:0] opcode;
    (* anyconst *) logic [WIDTH-1:0] operand_a;
    (* anyconst *) logic [WIDTH-1:0] operand_b;

    (* anyconst *) logic [WIDTH-1:0] injected_fault;

    logic [WIDTH-1:0] replica_a;
    logic [WIDTH-1:0] replica_b;
    logic [WIDTH-1:0] replica_c;
    logic [WIDTH-1:0] voted_output;

    logic mismatch_detected;
    logic lane_a_mismatch;
    logic lane_b_mismatch;
    logic lane_c_mismatch;

    logic [WIDTH-1:0] reference_result;

    function automatic [31:0] reference_operation(
        input logic [2:0] op,
        input logic [31:0] a,
        input logic [31:0] b
    );

        logic [4:0] shift_amount;

        begin
            shift_amount = b[4:0];

            case (op)
                3'b000:
                    reference_operation = a + b;

                3'b001:
                    reference_operation = a ^ b;

                3'b010:
                    reference_operation = a & b;

                3'b011:
                    reference_operation = a | b;

                3'b100:
                    reference_operation =
                        (shift_amount == 0) ?
                        a :
                        ((a << shift_amount) |
                         (a >> (32 - shift_amount)));

                3'b101:
                    reference_operation =
                        (a == b) ? 32'd1 : 32'd0;

                3'b110:
                    reference_operation = a;

                3'b111:
                    reference_operation = b;

                default:
                    reference_operation = 32'd0;
            endcase
        end
    endfunction

    astra_tmr_subsystem #(
        .WIDTH(WIDTH)
    ) dut (
        .opcode(opcode),
        .operand_a(operand_a),
        .operand_b(operand_b),

        .fault_mask_a(injected_fault),
        .fault_mask_b(32'b0),
        .fault_mask_c(32'b0),

        .replica_a(replica_a),
        .replica_b(replica_b),
        .replica_c(replica_c),

        .voted_output(voted_output),
        .mismatch_detected(mismatch_detected),

        .lane_a_mismatch(lane_a_mismatch),
        .lane_b_mismatch(lane_b_mismatch),
        .lane_c_mismatch(lane_c_mismatch)
    );

    always_comb begin
        reference_result =
            reference_operation(opcode, operand_a, operand_b);

        // The two healthy replicas must agree with the reference.
        assert(replica_b == reference_result);
        assert(replica_c == reference_result);

        // The faulty replica may differ.
        // The two healthy replicas must determine the vote.
        assert(voted_output == reference_result);

        // A nonzero injected fault should be observable as disagreement.
        if (injected_fault != 0)
            assert(mismatch_detected == 1'b1);

        // If the injected mask is zero, all replicas agree.
        if (injected_fault == 0) begin
            assert(replica_a == reference_result);
            assert(replica_b == reference_result);
            assert(replica_c == reference_result);
            assert(mismatch_detected == 1'b0);
        end
    end

endmodule