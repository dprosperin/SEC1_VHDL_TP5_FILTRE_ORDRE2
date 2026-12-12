----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/13/2021 08:30:43 AM
-- Design Name: 
-- Module Name: dac - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity dac is
    Port ( clk : in STD_LOGIC;
           enable : in std_logic;
           not_cs : out STD_LOGIC;
           sdi : out STD_LOGIC;
           sck : out STD_LOGIC;
           not_shdn : out STD_LOGIC;
           not_ldac : out STD_LOGIC;
           val : in STD_LOGIC_VECTOR(9 downto 0));
end dac;

architecture Behavioral of dac is

    signal clkDAC : std_logic := '1';
    signal cnt_cycle: unsigned (5 downto 0) := (others => '0');
    signal sig_val : unsigned (11 downto 0) := (others => '0');

begin

    -- divide frequency for the ADC
    clk_divider: process(clk)
        variable div_freq : unsigned (4 downto 0) := (others => '0'); -- 100/(16*2) = 3.125 MHz (LOWER FREQUENCY THAN EXPECTED BUT IT DOESN'T MATTER)
    begin
        if (clk'event and clk='1') then
            if(enable = '1') then
                div_freq := div_freq + 1;
                if(div_freq = 0) then
                    -- switch clk status
                    clkDAC <= not clkDAC;
                    -- increment the counter of cycle
                    cnt_cycle <= cnt_cycle + 1; -- 64 cycles
                    if(cnt_cycle = 0) then
                        sig_val <= unsigned(val & "00");
                    end if;
                end if;
            else
                div_freq := (others => '0');
                cnt_cycle <= (others => '0');
            end if;
        end if;
    end process;
    sck <= clkDAC;
    

    -- main frame process
    -- writing is done on falling edge (odd value of cnt_cycle)
    
    not_cs <=   '0' when cnt_cycle>0 AND cnt_cycle<34 else -- frame communication (cycle 1 to 33)
                '1';
                
    sdi <=      '0'     when cnt_cycle=1 or     cnt_cycle=2 else -- not_A/B (channel A)
                '0'     when cnt_cycle=3 or     cnt_cycle=4 else -- BUF (unbuffered)
                '1'     when cnt_cycle=5 or     cnt_cycle=6 else -- not_GA (gain 1x)
                '1'     when cnt_cycle=7 or     cnt_cycle=8 else -- not_SHDN (active mode)
                sig_val(11) when cnt_cycle=9 or     cnt_cycle=10 else
                sig_val(10) when cnt_cycle=11 or    cnt_cycle=12 else
                sig_val(9)  when cnt_cycle=13 or    cnt_cycle=14 else
                sig_val(8)  when cnt_cycle=15 or    cnt_cycle=16 else
                sig_val(7)  when cnt_cycle=17 or    cnt_cycle=18 else
                sig_val(6)  when cnt_cycle=19 or    cnt_cycle=20 else
                sig_val(5)  when cnt_cycle=21 or    cnt_cycle=22 else
                sig_val(4)  when cnt_cycle=23 or    cnt_cycle=24 else
                sig_val(3)  when cnt_cycle=25 or    cnt_cycle=26 else
                sig_val(2)  when cnt_cycle=27 or    cnt_cycle=28 else
                sig_val(1)  when cnt_cycle=29 or    cnt_cycle=30 else
                sig_val(0)  when cnt_cycle=31 or    cnt_cycle=32 else
                '0';
                    
    not_shdn <= '1';
    
    not_ldac <= '0' when cnt_cycle=35 or    cnt_cycle=36 else -- validate the value to the output register
                '1';


end Behavioral;
