-- ============================================================================
-- MÓDULO: Top_entity.vhd
-- DESCRIPCIÓN: Integración estructural dividida en:
--              1. Address Path (addr_*): PC->ROM, saltos CU->PC, Reg->RAM.
--              2. Data Path (data_*): ROM->IR->CU, ALU->BancoRegs (inmediato)
--                 y ALU->RAM (almacenamiento en memoria).
--              3. Control Path y demás señales (ctrl_*, reloj, reset y salidas).
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY Top_entity IS
    GENERIC (
        F_CLK_HZ : INTEGER := 50000000; -- Reloj físico de la FPGA (50 MHz)
        F_CPU_HZ : INTEGER := 8         -- Reloj dividido (8 Hz -> 1s=8, 2s=16, 3s=24, 5s=40 ciclos)
    );
    PORT (
        clk      : IN  STD_LOGIC; -- Pin de reloj de 50 MHz
        rst_n    : IN  STD_LOGIC; -- Reset global activo en bajo ('0' = reinicia)
        sw_modo  : IN  STD_LOGIC; -- Interruptor de modo ('0' = Manual, '1' = Automático)
        sw_luz   : IN  STD_LOGIC; -- Interruptor manual de iluminación (LEDs)
        sw_vent  : IN  STD_LOGIC; -- Interruptor manual de ventilación (MOSFET IRFZ44N)
        out_luz  : OUT STD_LOGIC; -- Salida física hacia LEDs
        out_vent : OUT STD_LOGIC  -- Salida física hacia Gate del MOSFET IRFZ44N
    );
END Top_entity;

