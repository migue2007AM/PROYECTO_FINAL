-- ============================================================================
-- MÓDULO: Top_entity.vhd (TOP-LEVEL)
-- DESCRIPCIÓN: Entidad de alto nivel que integra el Datapath, Address Path
--              y Control Path instanciando los 7 módulos del microcontrolador.
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;


ENTITY Top_entity IS
	 GENERIC(
			F_CLK_HZ : INTEGER := 50000000;
			F_CPU_HZ : INTEGER := 12
			);

    PORT (
        clk : IN STD_LOGIC;
        rst_n : IN STD_LOGIC;
        
		  sw_modo : IN STD_LOGIC;
		  sw_vent : IN STD_LOGIC;
		  sw_luz : IN STD_LOGIC;
		  out_luz : OUT STD_LOGIC;
		  out_vent : OUT STD_LOGIC;
		  
		  -- Puertos de observación para simulación o LEDs de la Cyclone III
        --debug_pc : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
        --debug_ir : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
        debug_alu_res : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)
        --debug_zero : OUT STD_LOGIC
    );
END Top_entity;

architecture structural OF Top_entity IS
	
	COMPONENT divisor_frecuencia IS
		GENERIC(
				FININ : INTEGER := 50000000;
				FOUT : INTEGER := 1
				);
				
		PORT(
				clk_in : IN STD_LOGIC;
				reset : IN STD_LOGIC;
				
				clk_out : OUT STD_LOGIC
				);
	END COMPONENT;
	
	COMPONENT ProgramCounter IS
	   PORT(     
			  clk : IN STD_LOGIC; -- Reloj del sistema
			  rst_n : IN STD_LOGIC; -- Reset asíncrono (activo bajo)
           pc_inc : IN STD_LOGIC; -- '1' para incrementar (PC + 1)
           pc_load : IN STD_LOGIC; -- '1' para cargar dirección de salto
           data_in : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dirección destino para JUMP
           pc_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) -- Dirección actual hacia la ROM
			  );
	END COMPONENT;
	
	COMPONENT ROM IS
	   PORT(
			  address : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dirección proveniente del PC
           data_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) -- Instrucción leída hacia el IR
			  );
	END COMPONENT;
	
	COMPONENT IR IS
		PORT(
			  clk : IN STD_LOGIC; -- Reloj del sistema
			  rst_n : IN STD_LOGIC; -- Reset asíncrono (activo bajo)
			  load_en : IN STD_LOGIC; -- '1' para capturar data_in
			  data_in : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Entrada desde la ROM
			  data_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) -- Instrucción actual estable
			  );
	END COMPONENT;
	
	COMPONENT ControlUnit IS
		PORT(
				clk : IN STD_LOGIC; -- Reloj del sistema
            rst_n : IN STD_LOGIC; -- Reset asíncrono (activo bajo)
			   opcode : IN STD_LOGIC_VECTOR(3 DOWNTO 0); -- Bits [7:4] del IR
			   zero_flag : IN STD_LOGIC;
			   pc_inc : OUT STD_LOGIC; -- Incrementar PC
			   pc_load : OUT STD_LOGIC; -- Cargar salto en PC
			   ir_load : OUT STD_LOGIC; -- Capturar instrucción en IR
			   reg_we : OUT STD_LOGIC; -- Escribir en Banco de Registros
			   ram_we : OUT STD_LOGIC; -- Escribir en Memoria RAM
			   mux_reg_src : OUT STD_LOGIC; -- '0': ALU_Result, '1': RAM_Out
			   alu_sel : OUT STD_LOGIC_VECTOR(2 DOWNTO 0) -- Operación de la ALU
				);
	END COMPONENT;
	
	COMPONENT BancoRegistros IS
		PORT(
			  clk : IN STD_LOGIC; -- Reloj del sistema
           rst_n : IN STD_LOGIC; -- Reset asíncrono (activo bajo)
			  reg_we : IN STD_LOGIC; -- Habilitación de escritura
           sel_a : IN STD_LOGIC_VECTOR(1 DOWNTO 0); -- Selector Registro A (Fuente/Destino)
           sel_b : IN STD_LOGIC_VECTOR(1 DOWNTO 0); -- Selector Registro B (Fuente)
           data_in : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dato a escribir en Reg_A
           reg_a_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Valor leído de Reg_A
           reg_b_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) -- Valor leído de Reg_B
			  );
	END COMPONENT;
	
	COMPONENT ALU IS
		PORT(
				A : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Operando A (Reg_A)
			   B : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Operando B (Reg_B)
			   ALU_Sel : IN STD_LOGIC_VECTOR(2 DOWNTO 0); -- Selector de operación
			   Result : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Resultado de 8 bits
			   Zero : OUT STD_LOGIC -- '1' si Result es 0x00
				);
   END COMPONENT;
	
	COMPONENT RAM IS
		PORT(
			  clk : IN STD_LOGIC; -- Reloj del sistema
			  ram_we : IN STD_LOGIC; -- Habilitación de escritura (STORE)
			  address : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dirección de memoria
			  data_in : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dato a escribir en RAM
			  data_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) -- Dato leído desde RAM
			  );
	END COMPONENT;
	
	SIGNAL s_rst_div : STD_LOGIC;
	SIGNAL clk_cpu : STD_LOGIC;
	
	-- Control Path
	SIGNAL ctrl_pc_inc : STD_LOGIC;
	SIGNAL ctrl_pc_load : STD_LOGIC;
	SIGNAL ctrl_ir_load : STD_LOGIC;
	SIGNAL ctrl_reg_we : STD_LOGIC;
	SIGNAL ctrl_ram_we : STD_LOGIC;
	SIGNAL ctrl_mux_reg_src : STD_LOGIC;
	SIGNAL ctrl_alu_selec : STD_LOGIC_VECTOR(2 downto 0);
	SIGNAL ctrl_alu_zero : STD_LOGIC;
	
	-- Address Path
	SIGNAL addr_pc_to_rom : STD_LOGIC_VECTOR(7 downto 0);
	SIGNAL addr_cp_to_reg_a : STD_LOGIC_VECTOR(1 downto 0);
	SIGNAL addr_cp_to_reg_b : STD_LOGIC_VECTOR(1 downto 0);
	SIGNAL addr_to_ram_io : STD_LOGIC_VECTOR(7 downto 0);
	
	-- Data Path
	SIGNAL data_rom_to_ir : STD_LOGIC_VECTOR(7 downto 0);
	--SIGNAL data_rom_to_cp : STD_LOGIC_VECTOR(7 downto 0);
	SIGNAL data_ir_word : STD_LOGIC_VECTOR(7 downto 0);
	SIGNAL data_wb_bank : STD_LOGIC_VECTOR(7 downto 0);
	--SIGNAL data_cp_to_pc : STD_LOGIC_VECTOR(7 downto 0);
	--SIGNAL data_mem_to_alu_a : STD_LOGIC_VECTOR(7 downto 0);
	--SIGNAL data_mem_to_alu_b : STD_LOGIC_VECTOR(7 downto 0);
	--SIGNAL data_alu_to_mem : STD_LOGIC_VECTOR(7 downto 0);
	--SIGNAL bus_ir : STD_LOGIC_VECTOR(7 downto 0);
	SIGNAL data_reg_a : STD_LOGIC_VECTOR(7 downto 0);
	SIGNAL data_reg_b : STD_LOGIC_VECTOR(7 downto 0);
	SIGNAL data_alu_res : STD_LOGIC_VECTOR(7 downto 0);
	SIGNAL data_ram_out : STD_LOGIC_VECTOR(7 downto 0);
	SIGNAL data_io_in : STD_LOGIC_VECTOR(7 downto 0);
	--SIGNAL data_wb_to_bank : STD_LOGIC_VECTOR(7 downto 0);
	
	SIGNAL s_ram_we_real : STD_LOGIC;
	SIGNAL reg_actuadores : STD_LOGIC_VECTOR(1 downto 0) := "00";
	
	
