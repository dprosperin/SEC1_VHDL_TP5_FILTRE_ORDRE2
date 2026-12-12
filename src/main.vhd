library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity main is
    Port ( clk : in STD_LOGIC;
            JA : inout STD_LOGIC_VECTOR(7 downto 0);
            JB : inout STD_LOGIC_VECTOR(7 downto 0);
            led : out STD_LOGIC_VECTOR(9 downto 0));
end main;

architecture Behavioral of main is

    component adc is
    Port ( clk : in STD_LOGIC;
           enable : in std_logic;
           not_cs : out std_logic;
           d_in : out std_logic;
           d_out : in std_logic;
           sclk : out std_logic;
           val : out STD_LOGIC_VECTOR(9 downto 0));
    end component;
    
    component dac is
    Port ( clk : in STD_LOGIC;
           enable : in std_logic;
           not_cs : out STD_LOGIC;
           sdi : out STD_LOGIC;
           sck : out STD_LOGIC;
           not_shdn : out STD_LOGIC;
           not_ldac : out STD_LOGIC;
           val : in STD_LOGIC_VECTOR(9 downto 0));
    end component;
    
    signal enab_adc, enab_dac : STD_LOGIC;
    signal rval, wval : STD_LOGIC_VECTOR(9 downto 0);
    
    signal filterN10bits : STD_LOGIC_VECTOR(9 downto 0);

    signal filterN27bits         : SIGNED(29 downto 0);
    signal filterN27bitsUnsigned : SIGNED(29 downto 0);

    signal filterN27bitsT1 : SIGNED(26 downto 0);
    signal filterN27bitsT2 : SIGNED(26 downto 0);
    signal filterN27bitsT3 : SIGNED(26 downto 0);
    signal filterN27bitsT4 : SIGNED(26 downto 0);
    signal filterN27bitsT5 : SIGNED(26 downto 0);

    type BUFF_TYPE is ARRAY (0 to 2) OF UNSIGNED(9 downto 0);
    signal in_buff, out_buff : BUFF_TYPE := (others => (others => '0'));

begin

    mapADC: adc port map(
        clk => clk,
        enable => enab_adc,
        not_cs => JB(4),
        d_in => JB(5),
        d_out => JB(6),
        sclk => JB(7),
        val => rval
    );
    
    mapDAC: dac port map(
        clk => clk,
        enable => enab_dac,
        not_cs => JA(4),
        sdi => JA(5),
        sck => JA(7),
        not_shdn => JA(1),
        not_ldac => JA(2),
        val => wval
    );
    
    process(clk)
      variable div_freq : unsigned(10 downto 0) := (others => '0');
      variable state    : UNSIGNED(2 downto 0)  := (others => '0');

    begin
        if (clk'event and clk='1') then
            div_freq := div_freq + 1;
            if(div_freq = 0) then
                state := state + 1;
                case (state) is
                    when "000" =>
                        enab_adc <= '1';
                        enab_dac <= '0';
                    when "001" =>
                        enab_adc <= '1';
                        enab_dac <= '0';
                    when "010" =>
                        enab_adc <= '0';
                        enab_dac <= '0';
                        -- Mise à jour des buffers d'entrée
                        in_buff(2) <= in_buff(1);
                        in_buff(1) <= in_buff(0);
                        in_buff(0) <= unsigned(rval);
                        out_buff(2) <= out_buff(1);
                        out_buff(1) <= out_buff(0);
                        out_buff(0) <= unsigned(filterN10bits);
                    when "011" =>
                        enab_adc <= '0';
                        enab_dac <= '1';
                    when "100" =>
                        enab_adc <= '0';
                        enab_dac <= '1';
                    when others =>
                        enab_adc <= '0';
                        enab_dac <= '0';
                end case;
            end if;
        end if;

        led(0) <= state(0);
        led(1) <= state(1);
        led(2) <= state(2);
    end process;

    -- Calcul de y(n)
    filterN27bitsT1 <= to_signed(44,   13) * signed(resize(in_buff(0),  14)); -- 44 * x(n)
    filterN27bitsT2 <= to_signed(87,   13) * signed(resize(in_buff(1),  14)); -- 87 * x(n-1)
    filterN27bitsT3 <= to_signed(44,   13) * signed(resize(in_buff(2),  14)); -- 44 * x(n-2)
    filterN27bitsT4 <= to_signed(1369, 13) * signed(resize(out_buff(1), 14)); -- 1369 * y(n-1)
    filterN27bitsT5 <= to_signed(-519, 13) * signed(resize(out_buff(2), 14)); -- -519 * y(n-2)

    filterN27bits <= resize(filterN27bitsT1, 30)
                   + resize(filterN27bitsT2, 30)
                   + resize(filterN27bitsT3, 30)
                   + resize(filterN27bitsT4, 30)
                   + resize(filterN27bitsT5, 30);

    filterN27bitsUnsigned <= (others => '0') when filterN27bits < 0 else
                             shift_right(filterN27bits, 10);

    filterN10bits <= "1111111111" when filterN27bitsUnsigned > 1023 else
                     std_logic_vector(resize(unsigned(filterN27bitsUnsigned), 10));

    wval <= filterN10bits;

end Behavioral;