ARCHITECTURE structural OF Top_entity IS

    COMPONENT divisor_frecuencia IS
        GENERIC (
            FININ : INTEGER := 50000000; 		-- Frecuencia del oscilador de la FPGA (50 MHz)
				FOUT  : INTEGER := 1         		-- Frecuencia deseada para el conteo (1 Hz)
        );
        PORT (
            clk_in  : IN STD_LOGIC;      		-- Entra el reloj rápido de 50 MHz de la FPGA
				reset   : IN STD_LOGIC;      		-- Reset del reloj, si se activa se vuelve a 0 el sistema
				clk_out : OUT STD_LOGIC      		-- Sale la señal dividida de 1 Hz
        );
    END COMPONENT;

    COMPONENT ProgramCounter IS
        PORT (
            clk : IN STD_LOGIC; -- Reloj del sistema
				rst_n : IN STD_LOGIC; -- Reset asíncrono (activo bajo)
				pc_inc : IN STD_LOGIC; -- '1' para incrementar (PC + 1)
				pc_load : IN STD_LOGIC; -- '1' para cargar dirección de salto
				data_in : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dirección destino para JUMP
				pc_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) -- Dirección actual hacia la ROM
        );
    END COMPONENT;

    COMPONENT ROM IS
        PORT (
            address : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dirección proveniente del PC
				data_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) -- Instrucción leída hacia el IR
        );
    END COMPONENT;

    COMPONENT IR IS
        PORT (
            clk : IN STD_LOGIC; -- Reloj del sistema
				rst_n : IN STD_LOGIC; -- Reset asíncrono (activo bajo)
				ir_load : IN STD_LOGIC; -- '1' para capturar data_in
				data_in : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Entrada desde la ROM
				ir_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) -- Instrucción actual estable
        );
    END COMPONENT;

    COMPONENT BancoRegistros IS
        PORT (
            clk : IN STD_LOGIC; -- Reloj del sistema
				rst_n : IN STD_LOGIC; -- Reset asíncrono (activo bajo)
				reg_we : IN STD_LOGIC; -- Habilitación de escritura
				--reg_src : IN STD_LOGIC;
				sel_a : IN STD_LOGIC_VECTOR(1 DOWNTO 0); -- Selector Registro A (Fuente/Destino)
				sel_b : IN STD_LOGIC_VECTOR(1 DOWNTO 0); -- Selector Registro B (Fuente)
				data_in : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dato a escribir en Reg_A
				--reg_sw_out : OUT STD_LOGIC_VECTOR(7 downto 0);
				--reg_alu_out : OUT STD_LOGIC_VECTOR(7 downto 0);
				--reg_addr_out : OUT STD_LOGIC_VECTOR(7 downto 0)
				reg_a_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Valor leído de Reg_A
				reg_b_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) -- Valor leído de Reg_B
        );
    END COMPONENT;

    COMPONENT ControlUnit IS
        PORT (
            clk 		  : IN STD_LOGIC;                     -- Reloj del sistema
				rst_n 		  : IN STD_LOGIC;                     -- Reset asíncrono (activo bajo)
				ir_in 		  : IN STD_LOGIC_VECTOR(7 downto 0);  -- Instruccion desde IR
				reg_sw_in   : IN STD_LOGIC_VECTOR(7 downto 0);  -- Switches desde BancoRegistros
				ram_data_in : IN STD_LOGIC_VECTOR(7 downto 0);  -- Resultado desde la RAM
				--opcode : IN STD_LOGIC_VECTOR(3 DOWNTO 0); -- Bits [7:4] del IR
				--zero_flag : IN STD_LOGIC;
				-- Control hacia PC
				pc_inc      : OUT STD_LOGIC;                    -- '1' = Incrementar PC (avanza instruccion)
				pc_load     : OUT STD_LOGIC;                    -- '1' = Cargar salto en PC
				pc_target   : OUT STD_LOGIC_VECTOR(7 downto 0); -- Direccion donde debe saltar el conteo de PC
				-- Control hacia IR y BancoRegistros
				ir_load     : OUT STD_LOGIC;                    -- Capturar instrucción en IR desde ROM
				reg_we_sw   : OUT STD_LOGIC;                    -- Escribir o muestrea los switches fisicos en Banco de Registros
				-- Bus Dato/Dir hacia la ALU
				cu_dato_alu : OUT STD_LOGIC_VECTOR(7 downto 0); -- Aqui se guarda y se le hace el envio a la ALU de los datos previos del anterior proceso, esto suministrado por la RAM
				alu_sel     : OUT STD_LOGIC_VECTOR(3 downto 0); -- Codigo de 4 bits que elige la operacion de la ALU
				-- Control hacia RAM y salidas
				ram_we      : OUT STD_LOGIC;                    -- Habilitador de escritura en RAM
				--ram_addr    : OUT STD_LOGIC_VECTOR(7 downto 0);
				salidas_en  : OUT STD_LOGIC;                    -- '1' : Actualiz la salida (LED/Vent)
				cu_out_led  : OUT STD_LOGIC;                    -- Valor del LED tomado desde la RAM
				cu_out_vent : OUT STD_LOGIC                     -- Valor del Ventilador tomado desde la RAM
				--mux_reg_src : OUT STD_LOGIC; -- '0': ALU_Result, '1': RAM_Out
        );
    END COMPONENT;

    COMPONENT ALU IS
        PORT (
            dato_in : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dato/dir desde CU [0]: sw_modo | [1]: sw_luz | [2]: sw_vent | [3]: led_previo | [4]: vent_previo 
				--B : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Operando B (Reg_B)
				ALU_Sel : IN STD_LOGIC_VECTOR(3 DOWNTO 0); -- Selector de operación
				res_led : OUT STD_LOGIC; -- Salida del estado del LED despues de las operaciones aritmetologicas
				res_vent : OUT STD_LOGIC; -- Salida del estado del Ventilador despues de las operaciones aritmetologicas
				Zero : OUT STD_LOGIC -- Salida para identificar el modo manual y el automatico
				--Result : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Resultado de 8 bits
				--Zero : OUT STD_LOGIC -- '1' si Result es 0x00
        );
    END COMPONENT;

    COMPONENT RAM IS
        PORT (
            clk      : IN STD_LOGIC; 							-- Reloj del sistema
				ram_we   : IN STD_LOGIC;  							-- Habilitación de escritura (STORE)
				address  : IN STD_LOGIC_VECTOR(7 DOWNTO 0);   -- Dirección de memoria
				data_in  : IN STD_LOGIC_VECTOR(7 DOWNTO 0);   -- Dato a escribir en RAM
				data_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)   -- Dato leído desde RAM
        );
    END COMPONENT;


    -- A. ADDRESS PATH (Buses de direccionamiento hacia memorias y saltos)
    SIGNAL addr_pc_to_rom     : STD_LOGIC_VECTOR(7 DOWNTO 0); -- PC -> ROM.address
    SIGNAL addr_pc_target     : STD_LOGIC_VECTOR(7 DOWNTO 0); -- CU.pc_target -> PC.data_in (saltos)
	 SIGNAL addr_reg_sel_a     : STD_LOGIC_VECTOR(1 downto 0) := "01";
	 SIGNAL addr_reg_sel_b     : STD_LOGIC_VECTOR(1 downto 0) := "00";
    SIGNAL addr_reg_to_ram    : STD_LOGIC_VECTOR(7 DOWNTO 0); -- BancoRegistros -> RAM.address (0x00)

    -- B. DATA PATH (Flujo de instrucciones, datos, resultados y salidas)
    SIGNAL data_rom_to_ir     : STD_LOGIC_VECTOR(7 DOWNTO 0); -- ROM -> IR (instrucción de 8 bits)
    SIGNAL data_ir_to_cu      : STD_LOGIC_VECTOR(7 DOWNTO 0); -- IR -> CU (Control Path)
    SIGNAL data_sw_to_reg     : STD_LOGIC_VECTOR(7 DOWNTO 0); -- Switches físicos -> MUX BancoRegs
    SIGNAL data_reg_to_cu     : STD_LOGIC_VECTOR(7 DOWNTO 0); -- MUX (Switches o ALU) -> BancoRegs
    --SIGNAL data_reg_sw_to_cu  : STD_LOGIC_VECTOR(7 DOWNTO 0); -- BancoRegistros (switches) -> CU
    --SIGNAL data_reg_alu_to_cu : STD_LOGIC_VECTOR(7 DOWNTO 0); -- BancoRegistros (ALU inmediato) -> CU
    SIGNAL data_cu_to_alu     : STD_LOGIC_VECTOR(7 DOWNTO 0); -- CU -> ALU (operandos de entrada)
    SIGNAL data_alu_res_led   : STD_LOGIC;                    -- Resultado LED desde ALU
    SIGNAL data_alu_res_vent  : STD_LOGIC;                    -- Resultado Ventilador desde ALU
    --SIGNAL data_alu_out       : STD_LOGIC_VECTOR(7 DOWNTO 0); -- Bus resultado completo de la ALU
    SIGNAL data_alu_to_ram    : STD_LOGIC_VECTOR(7 DOWNTO 0); -- ALU -> RAM.data_in (Data Path)
    SIGNAL data_ram_to_cu     : STD_LOGIC_VECTOR(7 DOWNTO 0); -- RAM.data_out -> CU
    SIGNAL data_cu_out_led    : STD_LOGIC;                    -- Dato final LED hacia flip-flop salida
    SIGNAL data_cu_out_vent   : STD_LOGIC;                    -- Dato final Vent hacia flip-flop salida

    -- C. CONTROL PATH Y DEMÁS SEÑALES (Reloj, reset, permisos y registros de salida)
    SIGNAL clk_cpu            : STD_LOGIC;                    -- Reloj dividido (8 Hz)
    SIGNAL rst_div            : STD_LOGIC;                    -- Reset activo en alto para divisor
    SIGNAL ctrl_pc_inc        : STD_LOGIC;                    -- Habilita conteo +1 en PC
    SIGNAL ctrl_pc_load       : STD_LOGIC;                    -- Habilita carga paralela de salto en PC
    SIGNAL ctrl_ir_load       : STD_LOGIC;                    -- Habilita captura en IR
    SIGNAL ctrl_reg_we_sw     : STD_LOGIC;                    -- Habilita escritura en BancoRegistros
    SIGNAL ctrl_reg_src       : STD_LOGIC;                    -- '0'=Switches, '1'=ALU inmediato -> BancoRegs
    SIGNAL ctrl_alu_sel       : STD_LOGIC_VECTOR(3 DOWNTO 0); -- Selector de operación en ALU
    SIGNAL ctrl_alu_zero      : STD_LOGIC;                    -- Bandera Zero desde ALU
    SIGNAL ctrl_ram_we        : STD_LOGIC;                    -- Habilitador de escritura en RAM
    SIGNAL ctrl_salidas_en    : STD_LOGIC;                    -- Habilitador de flip-flops de salida
    SIGNAL r_luz              : STD_LOGIC := '0';             -- Registro físico de salida LED
    SIGNAL r_vent             : STD_LOGIC := '0';             -- Registro físico de salida Ventilador

