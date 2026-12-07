# Lig4

Implementação em assembly MIPS do jogo Lig4 em um tabuleiro 8x8.

Link dos arquivos no Drive: https://drive.google.com/drive/folders/1GqVMGvI9v4SVsc95EAf7kKbmXkqha5-2?usp=sharing

## Descrição

O programa permite alternar entre dois jogadores:

- Azul
- Vermelho

As peças são exibidas no Bitmap Display do MARS. Para jogar, digite no console a coluna entre `0` e `7`; a peça cai na primeira posição vazia da coluna.

## Como executar

1. Abra o arquivo `main.asm` no MARS.
2. Abra **Tools > Bitmap Display**.
3. Configure o display:
   - Unit Width/Height: `32`
   - Display Width/Height: `256`
   - Base address: `0x10010000`
4. Clique em **Connect to MIPS**.
5. Monte e execute o programa.
6. Digite uma coluna no campo de entrada do MARS conforme solicitado.

## Regras

- A coluna deve estar entre `0` e `7`.
- Colunas negativas ou maiores que `7` são ignoradas.
- Uma coluna cheia não permite a jogada e não troca o turno.
- Cada jogador alterna após uma jogada válida.
- O programa termina quando o tabuleiro apresenta uma vitória ou ao encerrar o programa manualmente.


## Arquivos

- `main.asm`: código principal e funções do jogo.
- `LICENSE`: licença CC0 1.0 Universal.
