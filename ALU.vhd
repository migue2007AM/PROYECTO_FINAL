-- ============================================================================
-- MÓDULO: ALU.vhd
-- DESCRIPCIÓN: Unidad Aritmético-Lógica combinacional de 8 bits.
--              Soporta ADD, SUB, AND, OR, XOR, NOT, INC, DEC y bandera Zero (Z).
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;


ENTITY ALU IS
    PORT (
        dato_in : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dato/dir desde CU [0]: sw_modo | [1]: sw_luz | [2]: sw_vent | [3]: led_previo | [4]: vent_previo 
		  reg_a_in : IN STD_LOGIC_VECTOR(7 downto 0);
		  reg_b_in : IN STD_LOGIC_VECTOR(7 downto 0);
        --B : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Operando B (Reg_B)
        ALU_Sel : IN STD_LOGIC_VECTOR(3 DOWNTO 0); -- Selector de operación
        res_led : OUT STD_LOGIC;
		  res_vent : OUT STD_LOGIC;
		  Zero : OUT STD_LOGIC
		  --Result : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Resultado de 8 bits
        --Zero : OUT STD_LOGIC -- '1' si Result es 0x00
    );
END ALU;


ARCHITECTURE behave OF ALU IS
    --SIGNAL a_uns, b_uns, res_uns : UNSIGNED(7 DOWNTO 0);
BEGIN
    --a_uns <= UNSIGNED(A);
    --b_uns <= UNSIGNED(B);


    PROCESS (dato_in, ALU_Sel, reg_a_in, reg_b_in)
    BEGIN
	 
		res_led <= reg_a_in(1);
		res_vent <= reg_a_in(2);
		Zero <= '0';
        CASE ALU_Sel IS
            WHEN "0001" => -- Identifica si es Modo MANUAL o AUTOMATICO
					IF dato_in(0) = '0' THEN
						Zero <= '1'; -- MANUAL
					ELSE
						Zero <= '0'; -- AUTOMATICO
					END IF;
					
            WHEN "0010" => -- En el caso que sea MANUAL pasa los switches fisicos desde el banco de registros
					res_led <= dato_in(1);  -- sw_luz
					res_vent <= dato_in(2); -- sw_vent
					Zero <= '1'; -- MANUAL
					
            WHEN "0011" => res_led <= '1';                    -- Enciende LED
            WHEN "0100" => res_led <= '0';						  -- Apaga LED
            WHEN "0101" => res_vent <= '1';						  -- Enciende Ventilador
            WHEN "0110" => res_vent <= '0';						  -- Apaga Ventilador
            WHEN "0111" => res_led <= '1'; res_vent <= '1';	  -- Enciende Ambos
            WHEN "1000" => res_led <= '0'; res_vent <= '0';	  -- Apaga Ambos
            WHEN OTHERS => NULL; -- "0000" mantiene el estado previo
        END CASE;
    END PROCESS;


    --Result <= STD_LOGIC_VECTOR(res_uns);
    --Zero <= '1' WHEN res_uns = 0 ELSE
        --'0';
END behave;