BEGIN
    rst_div         <= NOT rst_n;
    data_sw_to_reg  <= "00000" & sw_vent & sw_luz & sw_modo;  -- 

    -- Resultado empaquetado de la ALU: Bit[2]=vent, Bit[1]=led, Bit[0]=Zero
    --data_alu_out    <= "00000" & data_alu_res_vent & data_alu_res_led & ctrl_alu_zero;

    -- Camino 1 de ALU (Inmediato): entra al Banco de Registros si ctrl_reg_src = '1'
    --data_mux_to_reg <= data_alu_out WHEN ctrl_reg_src = '1' ELSE
    --                   data_sw_to_reg;

    -- Camino 2 de ALU (Memoria): viaja hacia RAM.data_in por el Data Path
    data_alu_to_ram <= "00000" & data_alu_res_vent & data_alu_res_led & ctrl_alu_zero;

    U_DIV : divisor_frecuencia
        GENERIC MAP (
            FININ => F_CLK_HZ, -- CLK de la FPGA
            FOUT => F_CPU_HZ   
        )
        PORT MAP (
            clk_in  => clk, -- Reloj de la FPGA
            reset   => rst_div, -- Reset
            clk_out => clk_cpu -- Salida del divisor
        );

    U_PC : ProgramCounter
        PORT MAP (
            clk     => clk_cpu,            -- Clk del divisor
            rst_n   => rst_n,              -- Reset
            pc_inc  => ctrl_pc_inc,        -- Incremento 
            pc_load => ctrl_pc_load,       -- Control Path: habilita carga paralela de salto en el PC
            data_in => addr_pc_target,     -- Address Path (dirección de salto)
            pc_out  => addr_pc_to_rom      -- Address Path (dirección actual hacia ROM)
        );

    U_ROM : ROM
        PORT MAP (
            address  => addr_pc_to_rom,    -- Entra desde PC por Address Path
            data_out => data_rom_to_ir     -- Sale hacia IR por Data Path
        );

    U_IR : IR
        PORT MAP (
            clk     => clk_cpu,            -- Clk de la salida del divisor
            rst_n   => rst_n,              -- Reset
            ir_load => ctrl_ir_load,       -- Control Path
            data_in => data_rom_to_ir,     -- Entra desde ROM por Data Path
            ir_out  => data_ir_to_cu       -- Sale hacia CU por Data Path
        );

    U_REGS : BancoRegistros
        PORT MAP (
            clk          => clk_cpu,              -- clk de la salida del divisor
            rst_n        => rst_n,                -- reset del sistema
            reg_we       => ctrl_reg_we_sw,       -- Control Path
				sel_a        => addr_reg_sel_a,       -- 
				sel_b        => addr_reg_sel_b,
            --reg_src      => ctrl_reg_src,       -- Control Path ('0'=SW, '1'=ALU)
            data_in      => data_sw_to_reg,    -- Data Path (Switches o ALU inmediato)
            --reg_sw_out   => data_reg_sw_to_cu,  -- Data Path
            --reg_alu_out  => data_reg_alu_to_cu, -- Data Path
            --reg_addr_out => addr_reg_to_ram     -- Address Path (dirección 0x00 hacia RAM)
				reg_a_out    => data_reg_to_cu,       -- 
				reg_b_out    => addr_reg_to_ram
        );

    U_CU : ControlUnit
        PORT MAP (
            clk         => clk_cpu,            -- reloj de salida del divisor
            rst_n       => rst_n,              -- reset
            ir_in       => data_ir_to_cu,      -- Data Path
            reg_sw_in   => data_reg_to_cu,     -- Data Path
            --reg_alu_in  => data_reg_alu_to_cu, -- Data Path
            ram_data_in => data_ram_to_cu,     -- Data Path
            pc_inc      => ctrl_pc_inc,        -- Control Path
            pc_load     => ctrl_pc_load,       -- Control Path
            pc_target   => addr_pc_target,     -- Address Path
            ir_load     => ctrl_ir_load,       -- Control Path
				reg_we_sw   => ctrl_reg_we_sw,     -- Contorl Path
            --reg_we      => ctrl_reg_we,        -- Control Path
            --reg_src     => ctrl_reg_src,       -- Control Path
            cu_dato_alu => data_cu_to_alu,     -- Data Path
            alu_sel     => ctrl_alu_sel,       -- Control Path
            ram_we      => ctrl_ram_we,        -- Control Path
            salidas_en  => ctrl_salidas_en,    -- Control Path
            cu_out_led  => data_cu_out_led,    -- Data Path
            cu_out_vent => data_cu_out_vent    -- Data Path
        );

    U_ALU : ALU
        PORT MAP (
            dato_in  => data_cu_to_alu,        -- Data Path
            alu_sel  => ctrl_alu_sel,          -- Control Path
            res_led  => data_alu_res_led,      -- Data Path
            res_vent => data_alu_res_vent,     -- Data Path
            Zero     => ctrl_alu_zero          -- Control Path
        );

    U_RAM : RAM
        PORT MAP (
            clk      => clk_cpu,               -- Reloj del divisor de frecuencia
            ram_we   => ctrl_ram_we,           -- Control Path
            address  => addr_reg_to_ram,       -- Address Path (casilla donde guardar)
            data_in  => data_alu_to_ram,       -- Data Path (resultado desde ALU)
            data_out => data_ram_to_cu         -- Data Path (lectura hacia CU)
        );

		  
	 -- Registro de salida física: retiene el estado estable hacia los pines externos
    PROCESS (clk_cpu, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            r_luz  <= '0';
            r_vent <= '0';
        ELSIF rising_edge(clk_cpu) THEN
            IF ctrl_salidas_en = '1' THEN
                r_luz  <= data_cu_out_led;
                r_vent <= data_cu_out_vent;
            END IF;
        END IF;
    END PROCESS;

    out_luz  <= r_luz;  -- El resultado que tenga el LED de la ALU vaya directamente a las salidas fisicas
    out_vent <= r_vent; -- El resultado que tenga el Ventilador de la ALU vaya directamente a las salidas fisicas

END structural;