BEGIN

	s_rst_div <= NOT rst_n;
	
	U_DIV : divisor_frecuencia
		GENERIC MAP(
			FININ => F_CLK_HZ,
			FOUT => F_CPU_HZ
			)
			
		PORT MAP(
			clk_in => clk,
			reset => s_rst_div,
			clk_out => clk_cpu
			);
			
	addr_cp_to_reg_a <= data_ir_word(3 DOWNTO 2);
   addr_cp_to_reg_b <= data_ir_word(1 DOWNTO 0);
   addr_to_ram_io   <= data_reg_b;
	
	U_PC : ProgramCounter
        PORT MAP (
            clk     => clk_cpu,
            rst_n   => rst_n,
            pc_inc  => ctrl_pc_inc,
            pc_load => ctrl_pc_load,
            data_in => data_reg_b,      -- Dirección de salto (JUMP / JZ)
            pc_out  => addr_pc_to_rom   -- Address Path hacia ROM
        );

    U_ROM : ROM
        PORT MAP (
            address  => addr_pc_to_rom,
            data_out => data_rom_to_ir
        );

    U_IR : IR
        PORT MAP (
            clk      => clk_cpu,
            rst_n    => rst_n,
            load_en  => ctrl_ir_load,
            data_in  => data_rom_to_ir,
            data_out => data_ir_word
        );

    U_CU : ControlUnit
        PORT MAP (
            clk         => clk_cpu,
            rst_n       => rst_n,
            opcode      => data_ir_word(7 DOWNTO 4),
            zero_flag   => ctrl_alu_zero,
            pc_inc      => ctrl_pc_inc,
            pc_load     => ctrl_pc_load,
            ir_load     => ctrl_ir_load,
            reg_we      => ctrl_reg_we,
            ram_we      => ctrl_ram_we,
            mux_reg_src => ctrl_mux_reg_src,
            alu_sel     => ctrl_alu_selec
        );

    U_REGS : BancoRegistros
        PORT MAP (
            clk       => clk_cpu,
            rst_n     => rst_n,
            reg_we    => ctrl_reg_we,
            sel_a     => addr_cp_to_reg_a, -- Address Path hacia Reg_A
            sel_b     => addr_cp_to_reg_b, -- Address Path hacia Reg_B
            data_in   => data_wb_bank,
            reg_a_out => data_reg_a,
            reg_b_out => data_reg_b
        );

    s_ram_we_real <= ctrl_ram_we WHEN addr_to_ram_io /= x"0F" ELSE '0';

    U_RAM : RAM
        PORT MAP (
            clk      => clk_cpu,
            ram_we   => s_ram_we_real,
            address  => addr_to_ram_io,   -- Address Path hacia RAM
            data_in  => data_reg_a,
            data_out => data_ram_out
        );

    -- Multiplexor de lectura en 0x0E (Switches físicos vs Memoria RAM)
    data_io_in <= ("00000" & sw_vent & sw_luz & sw_modo) WHEN addr_to_ram_io = x"0E" ELSE
                  data_ram_out;
	
	PROCESS (clk_cpu, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            reg_actuadores <= "00";
        ELSIF rising_edge(clk_cpu) THEN
            IF ctrl_ram_we = '1' AND addr_to_ram_io = x"0F" THEN
                reg_actuadores <= data_reg_a(2 DOWNTO 1);
            END IF;
        END IF;
    END PROCESS;

    U_ALU : ALU
        PORT MAP (
            A       => data_reg_a,
            B       => data_reg_b,
            ALU_Sel => ctrl_alu_selec,
            Result  => data_alu_res,
            Zero    => ctrl_alu_zero
        );

    data_wb_bank <= data_io_in WHEN ctrl_mux_reg_src = '1' ELSE
                    data_alu_res;

    -- Salidas físicas y depuración
    out_luz       <= reg_actuadores(0);
    out_vent      <= reg_actuadores(1);
    --debug_pc      <= addr_pc_to_rom;
    --debug_ir      <= data_ir_word;
    debug_alu_res <= data_alu_res;
    --debug_zero    <= ctrl_alu_zero;

END structural;
	