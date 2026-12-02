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
        A : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Operando A (Reg_A)
        B : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Operando B (Reg_B)
        ALU_Sel : IN STD_LOGIC_VECTOR(2 DOWNTO 0); -- Selector de operación
        Result : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Resultado de 8 bits
        Zero : OUT STD_LOGIC -- '1' si Result es 0x00
    );
END ALU;


ARCHITECTURE behave OF ALU IS
    SIGNAL a_uns, b_uns, res_uns : UNSIGNED(7 DOWNTO 0);
BEGIN
    a_uns <= UNSIGNED(A);
    b_uns <= UNSIGNED(B);


    PROCESS (a_uns, b_uns, ALU_Sel)
    BEGIN
        CASE ALU_Sel IS
            WHEN "000" => res_uns <= a_uns + b_uns; -- ADD
            WHEN "001" => res_uns <= a_uns - b_uns; -- SUB
            WHEN "010" => res_uns <= a_uns AND b_uns; -- AND
            WHEN "011" => res_uns <= a_uns OR b_uns; -- OR
            WHEN "100" => res_uns <= a_uns XOR b_uns; -- XOR
            WHEN "101" => res_uns <= NOT a_uns; -- NOT A
            WHEN "110" => res_uns <= a_uns + 1; -- INC A
            WHEN "111" => res_uns <= a_uns - 1; -- DEC A
            WHEN OTHERS => res_uns <= (OTHERS => '0');
        END CASE;
    END PROCESS;


    Result <= STD_LOGIC_VECTOR(res_uns);
    Zero <= '1' WHEN res_uns = 0 ELSE
        '0';
END behave;