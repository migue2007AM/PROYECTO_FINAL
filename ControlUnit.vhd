-- ============================================================================
-- MÓDULO: ControlUnit.vhd
-- DESCRIPCIÓN: Máquina de Estados Finitos (FSM) que implementa el ciclo
--              Fetch -> Decode -> Execute y genera las señales del Control Path.
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;


ENTITY ControlUnit IS
    PORT (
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
END ControlUnit;


ARCHITECTURE behave OF ControlUnit IS
    TYPE state_type IS (
        S_FETCH,
        S_DECODE,
        S_EXEC_ALU,
        S_EXEC_LOAD,
        S_EXEC_STORE,
        S_EXEC_JUMP,
		  S_EXEC_JZ,
        S_EXEC_NOP
    );
    SIGNAL current_state, next_state : state_type;
	 SIGNAL zero_reg :STD_LOGIC;
BEGIN
    -- Registro de estado síncrono
    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            current_state <= S_FETCH;
				zero_reg <= '0';
        ELSIF rising_edge(clk) THEN
            current_state <= next_state;
				IF current_state = S_EXEC_ALU THEN
					zero_reg <= zero_flag;
				END IF;
        END IF;
    END PROCESS;


    -- Lógica combinacional de próximo estado y salidas de control
    PROCESS (current_state, opcode)
    BEGIN
        -- Valores por defecto en cada ciclo para evitar latches
        pc_inc <= '0';
        pc_load <= '0';
        ir_load <= '0';
        reg_we <= '0';
        ram_we <= '0';
        mux_reg_src <= '0';
        alu_sel <= "000";
        next_state <= S_FETCH;


        CASE current_state IS
                -- 1. Búsqueda de instrucción (Fetch)
            WHEN S_FETCH =>
                ir_load <= '1';
                pc_inc <= '1';
                next_state <= S_DECODE;


                -- 2. Decodificación del OpCode (Decode)
            WHEN S_DECODE =>
                CASE opcode IS
                    WHEN "0001" | "0010" | "0011" | "0100" | "0101" =>
                        next_state <= S_EXEC_ALU;
                    WHEN "0110" =>
                        next_state <= S_EXEC_LOAD;
                    WHEN "0111" =>
                        next_state <= S_EXEC_STORE;
                    WHEN "1000" =>
                        next_state <= S_EXEC_JUMP;
						  WHEN "1001" =>
								next_state <= S_EXEC_JZ;
                    WHEN OTHERS =>
                        next_state <= S_EXEC_NOP;
                END CASE;


                -- 3A. Ejecución de operación aritmético-lógica
            WHEN S_EXEC_ALU =>
                reg_we <= '1';
                mux_reg_src <= '0';
                CASE opcode IS
                    WHEN "0001" => alu_sel <= "000"; -- ADD
                    WHEN "0010" => alu_sel <= "001"; -- SUB
                    WHEN "0011" => alu_sel <= "010"; -- AND
                    WHEN "0100" => alu_sel <= "011"; -- OR
                    WHEN "0101" => alu_sel <= "110"; -- INC
                    WHEN OTHERS => alu_sel <= "000";
                END CASE;
                next_state <= S_FETCH;


                -- 3B. Ejecución de lectura desde memoria de datos (LOAD Ra, [Rb])
            WHEN S_EXEC_LOAD =>
                mux_reg_src <= '1';
                reg_we <= '1';
                next_state <= S_FETCH;


                -- 3C. Ejecución de escritura en memoria de datos (STORE Ra, [Rb])
            WHEN S_EXEC_STORE =>
                ram_we <= '1';
                next_state <= S_FETCH;


                -- 3D. Ejecución de salto incondicional (JUMP [Rb])
            WHEN S_EXEC_JUMP =>
                pc_load <= '1';
                next_state <= S_FETCH;

				WHEN S_EXEC_JZ =>
					 IF zero_reg = '1' THEN
						 pc_load <= '1';
					 END IF;
					 next_state <= S_FETCH;

                -- 3E. Sin operación (NOP)
            WHEN S_EXEC_NOP =>
                next_state <= S_FETCH;
        END CASE;
    END PROCESS;
END behave;