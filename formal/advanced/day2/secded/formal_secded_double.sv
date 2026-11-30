module formal_secded_double;

    (* anyconst *) logic [31:0] data_in;
    (* anyconst *) logic [5:0] fault_bit_a;
    (* anyconst *) logic [5:0] fault_bit_b;

    logic [38:0] encoded_data;
    logic [38:0] corrupted;
    logic [31:0] decoded_data;
    logic [5:0] syndrome;
    logic detected, corrected, uncorrectable;

    secded_encoder_32 encoder (
        .data_in(data_in),
        .encoded_data(encoded_data)
    );

    assign corrupted =
        encoded_data ^
        (39'b1 << fault_bit_a) ^
        (39'b1 << fault_bit_b);

    secded_decoder_32 decoder (
        .encoded_data(corrupted),
        .corrected_data(decoded_data),
        .syndrome(syndrome),
        .error_detected(detected),
        .error_corrected(corrected),
        .uncorrectable_error(uncorrectable)
    );

    always_comb begin
        if ((fault_bit_a < 39) &&
            (fault_bit_b < 39) &&
            (fault_bit_a != fault_bit_b)) begin

            assert(detected == 1);
            assert(corrected == 0);
            assert(uncorrectable == 1);
            assert(syndrome != 0);
        end
    end

endmodule
