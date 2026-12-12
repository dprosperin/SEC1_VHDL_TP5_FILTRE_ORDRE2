# Filtre numérique IIR d'ordre 2 sur Basys 3

TP Implémentation sur FPGA d'un filtre numérique : un filtre passe-bas
**Butterworth d'ordre 2** (IIR) tourne sur une Digilent **Basys 3**, entre un
ADC MCP3002 (entrée) et un DAC MCP4902 (sortie) branchés sur les ports PMOD.

- **Auteurs** : David Prospérin, Riana Chauvet Raherimalala
- **Date du compte rendu** : 13/05/2026
- **Cible** : Artix-7 `xc7a35tcpg236-1` (Basys 3, horloge 100 MHz)
- **Outil** : Vivado 2025.1

## Arborescence

```
filtreOrdre2STATE8/
├── src/            Sources VHDL (main.vhd, adc.vhd, dac.vhd)
├── constr/         Contraintes (Basys3_Master.xdc)
├── docs/           Sujet et compte rendu (PDF)
├── recreate.tcl    Script de recréation du projet Vivado
└── vivado/         Projet Vivado généré (non versionné)
```

Le dossier `vivado/` est ignoré par git : il se régénère entièrement avec
`recreate.tcl`.

## Recréer le projet

**Depuis l'interface Vivado** : *Tools → Run Tcl Script…* → `recreate.tcl`

**En ligne de commande** :

```bash
cd filtreOrdre2STATE8
vivado -mode batch -source recreate.tcl
```

Le projet est créé dans `vivado/filter.xpr`, sous le nom de l'original. Pour
les ouvertures suivantes, passer par *Open Project* sur ce fichier.

> ⚠️ `recreate.tcl` utilise `-force` : il **écrase** le dossier `vivado/`
> (résultats de synthèse et bitstream compris). Les sources ne sont pas touchées.

