# CPU de 8 bits em Verilog

CPU didática escrita em Verilog, com quatro registradores de 8 bits, uma unidade lógica e aritmética (ULA) e 256 bytes de memória de dados. O núcleo executa uma instrução por ciclo. Uma bancada de simulação fornece a ROM de programa e verifica o resultado.

## Reprodução local

### 1. Instale as ferramentas

Você precisa de Git, Make e Icarus Verilog (`iverilog` e `vvp`). Em uma máquina com Ubuntu ou Debian, inclusive no WSL, execute:

```sh
sudo apt update
sudo apt install git make iverilog
```

Em Arch Linux ou CachyOS, use `sudo pacman -S --needed git make iverilog`.

### 2. Clone o projeto e rode os testes

```sh
git clone https://github.com/IwasakiLuks/cpu8-verilog.git
cd cpu8-verilog
make
```

`make` compila o núcleo e executa duas bancadas. A primeira verifica as instruções e casos como desvios, overflow, reset e opcode inválido. A segunda carrega `programas/soma.hex`, que soma os números de 1 a 5 em um laço, grava o total na RAM, lê de volta e publica o valor pela instrução `OUT`. As linhas principais esperadas são:

```text
Testes da CPU passaram (27 ciclos verificados).
OUT em PC=0x09: 15 (0x0f)
HLT em PC=0x0a apos 26 ciclos.
```

### 3. Inspecione a execução

```sh
make waves
gtkwave build/cpu8.vcd
```

O GTKWave é opcional e deve ser instalado separadamente. No VCD, acompanhe `pc` e `zero` para ver o laço sair quando o contador chega a zero. Observe `out_valid` junto com `out_data` para identificar o ciclo em que a CPU emite `0x0f`. Use `make demo` para repetir apenas a demonstração pelo terminal.

## Como a CPU funciona

```mermaid
flowchart LR
    PC[Contador de programa] -->|Endereço de 8 bits| ROM[ROM da bancada]
    ROM -->|Instrução de 16 bits| C[Decodificação e controle]
    C -->|Próximo endereço| PC
    C -->|Seleciona registradores| R[Banco de registradores]
    R -->|Operandos| A[ULA]
    A -->|Resultado| R
    C -->|Endereço de dados| M[RAM de 256 bytes]
    R -->|ST| M
    M -->|LD| R
    R -->|OUT| S[Saída de 8 bits]
```

- `pc` é o endereço de 8 bits da próxima instrução. A memória de programa fornece `instruction` combinacionalmente a partir desse endereço. Em um ciclo sem desvio ou parada, o endereço avança de `FF` para `00` ao transbordar.
- A soma e a subtração guardam apenas os 8 bits menos significativos do resultado. A flag `zero` registra se o último valor escrito em um registrador foi zero. O reset inicia a flag em 0.
- `LD` e `ST` acessam um endereço direto de 8 bits na RAM. O programa precisa gravar em um endereço antes da primeira leitura, pois o reset não inicializa nem limpa a RAM.
- `OUT` atualiza `out_data` e deixa `out_valid` em 1 no ciclo em que há um valor disponível. Instruções `OUT` consecutivas mantêm `out_valid` em 1 por ciclos consecutivos, um valor por ciclo.
- `HLT` congela o `pc` no endereço da própria instrução e sinaliza `halted`. Um opcode inválido também sinaliza `fault`. O reset síncrono, ativo em nível alto, zera os registradores, o `pc` e os sinais de estado para reiniciar a execução.

## Conjunto de instruções

Cada instrução tem 16 bits. `rd` e `rs` selecionam um dos quatro registradores de 8 bits (`R0` a `R3`). Campos não utilizados podem ser preenchidos com zero.

| Bits | 15–12 | 11–10 | 9–8 | 7–0 |
|---|---|---|---|---|
| Campo | Opcode | `rd` | `rs` | Valor imediato ou endereço |

| Opcode (hex) | Instrução | Operação |
|---|---|---|
| `0` | `NOP` | Avança o `pc` sem alterar os dados |
| `1` | `LDI Rd, valor` | Carrega uma constante em `Rd` |
| `2` | `ADD Rd, Rs` | Soma `Rs` a `Rd` |
| `3` | `SUB Rd, Rs` | Subtrai `Rs` de `Rd` |
| `4` | `AND Rd, Rs` | Aplica AND bit a bit e guarda em `Rd` |
| `5` | `OR Rd, Rs` | Aplica OR bit a bit e guarda em `Rd` |
| `6` | `XOR Rd, Rs` | Aplica XOR bit a bit e guarda em `Rd` |
| `7` | `LD Rd, [end]` | Lê um byte da RAM para `Rd` |
| `8` | `ST Rd, [end]` | Escreve `Rd` na RAM |
| `9` | `JMP end` | Desvia para `end` |
| `A` | `JZ end` | Desvia para `end` se `zero` estiver em 1 |
| `B` | `OUT Rd` | Emite o valor de `Rd` |
| `C` | `MOV Rd, Rs` | Copia `Rs` para `Rd` |
| `D`, `E` | Inválidos | Para a CPU com `fault` em 1 |
| `F` | `HLT` | Para a CPU |

`1405` codifica `LDI R1, 5`. O primeiro dígito hexadecimal (`1`) é o opcode, o segundo (`4`, ou `0100` em binário) seleciona `R1` nos bits de `rd`, e `05` é a constante.

## Experimente alterar o programa

Cada linha de `programas/soma.hex` representa uma instrução, a partir do endereço `00`. Para somar de 1 a 3:

1. Troque `1405` por `1403` na segunda linha do arquivo. A instrução agora carrega `3` em `R1`, o contador do laço.
2. Em `tb/demo_tb.v`, troque o resultado esperado de `8'd15` para `8'd6` e atualize a mensagem de falha para `A soma deveria ser 6.`.
3. Rode `make demo`. A saída esperada é `OUT em PC=0x09: 6 (0x06)`, seguida de `HLT em PC=0x0a apos 18 ciclos.`.

## Arquivos

| Arquivo | Conteúdo |
|---|---|
| `rtl/cpu8.v` | Núcleo da CPU |
| `programas/soma.hex` | Programa de demonstração, uma instrução hexadecimal por linha |
| `tb/demo_tb.v` | ROM de simulação e verificação do programa completo |
| `tb/cpu8_tb.v` | Testes das instruções e dos casos de borda, incluindo desvios, overflow, endereços de memória, reset e opcode inválido |
