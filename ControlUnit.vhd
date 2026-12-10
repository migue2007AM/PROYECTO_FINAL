-- ============================================================================
-- MÓDULO: ControlUnit.vhd
-- DESCRIPCIÓN: Máquina de Estados Finitos (FSM) que implementa el ciclo
--              Fetch -> Decode -> Execute y genera las señales del Control Path.
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
--USE IEEE.STD_LOGIC_UNSIGNED.ALL;
USE IEEE.NUMERIC_STD.ALL;


ENTITY ControlUnit IS
    PORT (
        clk 		  : IN STD_LOGIC;                     -- Reloj del sistema
        rst_n 		  : IN STD_LOGIC;                     -- Reset asíncrono (activo bajo)
		  ir_in 		  : IN STD_LOGIC_VECTOR(7 downto 0);  -- Instruccion desde IR
		  sw_in       : IN STD_LOGIC_VECTOR(2 downto 0);
		  --reg_a_in    : IN STD_LOGIC_VECTOR(7 downto 0);
		  --reg_sw_in   : IN STD_LOGIC_VECTOR(7 downto 0);  -- Switches desde BancoRegistros
		  ram_data_in : IN STD_LOGIC_VECTOR(7 downto 0);  -- Resultado desde la RAM
        --opcode : IN STD_LOGIC_VECTOR(3 DOWNTO 0); -- Bits [7:4] del IR
		  --zero_flag : IN STD_LOGIC;
		  -- Control hacia PC
        pc_inc      : OUT STD_LOGIC;                    -- '1' = Incrementar PC (avanza instruccion)
        pc_load     : OUT STD_LOGIC;                    -- '1' = Cargar salto en PC
		  pc_target   : OUT STD_LOGIC_VECTOR(7 downto 0); -- Direccion donde debe saltar el conteo de PC
		  -- Control hacia IR y BancoRegistros
        ir_load     : OUT STD_LOGIC;                    -- Capturar instrucción en IR desde ROM
        reg_we      : OUT STD_LOGIC;                    -- Escribir o muestrea los switches fisicos en Banco de Registros
		  reg_sel_a   : OUT STD_LOGIC_VECTOR(1 downto 0);
		  reg_sel_b   : OUT STD_LOGIC_VECTOR(1 downto 0);
		  -- Bus Dato/Dir hacia la ALU
		  cu_dato_alu : OUT STD_LOGIC_VECTOR(7 downto 0); -- Aqui se guarda y se le hace el envio a la ALU de los datos previos del anterior proceso, esto suministrado por la RAM
		  alu_sel     : OUT STD_LOGIC_VECTOR(3 downto 0); -- Codigo de 4 bits que elige la operacion de la ALU
		  -- Control hacia RAM y salidas
        ram_we      : OUT STD_LOGIC;                    -- Habilitador de escritura en RAM
		  ram_addr    : OUT STD_LOGIC_VECTOR(7 downto 0);
		  salidas_en  : OUT STD_LOGIC;                    -- '1' : Actualiz la salida (LED/Vent)
		  cu_out_led  : OUT STD_LOGIC;                    -- Valor del LED tomado desde la RAM
		  cu_out_vent : OUT STD_LOGIC                     -- Valor del Ventilador tomado desde la RAM
        --mux_reg_src : OUT STD_LOGIC; -- '0': ALU_Result, '1': RAM_Out
    );
END ControlUnit;


ARCHITECTURE behave OF ControlUnit IS
    TYPE state_type IS (
        S_FETCH,
        S_DECODE,
		  S_EXECUTE,
		  S_UPDATE_WAIT
        --S_EXEC_ALU,
        --S_EXEC_LOAD,
        --S_EXEC_STORE,
        --S_EXEC_JUMP,
		  --S_EXEC_JZ,
        --S_EXEC_NOP
    );
    SIGNAL current_state, next_state : state_type := S_FETCH;
	 --SIGNAL zero_reg :STD_LOGIC := '0';
	 
	 SIGNAL wait_cnt    : INTEGER RANGE 0 TO 40 := 0; -- Cuenta cuantos ciclos lleva esperando en el paso actual
	 SIGNAL wait_target : INTEGER RANGE 0 TO 40 := 0; -- Ciclos esperados que deberia tardarse segun los bits [1:0] de ROM
	 SIGNAL log_addr    : UNSIGNED(3 downto 0)  := (OTHERS => '0');
	 
	 CONSTANT DIR_BLOQUE_AUTO : STD_LOGIC_VECTOR(7 downto 0) := x"03"; -- Direccion de la ROM donde comienza el bloque de modo Automatico
