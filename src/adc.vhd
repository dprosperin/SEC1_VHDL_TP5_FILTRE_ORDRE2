----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/13/2021 08:30:43 AM
-- Design Name: 
-- Module Name: adc - Behavioral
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

entity adc is
    Port ( clk : in STD_LOGIC;
           enable : in std_logic;
           not_cs : out std_logic;
           d_in : out std_logic;
           d_out : in std_logic;
           sclk : out std_logic;
           val : out STD_LOGIC_VECTOR(9 downto 0));
end adc;

architecture Behavioral of adc is

    signal clkADC : std_logic := '1';
    signal cnt_cycle: unsigned (4 downto 0) := (others => '0');
    signal sig_val: std_logic_vector(9 downto 0) := (others => '0');

begin

    -- divide frequency for the ADC
    clk_divider: process(clk)
        variable div_freq : unsigned (5 downto 0) := (others => '0'); -- 100/(64*2) ~ 0.8 MHz  MHz (LOWER FREQUENCY THAN EXCEPTED BUT IT DOESN'T MATTER)
    begin
        if (clk'event and clk='1') then
            if(enable = '1') then
                div_freq := div_freq + 1;
                if(div_freq = 0) then
                    -- switch clk status
                    clkADC <= not clkADC;
                    -- increment the counter of cycle
                    cnt_cycle <= cnt_cycle + 1; -- 32 cycles
                    if(cnt_cycle = 0) then
                        val <= sig_val;
                    end if;
                end if;
            else
                div_freq := (others => '0');
                cnt_cycle <= (others => '0');
            end if;
        end if;
    end process;
    sclk <= clkADC;
    
    -- main frame process
    -- writing is done on falling edge (odd value of cnt_cycle)
    with cnt_cycle select
        not_cs <=   '1' when "00000", -- before starting the communication
                    '1' when "11111", -- ending communication
                    '0' when others;
    
    with cnt_cycle select
        d_in <=     '1' when "00001", -- start frame
                    '1' when "00010",
                    '1' when "00011", -- Single-Ended Mode
                    '1' when "00100",
                    '0' when "00101", -- Select Channel 0
                    '0' when "00110",
                    '1' when "00111", -- MSB First
                    '1' when "01000",
                    '0' when others;
    
    -- reading is done on rising edge (even value of cnt_cycle)
    sig_val(9) <= d_out when cnt_cycle="01100";
    sig_val(8) <= d_out when cnt_cycle="01110";
    sig_val(7) <= d_out when cnt_cycle="10000";
    sig_val(6) <= d_out when cnt_cycle="10010";
    sig_val(5) <= d_out when cnt_cycle="10100";
    sig_val(4) <= d_out when cnt_cycle="10110";
    sig_val(3) <= d_out when cnt_cycle="11000";
    sig_val(2) <= d_out when cnt_cycle="11010";
    sig_val(1) <= d_out when cnt_cycle="11100";
    sig_val(0) <= d_out when cnt_cycle="11110";
    


end Behavioral;