> ⚠️ Sous Windows, ne pas placer le dépôt dans `Documents` : la synthèse y
> échoue avec l'erreur `[Common 17-1293] ... .cache/wt ... is not writable`.
> Utiliser par exemple `C:\FPGA\`.

| Élément | Valeur |
|---|---|
| Top de conception | `main` |
| Langage | VHDL |
| Sources | tous les `src/*.vhd` (via `glob`) |
| Testbenches | tous les `sim/*.vhd`, s'il y en a (aucun pour l'instant) |

## Programmer la carte

1. *Run Synthesis* → *Run Implementation* → *Generate Bitstream*
2. *Open Hardware Manager* → *Open Target* → *Auto Connect*
3. *Program Device* avec `vivado/filter.runs/impl_1/main.bit`

## Utilisation sur la carte

### Branchements

| Carte d'extension | Connecteur | Voie utilisée |
|---|---|---|
| DAC MCP4902 | **JA** | sortie A |
| ADC MCP3002 | **JB** | entrée CH0 |

| Signal | Composant | Broche PMOD |
|---|---|---|
| `not_cs` / `d_in` / `d_out` / `sclk` | ADC | JB7 / JB8 / JB9 / JB10 |
| `not_cs` / `sdi` / `sck` | DAC | JA7 / JA8 / JA10 |
| `not_shdn` / `not_ldac` | DAC | JA2 / JA3 |

### Test

1. Avec le GBF de l'oscilloscope Keysight (*WaveGen*), générer une sinusoïde
   entre 0,5 V et 3 V. L'entrée de l'ADC doit rester entre 0 et 3,3 V.
2. Envoyer ce signal sur CH0 de l'ADC.
3. Observer la sortie A du DAC à l'oscilloscope.

Les LEDs LD2…LD0 affichent l'état courant de la machine à états.

## Fonctionnement

### Machine à états

`div_freq` sur 11 bits divise l'horloge par 2048 : `state`, sur 3 bits, avance
toutes les **20,48 µs** et reprend la même valeur toutes les **163,84 µs**.

| `state` | Action |
|---|---|
| 0, 1 | Conversion ADC (`enab_adc = '1'`) |
| 2 | Décalage des échantillons : `in_buff(0) ← rval`, `out_buff(0) ← y` |
| 3, 4 | Envoi au DAC (`enab_dac = '1'`) |
| 5 à 7 | Repos |

La fréquence d'échantillonnage réelle vaut donc **fe ≈ 6,1 kHz**, et non les
10 kHz du calcul des coefficients ni les 12 kHz évoqués par le sujet. La
fréquence de coupure suit le rapport fc/fe = 0,05 fixé par les coefficients :
elle tombe à environ **305 Hz** au lieu de 500 Hz.

### Filtre

Fonction de transfert du sujet (Butterworth, fc = 500 Hz pour fe = 10 kHz) :

```
Y/X = 0,0426 · (1 + 2z⁻¹ + z⁻²) / (1 − 1,337z⁻¹ + 0,507z⁻²)
```

Une fois multipliée par 1024, elle donne l'équation de récurrence calculée
dans le compte rendu :

```
1024·y(n) = 44·x(n) + 87·x(n−1) + 44·x(n−2) + 1369·y(n−1) − 519·y(n−2)
```

- Les coefficients sont codés sur 13 bits signés, les échantillons sur
  14 bits. Chaque produit fait 27 bits et la somme est calculée sur 30 bits.
- La division par 1024 se fait par un décalage de 10 bits à droite.
- Un résultat négatif est forcé à 0 (underflow) et un résultat supérieur à
  1023 est saturé à `1111111111` (overflow), avant l'envoi au DAC sur 10 bits.

### Convertisseurs (fournis avec le sujet)

- `adc.vhd` : MCP3002 en single-ended sur CH0, MSB en premier,
  SCLK ≈ 781 kHz.
- `dac.vhd` : MCP4902 sur la voie A, gain ×1. Les 10 bits sont complétés par
  `00` pour former la trame de 12 bits. SCK ≈ 3,1 MHz.

## Avancement par rapport au sujet

| Partie du sujet | État |
|---|---|
| 3.1 Machine à états (Q1 à Q4) | ✅ compte rendu |
| 3.2 Recopie ADC → DAC (`wval <= rval`) | ✅ testé sur carte |
| 3.3 Opérations de test | ✅ compte rendu |
| 3.4 Coefficients et nombre de bits | ✅ compte rendu |
| 3.4 Filtre complet en VHDL | ⚠️ codé dans `main.vhd`, **pas testé sur carte** |

## Points d'attention

- **Retards de `y` décalés d'un cran.** Dans l'état 2, `out_buff(0)` reçoit la
  dernière sortie calculée, soit y(n−1). Le calcul utilise pourtant
  `out_buff(1)` comme y(n−1) et `out_buff(2)` comme y(n−2), alors qu'il
  s'agit en réalité de y(n−2) et y(n−3). Avec ces retards, le dénominateur
  devient `1 − 1,337z⁻² + 0,507z⁻³`, qui a un pôle de module ≈ 1,31 : le
  filtre est **instable** et la sortie restera collée aux saturations (0 ou
  1023). La correction consiste à utiliser `out_buff(0)` et `out_buff(1)` dans
  `filterN27bitsT4` et `filterN27bitsT5`. Avec les bons retards, les pôles ont
  un module de 0,71 et le gain statique vaut ≈ 1.
- **Pas de contrainte d'horloge** : la ligne `create_clock` est commentée
  dans le `.xdc`, donc Vivado n'analyse pas le timing.
- `led[9:3]` est contraint mais pas piloté par `main`. Vivado le signale à la
  synthèse.
- Les noms `filterN27bits…` datent de l'exemple du sujet. Le calcul se fait
  maintenant sur 30 bits.

## Documentation

- `docs/SujetTPFlitreNumerique2025-26.pdf` : sujet du TP
- `docs/DavidPROSPERIN_RianaCHAUVETRAHERIMALALA_CRTPFiltre.pdf` : compte rendu
  (réponses, calcul des coefficients et du nombre de bits)
