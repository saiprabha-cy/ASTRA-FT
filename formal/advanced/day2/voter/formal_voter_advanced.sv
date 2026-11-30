module formal_voter_advanced;

    (* anyconst *) logic [31:0] a;
    (* anyconst *) logic [31:0] b;
    (* anyconst *) logic [31:0] c;

    logic [31:0] voted_output;
    logic mismatch_detected;

    logic [31:0] reference_majority;
    logic reference_mismatch;

    majority_voter #(
        .WIDTH(32)
    ) dut (
        .replica_a(a),
        .replica_b(b),
        .replica_c(c),
        .voted_output(voted_output),
        .mismatch_detected(mismatch_detected)
    );

    always_comb begin
        reference_majority =
            (a & b) |
            (a & c) |
            (b & c);

        reference_mismatch =
            (a != b) ||
            (a != c) ||
            (b != c);

        // FV-01.1: Exact bitwise majority function.
        assert(voted_output == reference_majority);

        // FV-01.2: Exact mismatch detection.
        assert(mismatch_detected == reference_mismatch);

        // FV-01.3: Agreement of all replicas.
        if ((a == b) && (b == c)) begin
            assert(voted_output == a);
            assert(mismatch_detected == 1'b0);
        end

        // FV-01.4: Every agreeing pair determines the vote.
        if (a == b)
            assert(voted_output == a);

        if (a == c)
            assert(voted_output == a);

        if (b == c)
            assert(voted_output == b);

        // FV-01.5: Any disagreement is flagged.
        if ((a != b) || (a != c) || (b != c))
            assert(mismatch_detected == 1'b1);
    end

endmodule