-- ============================================================================
-- MÓDULO: Microcontrolador_8bit.vhd (TOP-LEVEL)
-- DESCRIPCIÓN: Entidad de alto nivel que integra el Datapath, Address Path
--              y Control Path instanciando los 7 módulos del microcontrolador.
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;


ENTITY Microcontrolador_8bit IS
    PORT (
        clk : IN STD_LOGIC;
        rst_n : IN STD_LOGIC;
        -- Puertos de observación para simulación o LEDs de la Cyclone III
        debug_pc : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
        debug_ir : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
        debug_alu_res : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
        debug_zero : OUT STD_LOGIC
    );
END Microcontrolador_8bit;
-- ... TO-DO code ...