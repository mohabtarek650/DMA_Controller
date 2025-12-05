module AHB_Master #(
    parameter DATA_WIDTH = 32, 
    parameter ADDR_WIDTH = 32
)(
    input  logic                     i_clk_ahb,
    input  logic                     i_rstn_ahb,  
    input  logic                     i_valid,      
    input  logic                     i_rd0_wr1,    
    input  logic [ADDR_WIDTH-1:0]    i_addr,       
    input  logic [DATA_WIDTH-1:0]    i_wr_data,    

    output logic [DATA_WIDTH-1:0]    o_rd_data,    
    output logic                     o_rd_valid,   
    output logic                     o_ready,      

    // AHB-Lite Interface
    output logic [ADDR_WIDTH-1:0]    o_haddr,      
    output logic [DATA_WIDTH-1:0]    o_hwdata,     
    output logic                     o_hwrite,     
    output logic [1:0]               o_htrans,     
output logic [1:0]               o_hsize,    

    input  logic [DATA_WIDTH-1:0]    i_hrdata,     
    input  logic                     i_hready,     
    input  logic                     i_hresp       
);

    // FSM States
    typedef enum logic [1:0] {
        IDLE  = 2'b00,
        WRITE = 2'b01,
        READ  = 2'b10
    } state_t;

    state_t state, next_state;

    // Internal registers for latching inputs
    logic                     i_rd0_wr1_reg;
    logic [ADDR_WIDTH-1:0]    i_addr_reg;
    logic [DATA_WIDTH-1:0]    i_wr_data_reg;

    // FSM Sequential Logic
    always_ff @(posedge i_clk_ahb or negedge i_rstn_ahb) begin
        if (!i_rstn_ahb) begin
            state        <= IDLE;
            i_rd0_wr1_reg <= 0;
            i_addr_reg    <= 0;
            i_wr_data_reg <= 0;
        end else begin
            state        <= next_state;
            if (i_valid && i_hready) begin
                i_rd0_wr1_reg <= i_rd0_wr1;
                i_addr_reg    <= i_addr;
                i_wr_data_reg <= i_wr_data;
            end
        end
    end

    // Default Outputs
    always_comb begin
        // Default values
        o_haddr   = i_addr;
        o_hwdata  = i_wr_data_reg;
        o_hwrite  = i_rd0_wr1_reg;
        o_htrans  = 2'b00;  // IDLE
        o_ready   = 1'b1;
        o_rd_valid = 1'b0;
        o_rd_data = 32'b0;
        next_state = state;

        case (state)
            IDLE: begin
                o_ready = 1'b1;
                if (i_valid) begin
                    o_haddr   = i_addr;
                    o_hwrite  = i_rd0_wr1;
                    o_htrans  = 2'b10;  // NONSEQ transaction
                    next_state = i_rd0_wr1 ? WRITE : READ;
                end
            end

            WRITE: begin
                if (i_hready) begin
                    if (i_valid) begin
                        next_state = i_rd0_wr1 ? WRITE : READ;
                    end else begin
                        next_state = IDLE;
                    end
                end else begin
                    o_ready = 1'b0; // Wait for HREADY
                end
            end

            READ: begin
                if (i_hready) begin
                    o_rd_data  = i_hrdata;
                    o_rd_valid = 1'b1;
                    if (i_valid) begin
                        next_state = i_rd0_wr1 ? WRITE : READ;
                    end else begin
                        next_state = IDLE;
                    end
                end else begin
                    o_ready = 1'b0; // Wait for HREADY
                end
            end

            default: next_state = IDLE;
        endcase
    end
endmodule