BEGIN
	 -- Arma el bus de 8 bits que entra a la ALU:
    --   Bits [7:5] = "000" (relleno en cero)
    --   Bit  [4]   = ram_data_in(2) -> estado previo del ventilador guardado en RAM
    --   Bit  [3]   = ram_data_in(1) -> estado previo del LED guardado en RAM
    --   Bits [2:0] = reg_sw_in(2:0) -> switches físicos (sw_vent, sw_luz, sw_modo)
	 cu_dato_alu <= "00000" & sw_in;
	 
	 alu_sel     <= ir_in(5 downto 2); -- Fragmento de bits que vienen desde ROM -> IR -> CU que contienen la instruccion de la ALU
	 cu_out_led  <= ram_data_in(1); -- Estado actual del LED
	 cu_out_vent <= ram_data_in(2); -- Estado actual del Ventilador
	 
	 -- Bloque basado en una logica matematica donde el sistema se basa en la salida del divisor de frecuencia y calcula los ciclos que tarda 1s, 2s, 3s, 4s y 5s
	 -- en dependencia de saber cuanto dura un cilo que seria 1/F/CPU_HZ que en este caso daria 0.125s, entonces para 1s serian 8 ciclos, para 2s serian 16 ciclos
	 -- para 3s serian 24 ciclos y para 5s 40 ciclos pero se resta los ciclos que estan reservados para FSM que seria 1 ciclo por estado lo cual serian 4 ciclos
	 WITH ir_in(1 downto 0) SELECT
			wait_target <= 4  WHEN "00", -- Teniendo en cuenta que el ciclo base son 4 entonces a cada tiempo se le resta 4 quedando en este 4 (8 - 4)
								12 WHEN "01", -- En este caso 12 (16 - 4)
								20 WHEN "10", -- En este caso 20 (24 - 4)
								36 WHEN OTHERS; -- Y en este caso 36 (40 - 4)
    -- Registro de estado síncrono
    PROCESS (clk, rst_n)
    BEGIN
		  -- Al activar reset vuelve al estado iniciar y el contador wait_cnt vuelve a cero
        IF rst_n = '0' THEN
            current_state <= S_FETCH;
				wait_cnt <= 0;
				log_addr <= (OTHERS => '0');
        ELSIF rising_edge(clk) THEN
            current_state <= next_state;
				
				-- Si estamos en el estado S_UPDATE_WAIT y el sistema esta en modo Automatico ("11")
				IF current_state = S_UPDATE_WAIT AND ir_in(7 downto 6) = "11" THEN
					-- Si se cumple la anterior condicion se espera que el contador de tiempo llegue al limite esperado 'wait_target'
					IF wait_cnt < wait_target THEN
						wait_cnt <= wait_cnt + 1;
					ELSE
						wait_cnt <= 0; -- reinicia el conteo cuando llega al limite 'wait_target'
						log_addr <= log_addr + 1;
					END IF;
				ELSE
					wait_cnt <= 0; -- Sino esta en S_UPDATE_WAIT o modo (Manual/Check/Retorno) mantiene el contador en 0
				END IF;
        END IF;
    END PROCESS;


    -- Lógica combinacional de próximo estado y salidas de control
    PROCESS (current_state, ir_in, ram_data_in, wait_cnt, wait_target)
    BEGIN
        -- Valores por defecto en cada ciclo para evitar latches
        pc_inc <= '0';
        pc_load <= '0';
		  pc_target <= x"00";
        ir_load <= '0';
        reg_we <= '0';
		  reg_sel_a <= "00";
		  reg_sel_b <= "01";
        ram_we <= '0';
		  ram_addr <= "0000" & STD_LOGIC_VECTOR(log_addr);
        --mux_reg_src <= '0';
		  salidas_en <= '0';
        --alu_sel <= "000";
        next_state <= current_state;


        CASE current_state IS
            -- 1. Búsqueda de instrucción (Fetch)
            WHEN S_FETCH =>
                ir_load    <= '1';      -- Habilita al IR para que guarde lo que le envie la ROM
                pc_inc     <= '1';      -- Ordena a PC sumar 1 para apuntar a la siguiente direccion de la ROM
					 --reg_we_sw  <= '1';      -- Habilita al BancoRegistros para que capture los switches fisicos
                next_state <= S_DECODE;


            -- 2. Decodificación (No se dan ordenes ya que aqui se le da un ciclo completo para que 'alu_sel' y 'cu_dato_alu' atraviesen la ALU y todo el proceso siguiente
            WHEN S_DECODE =>
					 next_state <= S_EXECUTE;
                --CASE opcode IS
                    --WHEN "0001" | "0010" | "0011" | "0100" | "0101" =>
                    --    next_state <= S_EXEC_ALU;
                    --WHEN "0110" =>
                    --    next_state <= S_EXEC_LOAD;
                    --WHEN "0111" =>
                    --    next_state <= S_EXEC_STORE;
                    --WHEN "1000" =>
                    --    next_state <= S_EXEC_JUMP;
						  --WHEN "1001" =>
						  --	next_state <= S_EXEC_JZ;
                    --WHEN OTHERS =>
                    --    next_state <= S_EXEC_NOP;
                --END CASE;
					 
				-- 3. Escritura en la RAM
				WHEN S_EXECUTE =>
					 CASE ir_in(7 downto 6) IS
                    WHEN "01" =>
                        -- Verificación de modo -> dato inmediato (Zero) va SOLO al BancoRegistros R0, sin tocar RAM
                        reg_we     <= '1';
                        --reg_sel_a  <= "00";
                        ram_we     <= '0';
                        next_state <= S_UPDATE_WAIT;

                    WHEN "10" | "11" =>
                        -- Guarda en R0 (para reutilizar estado previo en siguientes operaciones de ALU)
                        -- y guarda el estado final consolidado en RAM[log_addr]
                        reg_we     <= '1';
                        reg_sel_a  <= "00";
                        ram_we     <= '1';
                        next_state <= S_UPDATE_WAIT;

                    WHEN OTHERS =>
                        -- Instrucción de retorno ("00") no escribe ni en registros ni en RAM
                        next_state <= S_UPDATE_WAIT;
                END CASE;

				-- 4. Estado para la toma de decisiones, salidas y tiempo a cada proceso
				WHEN S_UPDATE_WAIT =>
				
					 -- En dependencia de los 2 bits más significativos de la instruccion tendra las siguientes opciones
					 CASE ir_in(7 downto 6) IS
						  
						  -- Caso A : Identificacion de Modo actual del sistema
						  WHEN "01" =>
						      -- Revisa la bandera Zero que la ALU calculó y guardó en ram_data_in(0):
								IF ram_data_in(0) = '0' THEN -- Zero = '0' (sw_modo = '1' -> Automático): fuerza salto a Dir 3 (DIR_BLOQUE_AUTO).
									pc_load <= '1';
									pc_target <= DIR_BLOQUE_AUTO;
								END IF;
								next_state <= S_FETCH; -- Zero = '1' (sw_modo = '0' -> Manual): no hace salto; el PC ya quedó en Dir 1.
								
						  -- Caso B : Instruccion Bloque Modo Manual 		
						  WHEN "10" =>
								salidas_en <= '1';     -- Autoriza pasar sw_luz y sw_vent a las salidas físicas
								next_state <= S_FETCH; -- Vuelve inmediatamente a buscar la Dir 2 (Retorno)
								
						  -- Caso C : Instruccion Bloque Modo Automatico
						  WHEN "11" =>
								-- Cuando wait_cnt = 0 (primer ciclo de espera) actualiza LED y Ventilador
								IF wait_cnt = 0 THEN
									salidas_en <= '1';
								END IF;
								
								-- Hasta que no se llegue al tiempo limite 'wait_target' que se tiene destinador para cada proceso se mantendra en este mismo estado
								IF wait_cnt < wait_target THEN
									next_state <= S_UPDATE_WAIT;
								ELSE
									next_state <= S_FETCH; -- Apenas alcance el tiempo limite, o sea, sea exitoso el proceso que se estaba realizando ya vuelve al primer estado
								END IF;
								
						  -- Caso D : Retorno al inicio
						  WHEN OTHERS =>
								pc_load    <= '1';     -- Se activa el conteo paralelo para que tome el valor de pc_target y se fuerce a volver al conteo desde e inicio de la ROM
								pc_target  <= x"00";   -- Devuelve a PC a contar desde el inicio (0) de la ROM para reevaluar el modo del sistema
								next_state <= S_FETCH; -- Inicio de un nuevo ciclo
					 END CASE;
					 
                -- 3A. Ejecución de operación aritmético-lógica
            --WHEN S_EXEC_ALU =>
                --reg_we <= '1';
                --mux_reg_src <= '0';
                --CASE opcode IS
                    --WHEN "0001" => alu_sel <= "000"; -- ADD
                    --WHEN "0010" => alu_sel <= "001"; -- SUB
                    --WHEN "0011" => alu_sel <= "010"; -- AND
                    --WHEN "0100" => alu_sel <= "011"; -- OR
                    --WHEN "0101" => alu_sel <= "110"; -- INC
                    --WHEN OTHERS => alu_sel <= "000";
                --END CASE;
                --next_state <= S_FETCH;


                -- 3B. Ejecución de lectura desde memoria de datos (LOAD Ra, [Rb])
            --WHEN S_EXEC_LOAD =>
                --mux_reg_src <= '1';
                --reg_we <= '1';
                --next_state <= S_FETCH;


                -- 3C. Ejecución de escritura en memoria de datos (STORE Ra, [Rb])
            --WHEN S_EXEC_STORE =>
                --ram_we <= '1';
                --next_state <= S_FETCH;


                -- 3D. Ejecución de salto incondicional (JUMP [Rb])
            --WHEN S_EXEC_JUMP =>
                --pc_load <= '1';
                --next_state <= S_FETCH;

				--WHEN S_EXEC_JZ =>
					 --IF zero_reg = '1' THEN
						 --pc_load <= '1';
					 --END IF;
					 --next_state <= S_FETCH;

                -- 3E. Sin operación (NOP)
            --WHEN S_EXEC_NOP =>
                --next_state <= S_FETCH;
        END CASE;
    END PROCESS;
END behave;