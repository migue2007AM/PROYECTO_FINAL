-- ============================================================================
-- MÓDULO: RAM.vhd
-- DESCRIPCIÓN: Memoria RAM de datos de 16x8 bits con escritura síncrona
--              y lectura combinacional para instrucciones LOAD y STORE.
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;


ENTITY RAM IS
    PORT (
        clk : IN STD_LOGIC; -- Reloj del sistema
        ram_we : IN STD_LOGIC; -- Habilitación de escritura (STORE)
        address : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dirección de memoria
        data_in : IN STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dato a escribir en RAM
        data_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) -- Dato leído desde RAM
    );
END RAM;


ARCHITECTURE behave OF RAM IS
    TYPE ram_array IS ARRAY (0 TO 15) OF STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL RAM_CONTENT : ram_array := (OTHERS => (OTHERS => '0'));
    SIGNAL addr_int : INTEGER RANGE 0 TO 15;
BEGIN
    addr_int <= TO_INTEGER(UNSIGNED(address(3 DOWNTO 0)));


    PROCESS (clk)
    BEGIN
        IF rising_edge(clk) THEN
            IF ram_we = '1' THEN
                RAM_CONTENT(addr_int) <= data_in;
            END IF;
        END IF;
    END PROCESS;


    data_out <= RAM_CONTENT(addr_int);
END behave;